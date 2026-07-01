# D30N 原生 preflight tshark checker gate 研究

## 范围

- 任务：`D30N-NATIVE-PREFLIGHT-TSHARK-CHECK-GATE`。
- 运行阶段：Lockwire native live preflight evidence package。
- 证据类别：本地脚本 / manifest policy / Wireshark TShark 外部 oracle；不包含本轮 live NIC、权限实跑或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D25N preflight pcap gate | `scripts/native-live-preflight.ps1` | `-CheckPcapArtifacts` 在 pcap-producing Npcap 命令后追加 `check-native-pcap-artifact.ps1`，并把 stdout/stderr/hash 记录进 manifest。 | 采纳 | D30 复用同一 logged command 结构，TShark checker 也必须是 `may_open_nic=false`。 |
| D26N manifest policy | `scripts/check-native-preflight-manifest.ps1` | `-RequirePcapArtifactChecks` 要求 manifest 中存在内置 pcap checker command，并校验 `-PcapPath` / `-RequireEtherType`。 | 采纳 | D30 增加并行的 `-RequirePcapTSharkChecks`，避免把外部工具依赖混入旧 policy。 |
| D29N TShark checker | `scripts/check-native-pcap-tshark.ps1` | 独立调用 Wireshark/TShark 解析 pcap frame fields，输出 version、frame count、EtherType matches、pcap SHA256、fields SHA256。 | 采纳 | D30 把它从显式后续命令提升为可选 preflight manifest gate。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、权限实跑、设备互操作和认证 evidence 仍 locked。 | 保留 | D30 只补 evidence package 的外部 parser command 归档，不生成真实 live pcap。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| preflight TShark gate | `-CheckPcapWithTShark` | `scripts/native-live-preflight.ps1` | 明确外部工具依赖，避免改变 `-CheckPcapArtifacts` 的既有语义。 |
| manifest policy | `-RequirePcapTSharkChecks` | `scripts/check-native-preflight-manifest.ps1` | 实机归档后可强制确认 TShark checker command 存在且不打开网卡。 |
| manifest provenance | `pcap_tshark_check_requested` / `pcap_tshark_checker` | `preflight-manifest.json` | 让证据包能区分内置 pcap parser 与外部 Wireshark/TShark oracle。 |
| command safety | `may_open_nic=false` checker record | manifest command list | TShark checker 只读已生成 pcap 文件，不应被计为 live NIC open。 |

## 风险与开放问题

- `-CheckPcapWithTShark` 只在 pcap-producing Npcap 命令之后追加 checker；no-live run 会记录 requested flag，但不会生成 checker command，`-RequirePcapTSharkChecks` 应按预期失败。
- TShark checker 能证明 artifact 可被外部 parser 解析，但不能证明 artifact 来源是真实网卡或真实设备。
- 后续真实实机运行仍需要显式 `-InterfaceName`、`-AllowSend` / `-AllowCapture`、权限、设备和归档 pcap。

## 实现目标

- `scripts/native-live-preflight.ps1`：新增 `-CheckPcapWithTShark`，在 pcap-producing Npcap command 后追加 `check-native-pcap-tshark.ps1` logged command。
- `scripts/check-native-preflight-manifest.ps1`：新增 `-RequirePcapTSharkChecks`，校验 manifest flag、checker path、checker command、安全边界和必要参数。
- `lockwire/README.mbt.md`：更新 live preflight 示例和证据边界。
- `TASKS.md`：归档 `D30N-NATIVE-PREFLIGHT-TSHARK-CHECK-GATE`，回填 D1V 的 TShark manifest gate 边界。

## 来源

- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：D25N/D27N/D28N preflight manifest/log/environment/live-evidence 入口。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：D26N/D28N manifest policy checker。
- `scripts/check-native-pcap-tshark.ps1`，访问日期 2026-07-01：D29N 外部 Wireshark/TShark pcap oracle。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
