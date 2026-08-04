# AR7M5P CiA 402 SafeOp read-only observation profile

## 问题

AR7M6 需要为 exact SafeOp provider operation 建立 ProjectRevision/RunProfilePlan。
历史 `CiA402EnableFaultReset` protocol 明确包含 controlword、mode 和 target-position write，
若直接复用，会让只读验证工程声明一个本次绝不执行的写路径。

## 实现边界

`profile_cia402` 新增独立的：

- `cia402_safeop_readonly_observation_contracts()`；
- `cia402_safeop_readonly_observation_protocol()`。

`isocontract.ValueSchema` 同步增加 exact `I16Value`，canonical label 为 `i16`，范围固定
`-32768..32767` 并由 codec roundtrip 验证；不会把 actual current/torque/touchprobe
status 扩宽成 I32。

`axis.mode_display` 按 CiA 402 的应用语义固定为 signed I8。厂商 ESI 将对应 PDO entry
标为 `USINT` 是线缆侧原始八位声明；它不会迫使应用 contract 改成无符号整数。后续
MoonECAT semantic bridge 必须显式完成原始八位到 I8 的位模式归一化，并为该转换提供
测试，不能在本 profile 中泄露 ESI/PDO 表示。

它只描述用户 ESI TxPDO 中八个 drive→controller observed values：StatusWord、actual
position/velocity、mode display、actual current/torque、touchprobe status/position。按首轮
4 ms 周期给出 8 ms freshness/timeout。protocol 的每个 interaction 均以 `.observe`
结尾，没有 controlword、mode、target 或其他 write interaction。

## 所有权与非声明

该 package 只拥有“数据是什么意思”的 CiA 402 semantic profile。ESI、CoE、SM/FMMU、
PDO byte layout、WKC、ESM 和循环执行仍由 MoonECAT 拥有；Lockwire 不导入本 package。
本任务不解码现场 sample、不打开 NIC、不创建 permit/capture/claim，也不证明 SafeOp/PDO
硬件能力。
