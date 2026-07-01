# D24N 原生 pcap artifact 校验器研究

## 范围

- 任务：`D24N-NATIVE-PCAP-ARTIFACT-CHECKER`。
- 运行阶段：Lockwire native driver 手动 capture/roundtrip artifact 的离线审计工具。
- 证据类别：classic pcap 文件结构 / packet record / hash 校验；不包含 live NIC、tshark 或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| pcap writer C stub | `lockwire/driver/native/stub_pcap.c` | 写 classic pcap global header、version 2.4、snaplen、linktype，并逐包写 timestamp、included/original length 与 frame bytes。 | 采纳 | checker 应按当前 Lockwire-owned writer 的 artifact 形状校验，而不是依赖外部 tshark。 |
| Npcap artifact CLI | `lockwire/cmd/main/main.mbt` | `npcap-roundtrip-pcap` 与 `npcap-capture-pcap` 需要显式 interface/output/allow flag，成功后写 `_build/*.pcap`。 | 采纳 | checker 作为这些手动输出后的二次审计步骤。 |
| D22/D23 preflight evidence | `scripts/native-live-preflight.ps1`、`scripts/check-native-preflight-manifest.ps1` | runner/manifest/checker 能记录命令与日志，但不解析 pcap 文件内容。 | 采纳 | D24 补 artifact 文件层校验，与 manifest 校验互补。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、pcap/tshark、权限实跑和设备互操作仍 locked。 | 部分采纳 | D24 只能证明 artifact 自洽，不把 artifact checker 当成外部 oracle。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 文件结构校验 | `scripts/check-native-pcap-artifact.ps1` | `-PcapPath PATH` | 独立校验 classic pcap magic、版本、snaplen、linktype、record header 和 payload 长度。 |
| 最小证据门槛 | `-MinPackets N` / `-AllowEmpty` | 本地 smoke 或 live artifact 审计 | 默认要求至少 1 个 packet；允许显式 empty artifact 审计但不把它当成 capture 成功。 |
| 协议过滤证据 | `-RequireEtherType 0x88b5` | Lockwire synthetic frame / BPF filter 对齐 | 对 send/roundtrip smoke 可以确认 artifact 中至少存在目标 EtherType 的 Ethernet frame。 |
| 归档索引 | SHA256 summary | stdout / preflight evidence package | 后续实机归档可以把 checker 输出与 manifest/log 一起保存。 |

## 风险与开放问题

- checker 解析的是 classic pcap，不支持 pcapng；`lockwire/trace` 的 pcapng custom block 是另一条离线 trace artifact 路线。
- `-RequireEtherType` 只能证明文件中有目标 EtherType 的 Ethernet frame，不证明它来自真实设备或外部网络。
- checker 不替代 Wireshark/tshark、Npcap 权限验证、Linux raw socket 权限实跑或协议栈互操作 oracle。

## 实现目标

- `scripts/check-native-pcap-artifact.ps1`：校验 classic pcap artifact 的 header、record、长度、linktype、可选 EtherType 和 SHA256。
- `lockwire/README.mbt.md`：把 checker 挂到 `npcap-roundtrip-pcap` / `npcap-capture-pcap` 后续审计命令。
- `TASKS.md`：归档 `D24N-NATIVE-PCAP-ARTIFACT-CHECKER`，并回填 D1V 的 artifact 自洽审计能力边界。

## 来源

- `lockwire/driver/native/stub_pcap.c`，访问日期 2026-07-01：classic pcap writer header 与 packet record 写法。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：Npcap pcap artifact 手动命令入口。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：独立 checker 的 PowerShell/.NET SHA256 风格。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
