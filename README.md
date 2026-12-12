# k-archive-zlib

K0286 · 压缩封装 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

单个无预设字典的 zlib 流，校验头部、窗口、原始压缩数据与 Adler-32。内含 Kense 纯 K DEFLATE 模块，压缩数据及输出各至多 64 MiB。具名接口只校验相对路径，不落盘，不支持串接流。

## 使用与验证

在消费项目运行 `k add kense-labs/k-archive-zlib` 和 `k lock`，然后在源码中使用 `import archive_zlib;`。

[实现](archive_zlib.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

系统 zlib 生成的 abcdef 长度 0–6 前缀流，预算 0–6，正常、损坏头部、校验和与保留块类型。按原始前缀比对输出并检查失败原值。大块数据和目录边界见端到端。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
