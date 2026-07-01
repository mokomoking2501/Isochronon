# D14N Npcap roundtrip pcap artifact 研究

## 范围

- 任务：在 D13N `native_npcap_send_capture_roundtrip` 的 exact-match 结果上增加手动 pcap artifact 入口。
- 运行阶段：native manual smoke；自动验证只覆盖 no-live / no-allow。
- 证据类别：本地 / 参考现有实现；不声明实机、pcap/tshark、设备互操作或认证 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D11N capture artifact | `lockwire/driver/native/native.mbt` `native_npcap_capture_pcap_artifact` | capture 到任意 frame 后写 classic pcap artifact；缺 interface/out/allow 时不打开 adapter、不创建文件。 | 采纳 pcap writer 与安全阀模式 | D14N 需要同样的 artifact 证据面，但必须等待 exact-match roundtrip。 |
| D13N roundtrip | `lockwire/driver/native/native.mbt` `native_npcap_send_capture_roundtrip` | 显式 `allow_send` + `allow_capture` 后发送 synthetic Ethernet frame，并尝试捕获完全相同 bytes。 | 采纳 exact-match verdict | 避免把任意 background frame 写成 roundtrip 证据。 |
| README native boundary | `lockwire/README.mbt.md` | Npcap manual runners 均明确 no-allow 不打开 NIC，FramePool/roundtrip 不等同 pcap/tshark 或认证。 | 采纳边界措辞 | 新入口必须继续保持 manual smoke 而非 live validation claim。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| pcap artifact 证据 | `NativeNpcapRoundtripPcapArtifactReport` | `lockwire/driver/native` public report，root `lockwire` re-export | 和 D11N/D13N report 风格一致，便于 TASKS evidence 与 CLI 输出审计。 |
| 手动入口 | `native_npcap_roundtrip_pcap_artifact(interface_name, output_path, allow_send?, allow_capture?, capture_attempts?, ...)` | `lockwire/cmd/main` `npcap-roundtrip-pcap` | 复用 D13N roundtrip 与 D11N pcap writer，不新增 C ABI。 |
| evidence 分层 | `live_roundtrip_evidence` 与 `live_roundtrip_pcap_evidence` 分开 | report + CLI line | roundtrip 成功不等于 artifact 写入成功；artifact 写入成功也不能扩大为 pcap/tshark 解析或设备互操作。 |

## 风险与开放问题

- 同一 NIC 是否能捕获到 outbound synthetic frame 仍依赖 Npcap/网卡/系统策略。
- 本任务只写 classic pcap 文件，不运行 tshark 解析，不证明 pcap 外部工具链已经验收 live artifact。
- 若 D13N 未捕获 exact-match frame，不应写 pcap；否则会把非 roundtrip evidence 混入 artifact。
- 后续真实验证仍需要用户手动提供 interface、权限、网络环境和可归档外部工具输出。

## 实现目标

- `lockwire/driver/native/native.mbt`：新增 report/API，复用 D13N + pcap writer。
- `lockwire/cmd/main/main.mbt`：新增 `npcap-roundtrip-pcap --iface NAME --out PATH --allow-send --allow-capture --timeout-ms N --attempts N`。
- `lockwire/Lockwire.mbt`、`lockwire/Lockwire_test.mbt`：root re-export 与 facade no-allow 覆盖。
- `lockwire/driver/native/native_test.mbt`、`native_wbtest.mbt`：覆盖 missing iface/out/allow 下 no-open/no-write。
- `lockwire/README.mbt.md`、`TASKS.md`：记录 manual artifact 入口和 blocker 边界。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V 剩余 blocker 与 D13N 归档边界。
- `lockwire/driver/native/native.mbt`，访问日期 2026-07-01：D11N pcap writer 与 D13N exact-match roundtrip 实现。
- `lockwire/README.mbt.md`，访问日期 2026-07-01：当前 Npcap manual runner 文档边界。
