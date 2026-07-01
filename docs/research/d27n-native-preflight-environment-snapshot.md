# D27N 原生预检环境快照研究

## 范围

- 任务：`D27N-NATIVE-PREFLIGHT-ENVIRONMENT-SNAPSHOT`。
- 运行阶段：Lockwire native preflight evidence package。
- 证据类别：本地脚本 / manifest provenance / 工具版本快照；不包含 live NIC、tshark 或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D22N manifest | `scripts/native-live-preflight.ps1` | 非 `-PlanOnly` 路径写入 `preflight-manifest.json`、命令日志、exit code、SHA256 与 live safety fields。 | 扩展 | 环境快照应进入同一个 manifest，而不是分散成另一个证据文件。 |
| D23N checker | `scripts/check-native-preflight-manifest.ps1` | 校验 schema、command counts、日志 bytes/hash、no-live/live-attempt policy。 | 扩展 | checker 应提供显式 `-RequireEnvironmentSnapshot`，默认兼容旧 manifest。 |
| D26N pcap policy | `scripts/check-native-preflight-manifest.ps1` | 用可选 policy 强制 manifest 包含 pcap checker gate，并检查其安全边界。 | 采纳模式 | 环境快照也应是可选强制策略，便于本地 CI 与实机归档分层使用。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、pcap/tshark、权限实跑和设备互操作仍 locked。 | 部分采纳 | provenance 只说明证据包来源，不提升为 live evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 环境来源 | manifest `environment` | `scripts/native-live-preflight.ps1` | 记录 workspace、OS、PowerShell、git、MoonBit toolchain，方便实机证据包复核。 |
| 工具命令快照 | `environment.tool_commands` | manifest JSON | 保存 `git rev-parse --short HEAD`、`git status --short`、`moon --version` 的命令、exit code 和输出。 |
| 工作区状态 | `git_dirty`、`git_status_line_count`、`git_status_sha256` | manifest JSON | 允许证据包说明是否在 dirty worktree 下生成，而不是只记录 commit。 |
| 可选审计策略 | `-RequireEnvironmentSnapshot` | `scripts/check-native-preflight-manifest.ps1` | 旧 manifest 默认不失败；实机归档可强制要求环境字段完整且工具命令成功。 |

## 风险与开放问题

- `git_status_short` 可能暴露本地未跟踪目录名；归档给外部前需要按项目需要脱敏。
- dirty worktree 不代表证据无效，但必须显式记录；当前本地 `MoonECAT/` 与 `profinet_master/` 参考目录会使 `git_dirty=true`。
- 环境快照只证明本地工具状态，不证明真实网卡打开、raw frame 收发、pcap/tshark、权限或设备互操作。

## 实现目标

- `scripts/native-live-preflight.ps1`：在非 `-PlanOnly` manifest 中写入 `environment` 快照。
- `scripts/check-native-preflight-manifest.ps1`：新增 `-RequireEnvironmentSnapshot` policy。
- `lockwire/README.mbt.md`：记录 manifest 环境快照与 checker 用法。
- `TASKS.md`：归档 `D27N-NATIVE-PREFLIGHT-ENVIRONMENT-SNAPSHOT`，并回填 D1V 的 provenance 边界。

## 来源

- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：D22N/D25N manifest 与 command record 生成路径。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：D23N/D26N checker policy 结构。
- `lockwire/README.mbt.md`，访问日期 2026-07-01：native preflight 用户入口与证据边界。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
