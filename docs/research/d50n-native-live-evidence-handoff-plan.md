# D50N Native Live Evidence Handoff Plan 研究

## 范围
- 任务：从 D49 已检查的 ready session 生成实机执行 handoff plan。
- 运行阶段：Lockwire native driver evidence tooling；插网卡前的人工执行交接。
- 证据类别：本地脚本、checked session summary、live runner/checker command plan；本轮不产生实机 NIC、live pcap、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D49 session checker | `scripts/check-native-live-evidence-session.ps1` | 校验 D48 session summary、command logs、bundle/guarded summary 和 no-live/ready policy。 | 采纳 | D50 必须先确认 session 是可 handoff 的 ready/no-live package。 |
| D46 guarded runner | `scripts/run-native-live-evidence-bundle.ps1` | live 执行必须显式 `-AllowLiveExecution` 且 `-ConfirmInterfaceName` 与 bundle selected interface 完全匹配。 | 采纳 | handoff plan 的第一条命令必须使用该入口，并保留强确认参数。 |
| D47 guarded checker | `scripts/check-native-live-evidence-guarded-run.ps1` | 可要求 `-RequireLiveExecution`、`-RequireReadyBundle`、`-RequireExecutedLiveCommands` 和 pcap/TShark policy。 | 采纳 | handoff plan 的第二条命令必须审计 live run summary。 |
| 直接执行 live | 直接调用 D46 live path | 会打开 NIC。 | 拒绝纳入 D50 | D50 只生成人工确认命令，不执行 live I/O。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| handoff 生成器 | `native-live-evidence-handoff-plan.ps1` | `-SessionSummaryPath ... -LiveOutDir ...` | 把 checked ready session 转成两条明确命令，避免人工拼错 bundle path/interface/checker policy。 |
| 强确认 | command args 包含 `-AllowLiveExecution` 和 exact `-ConfirmInterfaceName` | JSON + `.commands.txt` | 让实机执行仍保持人工确认，不让 session wrapper 默默开 NIC。 |
| 后置审计 | 第二条命令固定 `check-native-live-evidence-guarded-run.ps1 -RequireLiveExecution -RequireExecutedLiveCommands` | JSON + `.commands.txt` | live run 后必须验证命令实际执行和 evidence policy。 |
| no-live 边界 | handoff generator 固定 `executes_live_io=false` | stdout/summary | 本轮只证明交接命令可生成，不证明 live raw frame。 |

## 风险与开放问题
- handoff plan 包含会打开 NIC 的命令文本；脚本本身不执行这些命令。
- handoff plan 只降低人工拼接错误，不替代 live runner 的 `-ConfirmInterfaceName` 保护，也不替代 D47 live summary checker。
- 真正 live evidence 仍需要操作员在插网卡后执行 handoff command，并归档 D46/D47 输出。

## 实现目标
- `scripts/native-live-evidence-handoff-plan.ps1`：新增 checked-session 到 live command handoff 的 no-live 生成器。
- `lockwire/README.mbt.md`：增加 handoff 命令和 evidence boundary。
- `TASKS.md`：归档 D50N，并保持 `D1V` blocked。

## 来源
- `scripts/check-native-live-evidence-session.ps1`，访问日期 2026-07-02：ready session checker 参数与输出。
- `scripts/run-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：`-AllowLiveExecution` / `-ConfirmInterfaceName` live gate。
- `scripts/check-native-live-evidence-guarded-run.ps1`，访问日期 2026-07-02：live summary checker 参数。
- `_build/lockwire-live-evidence-session-d49-ready/native-live-evidence-session-summary.json`，访问日期 2026-07-02：ready session 字段样例。
