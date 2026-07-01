# D33N UDP Loopback Preflight Manifest 研究

## 范围

- 任务：`D33N-UDP-LOOPBACK-PREFLIGHT-MANIFEST`。
- 运行阶段：Lockwire native driver 本地预检与 evidence manifest。
- 证据类别：本地 native UDP loopback、CLI、PowerShell runner、manifest checker；不包含真实 NIC、raw Ethernet、pcap/tshark、设备互操作或认证。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| UDP loopback smoke | `lockwire/driver/native/native.mbt`、`native_wbtest.mbt` | `native_udp_loopback_smoke()` 已验证 `127.0.0.1` open/bind/send/receive/timeout/close，并固定 `live_nic_evidence=false`。 | 采纳 | 这是本地 socket ABI 的真实 native smoke，应进入统一 preflight 证据包。 |
| CLI manual runners | `lockwire/cmd/main/main.mbt` | Npcap/raw-socket 已有结构化 CLI 输出，UDP loopback 之前只在 MoonBit test 内可见。 | 扩展 | 插网卡前需要一条不打开 NIC 的命令，作为 native 环境和 UDP C ABI 的快速证据。 |
| Preflight runner | `scripts/native-live-preflight.ps1` | runner 统一记录 Npcap/raw-socket 命令、stdout/stderr hash、`may_open_nic` 和 manifest。 | 采纳 | UDP loopback 应作为 `may_open_nic=false` 的 native-only 命令进入同一 manifest。 |
| Manifest checker | `scripts/check-native-preflight-manifest.ps1` | checker 可校验 no-live/live attempt、环境快照、pcap/TShark checker 和 live evidence fields。 | 扩展 | 增加 `-RequireUdpLoopbackSmoke`，让预检证据包能强制证明本地 UDP loopback 已运行且不是 live NIC evidence。 |
| D32S UDP C stub split | `docs/research/d32s-native-udp-c-stub-ability-split.md` | UDP C ABI 已按 Windows/POSIX/unsupported 能力族拆分并有 catalog/script/test 约束。 | 采纳 | D33N 不再拆 C 文件，只把已拆好的 UDP 能力纳入统一验证入口。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| CLI 输出 | `udp-loopback-smoke --timeout-ms N` | `lockwire/cmd/main` | 复用 `NativeUdpLoopbackSmokeReport`，输出 `loopback_smoke_passed`、`timeout_is_benign`、`local_loopback_evidence`、`live_nic_evidence=false`。 |
| runner 接入 | native-only local command | `scripts/native-live-preflight.ps1` | 只在 `-Target native` 中执行，避免 `wasm-gc` no-live 预检被 native-only FFI 阻断。 |
| manifest policy | `-RequireUdpLoopbackSmoke` | `scripts/check-native-preflight-manifest.ps1` | 审计时可要求 manifest 中存在 `udp loopback smoke`，且 command 必须 `may_open_nic=false` 并输出本地 evidence token。 |
| 证据边界 | local loopback evidence | README / TASKS | 证明 OS UDP socket ABI 和本地 C stub 运行，不证明 raw NIC、pcap/tshark、Linux raw socket 权限或设备互操作。 |

## 风险与开放问题

- UDP loopback 使用本地 OS socket 路径，不打开网卡；它不能替代 Npcap/raw socket 的真实 raw frame evidence。
- `-Target wasm-gc` 没有 native C FFI；preflight runner 必须跳过 UDP loopback 命令，checker 的 `-RequireUdpLoopbackSmoke` 只适用于 native manifest。
- CLI 捕获 native exception 后应输出失败字段而不是让 manifest 命令崩溃，便于证据包记录本机 native 环境问题。

## 实现目标

- `lockwire/cmd/main/main.mbt`：新增 `udp-loopback-smoke --timeout-ms N` 和结构化输出行。
- `scripts/native-live-preflight.ps1`：native target 默认加入 `udp loopback smoke`，记录为 `may_open_nic=false`，manifest 增加 `udp_loopback_smoke_included`。
- `scripts/check-native-preflight-manifest.ps1`：新增 `-RequireUdpLoopbackSmoke`，校验 command、stdout evidence token 和 no-NIC 边界。
- `lockwire/README.mbt.md`：登记 CLI、preflight checker 和证据边界。
- `TASKS.md`：归档 D33N，并保持 D1V locked。

## 来源

- `lockwire/driver/native/native.mbt`、`native_wbtest.mbt`，访问日期 2026-07-01：`NativeUdpLoopbackSmokeReport` 和 native loopback/timeout smoke。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：现有 CLI 结构化 smoke 输出模式。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：native preflight manifest/log runner。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：manifest policy checker。
- `docs/research/d32s-native-udp-c-stub-ability-split.md`，访问日期 2026-07-01：UDP C stub 能力族拆分边界。
