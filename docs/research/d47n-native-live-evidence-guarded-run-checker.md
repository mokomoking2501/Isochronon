# D47N Native Live Evidence Guarded Run Checker 研究

## 范围
- 任务：为 D46N `guarded-live-run-summary.json` 增加独立 checker。
- 运行阶段：Lockwire native driver evidence tooling；默认审计 no-live guarded run，不执行 live runner。
- 证据类别：本地脚本、既有 D45 bundle、D46 guarded run summary；本轮不产生实机 NIC、live pcap、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D46 guarded runner | `scripts/run-native-live-evidence-bundle.ps1` | 输出 `schema=lockwire.native-live-evidence-guarded-run.v1`，记录 bundle checker、bundle hash、plan path、planned/live command records、refusal reasons 与 `executes_live_io`。 | 采纳 | D47 应验证该 summary 的 schema、hash、mode 与 command records，而不是重新运行 live path。 |
| D45 bundle checker | `scripts/check-native-live-evidence-bundle.ps1` | 校验 bundle artifacts、readiness、plan、logs 与 ready/pcap/TShark policy。 | 采纳 | D47 复核 guarded run 中记录的 bundle checker command 与日志 hash。 |
| D46 dry-run summary | `_build/.../guarded-live-run-summary.json` | dry-run/refused 模式下 two planned commands 均 `executed=false`，但仍保留 `may_open_nic_when_run`。 | 采纳 | checker 必须区分“计划中可能开 NIC”和“本次实际未执行”。 |
| 只看 stdout token | `guarded_live_run_status=...` | 命令 stdout 可读，但不能防止 summary/log/bundle 后续被改。 | 拒绝作为唯一审计 | 需要 JSON + path + bytes + SHA256 复核。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| summary 二次审计 | `check-native-live-evidence-guarded-run.ps1` | `-GuardedRunSummaryPath ...` | 与 D42/D45 checker 模式一致，归档后可独立验收。 |
| no-live policy | `-RequireNoLiveExecution` | dry-run/refused 证据包默认可被强制为 no-live | 防止把 guarded summary 误读成实机 evidence。 |
| refusal/failed 审计 | `-AllowRefused` / `-AllowFailed` | 只有显式允许时才接受拒绝或失败 summary | 负例也可归档，但不会默认为 PASS。 |
| live summary 审计 | `-RequireLiveExecution` / `-RequireExecutedLiveCommands` | 后续真实 NIC 跑完后可要求 live command records 已执行并带日志 hash | 本轮不运行 live path，但 checker 先具备实机后审计形状。 |

## 风险与开放问题
- D47 checker 只能证明 D46 summary 和引用 bundle/log 在文件层自洽；它不证明真实设备互操作或认证。
- 真实 live summary 的有效性仍依赖 D21/D22/D23/D28/D30 的 manifest evidence field policy 与 pcap/TShark checker。
- 当前 guarded runner 仍只消费 Npcap live evidence plan；raw socket guarded bundle 可后续拆分。

## 实现目标
- `scripts/check-native-live-evidence-guarded-run.ps1`：新增 guarded run summary checker。
- `lockwire/README.mbt.md`：增加 checker 命令和 evidence boundary。
- `TASKS.md`：归档 D47N，并保持 `D1V` blocked。

## 来源
- `scripts/run-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：D46N summary schema 与 command records。
- `scripts/check-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：D45N checker 的 path/bytes/SHA256 模式。
- `docs/research/d46n-native-live-evidence-guarded-runner.md`，访问日期 2026-07-02：guarded runner 边界与非目标。
