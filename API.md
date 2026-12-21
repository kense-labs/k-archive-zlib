# 压缩封装接口草案

建议导入名为 `archive_zlib`。以下为讨论用伪签名，未承诺 K ABI。

```text
unpack_stream(input, options) -> Result
zlib_diagnostic(error) -> Diagnostic
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 归档输入与资源预算，首个夹具使用「为压缩封装构造最小有效归档输入与资源预算，调用 unpack_stream。对照组覆盖空文件、嵌套目录与大块数据」 |
| 成功 | 返回数据块与元信息，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。损坏数据或超过额度时停止 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |

## 扩展接口

- `is_zlib(s) -> bool`：校验 2 字节 zlib 头部（CM=8、CINFO<=7、校验余数为 0）与最小长度。
- `pack_stored(data, budget, out) -> i64`：将输入封装为 RFC 1950 zlib 存储流（含 Adler-32 尾部）。
- `pack_fixed(data, budget, out) -> i64`：将输入封装为固定 Huffman zlib 流（含 Adler-32 尾部）。
