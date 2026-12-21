import std;
import archive_zlib from "..";
fn law(index: i64, expected: bool, actual: bool, post: bool) {
    print(index, " ", if expected { 1 } else { 0 }, " ", if actual { 1 } else { 0 }, " ", if post { 1 } else { 0 });
}
fn main() { let streams = ["\x78\x9c\x03\x00\x00\x00\x00\x01", "\x78\x9c\x4b\x04\x00\x00\x62\x00\x62", "\x78\x9c\x4b\x4c\x02\x00\x01\x26\x00\xc4", "\x78\x9c\x4b\x4c\x4a\x06\x00\x02\x4d\x01\x27", "\x78\x9c\x4b\x4c\x4a\x4e\x01\x00\x03\xd8\x01\x8b", "\x78\x9c\x4b\x4c\x4a\x4e\x49\x05\x00\x05\xc8\x01\xf0", "\x78\x9c\x4b\x4c\x4a\x4e\x49\x4d\x03\x00\x08\x1e\x02\x56"];
    var k = 0;
    for n in 7 { for budget in 7 { for fault in 4 {
        var b = str(""); b.append(streams[n]);
        if fault == 1 { b[1] ^= 1; } if fault == 2 { b[b.len - 1] ^= 1; } if fault == 3 { b[2] = 7; }
        var x = str("!"); let rc = archive_zlib::unpack_stream(b, budget, x);
        let want = fault == 0 && n <= budget; let expected = if want { str("!", "abcdef"[0..n]) } else { str("!") };
        law(k, want, rc == 0, x[..] == expected[..]); k += 1;
    } } }
    var zs = str(""); var ds = str("");
    let ps_rc = archive_zlib::pack_stored("hello zlib!", 64, zs);
    let us_rc = archive_zlib::unpack_stream(zs, 64, ds);
    var zf = str(""); var df = str("");
    let pf_rc = archive_zlib::pack_fixed("hello zlib!", 64, zf);
    let uf_rc = archive_zlib::unpack_stream(zf, 64, df);
    law(k, true, ps_rc == 0 && us_rc == 0 && pf_rc == 0 && uf_rc == 0 && archive_zlib::is_zlib(zs) && !archive_zlib::is_zlib("no"), ds[..] == "hello zlib!" && df[..] == "hello zlib!");
}
