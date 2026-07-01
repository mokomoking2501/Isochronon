# D48N Native Live Evidence Session 研究

## 范围
- 任务：把 D44N-D47N 串成一个 no-live session wrapper，生成顶层 session summary。
- 运行阶段：Lockwire native driver evidence tooling；插网卡前的一键本地证据会话。
- 证据类别：本地脚本、readiness/bundle/guarded dry-run/checker；本轮不产生实机 NIC、live pcap、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D44N bundle | `scripts/native-live-evidence-bundle.ps1` | 生成 readiness、live plan、plan checker 和 `bundle-summary.json`，`executes_live_io=false`。 | 采纳 | session 的第一阶段直接复用 bundle，不再复制 readiness/plan 逻辑。 |
| D45N bundle checker | `scripts/check-native-live-evidence-bundle.ps1` | 二次校验 bundle artifacts、logs、plan 和 ready/pcap/TShark policy。 | 采纳 | session 需要显式记录 bundle checker stdout/stderr hash。 |
| D46N guarded runner | `scripts/run-native-live-evidence-bundle.ps1` | 默认 dry-run，不执行 live I/O，输出 `guarded-live-run-summary.json`。 | 采纳 | session 只调用 dry-run 路径，不提供 `-AllowLiveExecution`。 |
| D47N guarded checker | `scripts/check-native-live-evidence-guarded-run.ps1` | 校验 guarded summary、bundle hash、planned command records 和 no-live/live policy。 | 采纳 | session 最后一步应强制 `-RequireNoLiveExecution`。 |
| 直接让 session 执行 live | D46N 的 `-AllowLiveExecution` 路径 | 可打开 NIC，需要 `-ConfirmInterfaceName`。 | 拒绝纳入 D48 | D48 目标是插网卡前 no-live 证据会话；真实执行仍由 D46/D47 显式命令承接。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 顶层会话 | `native-live-evidence-session.ps1` | `-OutDir ... [-InterfaceName ... -RequireReady]` | 让 readiness/bundle/guarded dry-run/checker 一次完成并归档。 |
| 证据摘要 | `native-live-evidence-session-summary.json` | 记录四个子命令、artifact hash、bundle/guarded 状态 | 方便后续提交、拷贝或实机前复核。 |
| no-live 边界 | session 固定 `executes_live_io=false` | 不暴露 `-AllowLiveExecution` | 防止一键会话误开 NIC；live path 保持显式人工确认。 |
| ready 变体 | `-InterfaceName` + `-RequireReady` | 使用 D44/D45/D46/D47 的 ready policy | 插网卡前可验证选中 interface 已在 discovery 中。 |

## 风险与开放问题
- session 只证明本机 no-live evidence pipeline 可复跑；不证明 raw frame 收发、设备互操作、pcap/tshark oracle 或认证。
- 真实 live run 仍需要人工选择 interface，并通过 D46 `-AllowLiveExecution -ConfirmInterfaceName` 执行。
- session summary 目前依赖子 checker 输出；独立 session checker 可作为后续任务再补。

## 实现目标
- `scripts/native-live-evidence-session.ps1`：新增 no-live session wrapper。
- `lockwire/README.mbt.md`：增加 session 命令和 evidence boundary。
- `TASKS.md`：归档 D48N，并保持 `D1V` blocked。

## 来源
- `scripts/native-live-evidence-bundle.ps1`，访问日期 2026-07-02：bundle 生成入口。
- `scripts/check-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：bundle checker 策略。
- `scripts/run-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：guarded dry-run 入口。
- `scripts/check-native-live-evidence-guarded-run.ps1`，访问日期 2026-07-02：guarded summary checker。
