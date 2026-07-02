# D55N Native Live Evidence Handoff Checker 研究

## 范围
- 任务：为 D50N `live-evidence-handoff-plan.json` 增加独立 checker。
- 运行阶段：Lockwire native driver evidence tooling；插网卡前的 handoff artifact 二次审计。
- 证据类别：本地脚本、checked session summary、bundle summary、handoff commands text；本轮不产生实机 NIC、live pcap、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D50 handoff generator | `scripts/native-live-evidence-handoff-plan.ps1` | 从 ready session 生成 `live-evidence-handoff-plan.json` 和两条人工命令；生成器本身 `executes_live_io=false`。 | 采纳 | checker 应该审计该 JSON 与 commands text，而不是重新生成命令。 |
| D49 session checker | `scripts/check-native-live-evidence-session.ps1` | 校验 session schema/status、bundle/guarded summary、command log hash、ready/no-live/pcap/TShark policy，并输出 `session_check=PASS`。 | 采纳 | handoff plan 中记录了该 checker 的 stdout/stderr/hash，D55N 需要验证它确实通过且没有 live 参数。 |
| D45 bundle checker | `scripts/check-native-live-evidence-bundle.ps1` | 校验 bundle summary、readiness/plan artifact、命令日志与 adapter policy。 | 采纳 | handoff plan 引用 bundle summary hash，D55N 需要确认 bundle 与 source session 一致。 |
| D47 guarded run checker | `scripts/check-native-live-evidence-guarded-run.ps1` | live 执行后可要求 `-RequireLiveExecution`、`-RequireReadyBundle`、`-RequireExecutedLiveCommands`。 | 采纳 | handoff 的第二条人工命令必须是这个后置 checker，避免 live 执行后缺审计。 |
| 直接执行 handoff command | 运行 `live-evidence-handoff.commands.txt` 第一条命令 | 可能打开选定 NIC。 | 拒绝纳入 D55N | D55N 是 checker，默认不运行 handoff command，不产生 live I/O。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| handoff checker | `check-native-live-evidence-handoff-plan.ps1` | `-HandoffPlanPath ... -RequireNoLiveExecution -RequireReady` | 把交接包从“可生成”推进到“可审计”，方便插网卡前复核。 |
| source session 锁定 | 校验 source session 文件存在、SHA256 匹配、schema/status/adapter/selected interface 与 handoff 一致 | JSON artifact | 防止 handoff command 引用旧 session 或被手工篡改。 |
| bundle 锁定 | 校验 bundle summary 文件存在、SHA256 匹配、schema/status/adapter 与 session 一致 | JSON artifact | 确保 live runner 使用的 bundle 就是已审计的 bundle。 |
| 人工命令形状 | 第一条命令必须带 `-AllowLiveExecution` 和 exact `-ConfirmInterfaceName`；第二条必须带 `-RequireLiveExecution` 与 `-RequireExecutedLiveCommands` | JSON `commands[]` 和 `.commands.txt` | 保留 live 开关的显式人工确认，并保证 live 后置审计不可省略。 |
| no-live 边界 | checker 固定只读 JSON/log/text artifact，不执行 `commands[].command_line` | stdout/exit code | 与 D50N 一样只证明交接包自洽，不声称真实 NIC evidence。 |

## 风险与开放问题
- handoff artifact 中包含可打开 NIC 的命令文本，checker 必须只校验文本和参数，不执行命令。
- ready handoff 依赖 source session 已经由 D49 checker 通过；D55N 只验证记录和引用未漂移，不替代 D46/D47 的 live 执行后验证。
- failed handoff 只能在显式 `-AllowFailed` 时通过审计，用于负例归档；不能被误当作可执行交接包。
- 真实 live evidence 仍需要操作员在插网卡后执行 handoff command，并归档 guarded summary 与 checker 输出。

## 实现目标
- `scripts/check-native-live-evidence-handoff-plan.ps1`：新增 handoff summary checker。
- `scripts/native-live-evidence-handoff-plan.ps1`：在 summary 中显式记录 `adapter`，并同步到 `source_session`、`bundle`、`live_execution`。
- `lockwire/README.mbt.md`：登记 handoff checker 命令和 evidence boundary。
- `TASKS.md`：归档 D55N，并保持 `D1V` blocked。

## 来源
- `scripts/native-live-evidence-handoff-plan.ps1`，访问日期 2026-07-02：handoff summary schema、commands text 与 no-live 生成器行为。
- `scripts/check-native-live-evidence-session.ps1`，访问日期 2026-07-02：session checker 参数、`session_check=PASS` 输出与 ready/no-live policy。
- `scripts/check-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：bundle schema、adapter/status 与 artifact/hash 校验规则。
- `scripts/check-native-live-evidence-guarded-run.ps1`，访问日期 2026-07-02：live 后置 checker 的 `-RequireLiveExecution` / `-RequireExecutedLiveCommands` 约束。
- `_build/lockwire-live-evidence-handoff-d50-ready/live-evidence-handoff-plan.json`，访问日期 2026-07-02：ready handoff 字段样例。
