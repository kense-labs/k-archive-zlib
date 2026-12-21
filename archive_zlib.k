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
    if contains(path, 0) || contains(path, 92) || contains(path, 58) { return 6; }
    for part in split(path, 47) { if part.len == 0 || part == "." || part == ".." { return 6; } }
    return unpack_stream(s, budget, out);
}
