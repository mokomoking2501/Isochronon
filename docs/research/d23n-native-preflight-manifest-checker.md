# D23N 原生预检证据清单校验器研究

## 范围

- 任务：`D23N-NATIVE-PREFLIGHT-MANIFEST-CHECKER`。
- 运行阶段：Lockwire native driver 手动验证工具。
- 证据类别：本地脚本 / JSON manifest / hash 校验；不包含实机证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D22N manifest | `scripts/native-live-preflight.ps1` | 非 `-PlanOnly` 路径写入 `preflight-manifest.json`，记录 command counts、`may_open_nic`、`live_attempt_permitted`、stdout/stderr 路径、bytes 和 SHA256。 | 采纳 | checker 应以 D22N schema 为唯一输入，不重新执行底层命令。 |
| D22N 研究记录 | `docs/research/d22n-native-preflight-evidence-manifest.md` | manifest/hash 只证明本地输出被记录，不证明 pcap/tshark、权限或设备互操作。 | 采纳 | checker 只做完整性和安全阀校验，不提升证据等级。 |
| Windows native 约束 | `scripts/native-live-preflight.ps1` | VC native shell 下 `Get-FileHash` 不可靠，runner 改用 .NET SHA256。 | 采纳 | checker 也使用 .NET SHA256，保证同一环境可运行。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、pcap/tshark、权限实跑和设备互操作仍 locked。 | 部分采纳 | checker 让后续实机 evidence 包可审计，但不解除 blocker。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Manifest 完整性 | `scripts/check-native-preflight-manifest.ps1` | `-ManifestPath PATH` | 独立复查 schema、counts、command status、exit code、日志路径、bytes 和 hash。 |
| 安全阀模式 | `-RequireNoLiveAttempt` / `-RequireLiveAttempt` | 验证 no-live 或显式 live/manual run | no-live CI/本地预检可以要求零 `may_open_nic`；实机预检可以要求确实进入 live/manual 尝试形状。 |
| 失败审计 | `-AllowFailedCommands` | 归档失败 run 的诊断包 | 默认失败命令会让校验失败；需要归档失败证据时可显式允许。 |
| 路径解析 | `-RootDir` | 相对路径 manifest/log | D22N manifest 使用相对路径，checker 应可从 workspace root 或指定根目录校验。 |

## 风险与开放问题

- checker 验证日志完整性和 manifest 自洽，不解析每条 CLI 输出中的 `live_*_evidence` 字段语义。
- `-RequireLiveAttempt` 只证明 manifest 里记录了显式 interface+allow 形状和 `may_open_nic` 命令，不证明真实帧收发成功。
- 如果后续 manifest schema 变更，需要同步 checker 和研究记录。

## 实现目标

- `scripts/check-native-preflight-manifest.ps1`：校验 D22N manifest、日志文件、hash、counts 和安全阀模式。
- `lockwire/README.mbt.md`：记录 checker 用法。
- `TASKS.md`：归档 `D23N-NATIVE-PREFLIGHT-MANIFEST-CHECKER`，并回填 D1V 的本地 evidence package 审计能力。

## 来源

- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：D22N manifest schema 与 hash 生成方式。
- `docs/research/d22n-native-preflight-evidence-manifest.md`，访问日期 2026-07-01：manifest/log 证据边界。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
