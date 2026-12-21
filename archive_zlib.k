namespace archive_zlib;
import std;
import .internal.archive_deflate;
inline fn zlib_diagnostic(rc: i64) -> const u8[:] {
    let desc = ["ok", "invalid header", "dictionary unsupported", "invalid DEFLATE", "output limit", "checksum mismatch", "invalid path"];
    if rc < 0 || rc >= desc.len { return "unknown"; } return desc[rc];
}
inline fn adler(s: const u8[:]) -> i64 {
    var a: i64 = 1; var b: i64 = 0; var pos: i64 = 0; let n = s.len;
    while pos >= 0 && pos < n {
        let end = if pos + 5552 < n { pos + 5552 } else { n };
        while pos >= 0 && pos + 8 <= end && pos + 8 <= n { let v = s[pos..pos + 8]; a += v[0] as i64; b += a; a += v[1] as i64; b += a; a += v[2] as i64; b += a; a += v[3] as i64; b += a; a += v[4] as i64; b += a; a += v[5] as i64; b += a; a += v[6] as i64; b += a; a += v[7] as i64; b += a; pos += 8; }
        while pos >= 0 && pos < end && pos < n { a += s[pos] as i64; b += a; pos += 1; }
        a %= 65521; b %= 65521;
    }
    return (b << 16) | a;
}
fn unpack_stream(s: const u8[:], budget: i64, out: u8[>..]&) -> i64 {
    if s.len < 8 { return 1; }
    let first: i64 = s[0]; let second: i64 = s[1];
    if first % 16 != 8 || first >= 128 || (first * 256 + second) % 31 != 0 { return 1; }
    if (second & 32) != 0 { return 2; }
    let end = s.len - 4;
    var data = str(""); let rc = archive_deflate::decode_window(s[2..end], 1 << (8 + first / 16), budget, data);
    if rc == 2 { return 4; } if rc != 0 { return 3; }
    var expected = 0; for i in 4 { expected = 256 * expected + s[end + i]; }
    if adler(data) != expected { return 5; }
    out.append(data); return 0;
}
fn unpack_named(path: const u8[:], s: const u8[:], budget: i64, out: u8[>..]&) -> i64 {
    let n = path.len;
    if n == 0 || path[0] == '/' || path[n - 1] == '/' { return 6; }
    var slen = 0; var dots = 0;
    for i in n {
        let c = path[i];
        if c == 0 || c == 92 || c == 58 { return 6; }
        if c == '/' {
            if slen == 0 || (dots == slen && slen <= 2) { return 6; }
            slen = 0; dots = 0;
        } else {
            slen += 1; if c == '.' { dots += 1; }
        }
    }
    if dots == slen && slen <= 2 { return 6; }
    return unpack_stream(s, budget, out);
}

inline fn is_zlib(s: const u8[:]) -> bool {
    if s.len < 8 { return false; }
    let first: i64 = s[0]; let second: i64 = s[1];
    return first % 16 == 8 && first < 128 && (first * 256 + second) % 31 == 0;
}

inline fn push_be32(out: u8[>..]&, v: i64) {
    out.push(((v >> 24) & 255) as u8);
    out.push(((v >> 16) & 255) as u8);
    out.push(((v >> 8) & 255) as u8);
    out.push((v & 255) as u8);
}

fn pack_stored(data: const u8[:], budget: i64, out: u8[>..]&) -> i64 {
    if budget < 11 { return 4; }
    var tmp: u8[>..] = [];
    tmp.push(0x78); tmp.push(0x01);
    let n = data.len;
    if n == 0 {
        tmp.push(1); tmp.push(0); tmp.push(0); tmp.push(255); tmp.push(255);
    } else {
        var pos = 0;
        while pos < n {
            var chunk = n - pos;
            if chunk > 65535 { chunk = 65535; }
            if tmp.len + 5 + chunk + 4 > budget { return 4; }
            let last: u8 = if pos + chunk >= n { 1 } else { 0 };
            let nlen = 65535 - chunk;
            tmp.push(last);
            tmp.push((chunk & 255) as u8); tmp.push(((chunk >> 8) & 255) as u8);
            tmp.push((nlen & 255) as u8); tmp.push(((nlen >> 8) & 255) as u8);
            tmp.append(data[pos..pos + chunk]);
            pos += chunk;
        }
    }
    push_be32(tmp, adler(data));
    if tmp.len > budget { return 4; }
    out.append(tmp);
    return 0;
}

struct BitWriter { bits: i64 = 0, n: i64 = 0 }
inline fn bw_emit(dst: u8[>..]&, w: BitWriter&, value: i64, width: i64) {
    w.bits |= value << w.n; w.n += width;
    while w.n >= 8 { dst.push((w.bits & 255) as u8); w.bits >>= 8; w.n -= 8; }
}
inline fn bw_rev(code: i64, width: i64) -> i64 {
    var r = 0; for i in width { r = (r << 1) | ((code >> i) & 1); } return r;
}
inline fn bw_sym(dst: u8[>..]&, w: BitWriter&, v: i64) {
    if v < 144 { bw_emit(dst, w, bw_rev(v + 48, 8), 8); }
    else if v < 256 { bw_emit(dst, w, bw_rev(v + 256, 9), 9); }
    else if v < 280 { bw_emit(dst, w, bw_rev(v - 256, 7), 7); }
    else { bw_emit(dst, w, bw_rev(v - 88, 8), 8); }
}

fn pack_fixed(data: const u8[:], budget: i64, out: u8[>..]&) -> i64 {
    if budget < 8 { return 4; }
    var tmp: u8[>..] = [];
    tmp.push(0x78); tmp.push(0x9c);
    var w = BitWriter { .. };
    bw_emit(tmp, w, 3, 3);
    for i in data.len {
        if tmp.len + 4 > budget { return 4; }
        bw_sym(tmp, w, data[i]);
    }
    bw_sym(tmp, w, 256);
    if w.n > 0 { bw_emit(tmp, w, 0, 8 - w.n); }
    if tmp.len + 4 > budget { return 4; }
    push_be32(tmp, adler(data));
    out.append(tmp);
    return 0;
}
