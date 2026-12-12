namespace archive_zlib;
import std;
import .internal.archive_deflate;
fn zlib_diagnostic(rc: i64) -> const u8[:] {
    let desc = ["ok", "invalid header", "dictionary unsupported", "invalid DEFLATE", "output limit", "checksum mismatch", "invalid path"];
    if rc < 0 || rc >= desc.len { return "unknown"; } return desc[rc];
}
fn adler(data: const u8[:]) -> i64 {
    var a = 1; var b = 0;
    for v in data { a = (a + v) % 65521; b = (a + b) % 65521; }
    return b * 65536 + a;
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
