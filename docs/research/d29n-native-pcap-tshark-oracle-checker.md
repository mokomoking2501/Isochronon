# D29N 原生 pcap tshark oracle 校验器研究

## 范围

- 任务：`D29N-NATIVE-PCAP-TSHARK-ORACLE-CHECKER`。
- 运行阶段：Lockwire native pcap artifact 二次审计。
- 证据类别：本地脚本 / Wireshark TShark 外部工具 / pcap artifact oracle；不包含本轮 live NIC、权限实跑或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D24N pcap checker | `scripts/check-native-pcap-artifact.ps1` | 仓库内自写 classic pcap parser，可检查 magic/version/linktype/packet record/EtherType/SHA256。 | 保留 | 自写 checker 适合作为结构校验，但不是外部 Wireshark/tshark oracle。 |
| D25N preflight gate | `scripts/native-live-preflight.ps1` | `-CheckPcapArtifacts` 可把 D24 checker stdout/stderr/hash 放入同一 manifest。 | 后续扩展 | D29 先做独立 oracle checker；是否接入 preflight manifest 另拆任务。 |
| 本机 Wireshark | `C:\Program Files\Wireshark\tshark.exe` | `tshark -v` 返回 `TShark (Wireshark) 4.6.3`。 | 采纳 | 用户环境已有 Wireshark，可把 pcap artifact 交给外部解析器确认 frame/EtherType。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、pcap/tshark、权限实跑和设备互操作仍 locked。 | 部分采纳 | D29 只补 tshark oracle 工具，不生成真实 live pcap。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 外部 pcap oracle | `scripts/check-native-pcap-tshark.ps1` | `-PcapPath PATH [-RequireEtherType 0x88b5]` | 让后续 live pcap artifact 可被 Wireshark 解析，而不是只依赖本仓库 parser。 |
| 工具定位 | `-TSharkPath` 与默认路径探测 | PowerShell script | Windows 上 `tshark` 不一定在 PATH，默认检查 `C:\Program Files\Wireshark\tshark.exe`。 |
| 稳定摘要 | stdout summary | `frames`、`frame_bytes`、`pcap_sha256`、`fields_sha256` | 便于后续 manifest 记录外部 oracle 输出和 hash。 |
| EtherType gate | `-RequireEtherType` | tshark `eth.type` 字段 | 与 Lockwire synthetic frame 和 BPF filter `0x88b5` 对齐，能抓到错误 artifact。 |

## 风险与开放问题

- `tshark` 安装路径和版本可能不同；脚本支持 `-TSharkPath`，但自动 preflight 集成前仍需记录工具版本。
- 本轮只用 synthetic pcap 验证外部 parser，不证明真实网卡 capture、权限、设备互操作或认证。
- D29 尚未把 tshark checker 纳入 `native-live-preflight.ps1` manifest；后续应增加可选 gate，使 pcap checker 和 tshark checker 都能作为 command record 归档。

## 实现目标

- `scripts/check-native-pcap-tshark.ps1`：调用 tshark 解析 pcap frame fields，校验最小 frame 数和可选 EtherType。
- `lockwire/README.mbt.md`：记录 tshark checker 用法与证据边界。
- `TASKS.md`：归档 `D29N-NATIVE-PCAP-TSHARK-ORACLE-CHECKER`，并回填 D1V 的 tshark oracle 工具边界。

## 来源

- `scripts/check-native-pcap-artifact.ps1`，访问日期 2026-07-01：D24N 自写 classic pcap checker。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：D25N pcap artifact checker gate 的后续集成入口。
- `C:\Program Files\Wireshark\tshark.exe`，访问日期 2026-07-01：本机 TShark 4.6.3 外部解析器。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
