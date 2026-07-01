# D21N 原生实机预检运行器研究

## 范围

- 任务：`D21N-NATIVE-LIVE-PREFLIGHT-RUNNER`。
- 运行阶段：Lockwire native driver 手动验证工具。
- 证据类别：本地 CLI / 脚本 / native smoke；不包含实机证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Npcap interface discovery | `lockwire/cmd/main/main.mbt`、`lockwire/README.mbt.md` | `npcap-list-ifaces` 输出可复制的 `\Device\NPF_{...}` 名称，`live_capture_evidence=false`。 | 采纳 | preflight runner 应先列接口，让用户把接口名带入后续手动命令。 |
| Npcap manual runners | `npcap-live-smoke`、`npcap-send-smoke`、`npcap-roundtrip-smoke`、`npcap-roundtrip-pcap`、`npcap-capture-pcap`、`npcap-capture-frame-pool` | send/capture/roundtrip/artifact/FramePool 手动入口已存在，send/capture 类命令要求 allow flag 或显式 interface；证据字段区分 attempted/opened/live evidence。 | 采纳 | runner 不再新增底层 ABI，只统一执行顺序和安全阀。 |
| Linux raw socket manual runner | `raw-socket-list-ifaces`、`raw-socket-smoke` | Linux 上可列 interface 并手动 send/capture；非 Linux 返回 unsupported，不伪造 live evidence。 | 采纳 | 同一 preflight runner 应覆盖 Windows Npcap 与 Linux raw socket。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame 收发、pcap/tshark、权限实跑和设备互操作仍 locked；其中 native runner 矩阵尚可本地闭合。 | 部分采纳 | 本任务只闭合 runner 矩阵，不解除 D1V。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 统一入口 | `scripts/native-live-preflight.ps1` | PowerShell runner | Windows/PowerShell 是当前主要开发环境；脚本可直接包住 `moon run lockwire/cmd/main`。 |
| 默认安全边界 | no-live preflight | `-PlanOnly` 或无 `-InterfaceName` / 无 allow flag | 默认只列接口、跑缺 interface/allow 的 dry-run，不打开网卡。 |
| 显式实机尝试 | `-InterfaceName` + `-AllowSend` / `-AllowCapture` | 手动 live/manual command matrix | 只有显式 interface 和 allow flag 才执行 may-open-NIC 命令。 |
| 证据边界 | 输出 `may_open_nic=true/false` 与原 CLI report | 脚本 stdout / pcap artifact path | 保留各 CLI 的原始 evidence fields，不把 runner 成功等同 live evidence。 |

## 风险与开放问题

- 该脚本会在显式 `-InterfaceName` 和 allow flag 下调用可能打开网卡的命令；默认路径不会打开网卡。
- `-Target native` 在 Windows 上仍需要先加载 MSVC/VC 环境，例如通过 `vcvars64.bat` 包裹 PowerShell 调用。
- 该任务不运行 tshark，不生成认证证据，不证明设备互操作，也不证明 Linux CAP_NET_RAW/root 权限路径。

## 实现目标

- `scripts/native-live-preflight.ps1`：统一 Npcap/raw socket discovery、dry-run、manual live command matrix。
- `lockwire/README.mbt.md`：记录 preflight runner 用法和安全边界。
- `TASKS.md`：归档 `D21N-NATIVE-LIVE-PREFLIGHT-RUNNER`，并把 D1V 中 native runner 矩阵从缺口转为已具备的本地工具。

## 来源

- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：现有 Npcap/raw socket CLI 命令与 allow flag。
- `lockwire/README.mbt.md`，访问日期 2026-07-01：当前手动验证命令和证据边界。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的 native runner 矩阵缺口。
