# k-archive-zlib

K0286 · 压缩封装 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

单个无预设字典的 zlib 流，校验头部、窗口、原始压缩数据与 Adler-32。内含 Kense 纯 K DEFLATE 模块，压缩数据及输出各至多 64 MiB。具名接口只校验相对路径，不落盘，不支持串接流。

## 架构与安装

根门面 [`archive_zlib.k`](archive_zlib.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import archive_zlib;`：

```sh
k add kense-labs/k-archive-zlib --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](archive_zlib.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：系统 zlib 生成的 abcdef 长度 0–6 前缀流，预算 0–6，正常、损坏头部、校验和与保留块类型。按原始前缀比对输出并检查失败原值。大块数据和目录边界见端到端。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
