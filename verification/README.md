# 有限域契约验证

- 实现提交 `d6c6e9e553b0eefee9969843841bd567e0b60775`，工具 `k v0.8.5 (runtime 05df1a2ae2ee)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为单个无预设字典的 zlib 流，校验头部、窗口、原始压缩数据与 Adler-32。内含 Kense 纯 K DEFLATE 模块，压缩数据及输出各至多 64 MiB。具名接口只校验相对路径，不落盘，不支持串接流。
- [独立判据及枚举](model.k) 生成 197 个观察值，期望为真的有 29 个，为假的有 168 个。
- 输入边界为系统 zlib 生成的 abcdef 长度 0–6 前缀流，预算 0–6，正常、损坏头部、校验和与保留块类型。按原始前缀比对输出并检查失败原值。大块数据和目录边界见端到端。
- 契约文件 SHA-256 为 `695670482454bd2c25b12206498a8e7055177e9e558785d3e6065ae16af6296d`。

## 结果

```text
states: 393 generated, 197 distinct, 0 left on queue, depth 2
actions (times enabled): Done=196 Evaluate=196
VERDICT: PASS
states: 395 generated, 198 distinct, 0 left on queue, depth 2
actions (times enabled): Done=197 Evaluate=197
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `adler(data) != expected` 改为 `adler(data) == expected` 后，第 0 号观察值出现反例。预期 1，实际 0，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
