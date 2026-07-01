# D25N 原生预检 pcap artifact checker 集成研究

## 范围

- 任务：`D25N-NATIVE-PREFLIGHT-PCAP-CHECK-GATE`。
- 运行阶段：Lockwire native live preflight runner 的证据包增强。
- 证据类别：本地脚本 / manifest / pcap artifact checker 日志；不包含 live NIC、tshark 或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D21N preflight runner | `scripts/native-live-preflight.ps1` | 统一执行 discovery、no-live dry-run 和显式 interface+allow 的 Npcap/raw-socket 命令，命令日志进入 manifest。 | 采纳 | checker 应成为同一证据包中的后置命令，而不是另建分散流程。 |
| D22N/D23N manifest checker | `scripts/check-native-preflight-manifest.ps1` | 校验 `commands` 中每个命令的 status、exit code、stdout/stderr bytes 和 SHA256。 | 采纳 | 只要 pcap checker 也作为 command record 记录，就能复用现有 manifest 审计。 |
| D24N pcap artifact checker | `scripts/check-native-pcap-artifact.ps1` | 独立校验 classic pcap 文件结构、最小 packet 数、可选 EtherType 和 SHA256。 | 采纳 | preflight 的 live/manual pcap 输出可选接入该 checker。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、pcap/tshark、权限实跑和设备互操作仍 locked。 | 部分采纳 | D25 只增强证据包自审，不替代外部 packet oracle。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 可选 gate | `-CheckPcapArtifacts` | `scripts/native-live-preflight.ps1` | 默认 no-live 行为不变；实机 run 可显式要求 pcap artifact 通过结构校验。 |
| 统一证据记录 | `Invoke-LoggedCommand` | MoonBit CLI 与 checker 共用 stdout/stderr/hash record | 保持 D23 manifest checker 对所有命令统一校验。 |
| artifact 语义 | checker 命令 `may_open_nic=false` | manifest `commands` | checker 只读本地文件，不打开网卡；live attempt 仍由原始 Npcap/raw-socket 命令标记。 |
| EtherType 对齐 | `-RequireEtherType $Ethertype` | checker 参数 | 与 preflight 的 frame/filter 默认 `0x88b5` 对齐，便于 roundtrip artifact 自审。 |

## 风险与开放问题

- `-CheckPcapArtifacts` 可能让 live preflight 在 capture 超时或未写 artifact 时失败；这是显式 gate 行为，不应默认开启。
- checker 通过只说明 artifact 文件结构和 EtherType 自洽，不说明包来自真实设备、外部网络或 tshark oracle。
- no-live dry-run 不创建 pcap artifact，因此不会执行 checker；`-PlanOnly` 只显示计划命令。

## 实现目标

- `scripts/native-live-preflight.ps1`：新增 `-CheckPcapArtifacts`，并把 pcap checker 作为 logged command 纳入 manifest。
- `lockwire/README.mbt.md`：记录实机 preflight 可选 artifact checker gate。
- `TASKS.md`：归档 `D25N-NATIVE-PREFLIGHT-PCAP-CHECK-GATE`，并回填 D1V 的证据包自审边界。

## 来源

- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：D21/D22 preflight runner 与 manifest command record。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：manifest command log/hash 校验规则。
- `scripts/check-native-pcap-artifact.ps1`，访问日期 2026-07-01：classic pcap artifact checker。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
