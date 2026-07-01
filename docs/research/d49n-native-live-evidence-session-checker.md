# D49N Native Live Evidence Session Checker 研究

## 范围
- 任务：为 D48N `native-live-evidence-session-summary.json` 增加独立 checker。
- 运行阶段：Lockwire native driver evidence tooling；插网卡前证据会话的归档后二次审计。
- 证据类别：本地脚本、session summary、bundle summary、guarded summary、stdout/stderr hash；本轮不产生实机 NIC、live pcap、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D48N session | `scripts/native-live-evidence-session.ps1` | 运行 bundle、bundle checker、guarded dry-run、guarded checker，并写 `native-live-evidence-session-summary.json`。 | 采纳 | checker 的主输入就是该 summary。 |
| D45N bundle checker | `scripts/check-native-live-evidence-bundle.ps1` | 校验 bundle schema、artifact hash、readiness/plan 和 ready/pcap/TShark policy。 | 采纳 | D49 不重复全部深层规则，但要验证 session 引用的 bundle summary 与 command stdout 自洽。 |
| D47N guarded checker | `scripts/check-native-live-evidence-guarded-run.ps1` | 校验 guarded summary、bundle hash、planned/live command records 和 no-live/live policy。 | 采纳 | D49 要求 session 内的 guarded checker 已以 `-RequireNoLiveExecution` 运行。 |
| 重新执行 D44N-D47N | 直接调用 session 或子脚本 | 会重新生成证据。 | 拒绝纳入 D49 | D49 是归档后二次审计，只读现有 artifacts，不改变 evidence package。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 顶层校验器 | `check-native-live-evidence-session.ps1` | `-SessionSummaryPath ... [-RequireReady]` | 让 D48 session package 可独立归档和复核。 |
| no-live policy | 固定要求 `executes_live_io=false`，并要求 guarded checker 使用 `-RequireNoLiveExecution` | 默认行为 | 防止 session summary 被篡改成 live evidence claim。 |
| artifact/hash 校验 | 复查 session artifacts、四个 command stdout/stderr bytes/SHA256、bundle/guarded summary schema | summary-only checker | 不重新运行可能开 NIC 的命令，保持审计只读。 |
| ready 变体 | `-RequireReady`、`-RequirePcapArtifactChecks`、`-RequirePcapTSharkChecks` | checker flags | 复核实机前 ready bundle 的 policy 已经进入 session。 |

## 风险与开放问题
- checker 只证明 D48 session summary 和引用文件自洽；不证明 raw frame 收发、设备互操作、pcap/tshark oracle 或认证。
- 真实 live run 仍需要 D46 `-AllowLiveExecution -ConfirmInterfaceName` 加 D47 checker，不由 D49 执行。
- 后续可把 D49 checker 接入更大的 live evidence archive/package checker。

## 实现目标
- `scripts/check-native-live-evidence-session.ps1`：新增只读 session checker。
- `lockwire/README.mbt.md`：增加 checker 命令和 evidence boundary。
- `TASKS.md`：归档 D49N，并保持 `D1V` blocked。

## 来源
- `scripts/native-live-evidence-session.ps1`，访问日期 2026-07-02：session summary schema 与 command/artifact 字段。
- `scripts/check-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：bundle checker 风格与 artifact hash 校验方式。
- `scripts/check-native-live-evidence-guarded-run.ps1`，访问日期 2026-07-02：guarded checker 风格与 no-live policy。
- `_build/lockwire-live-evidence-session-d48-noiface/native-live-evidence-session-summary.json`，访问日期 2026-07-02：`needs-interface` session 样例。
- `_build/lockwire-live-evidence-session-d48-ready/native-live-evidence-session-summary.json`，访问日期 2026-07-02：`ready` session 样例。
