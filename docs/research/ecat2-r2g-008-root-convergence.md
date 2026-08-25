# ECAT2-R2G：008 Root Convergence

## 范围

- 输入：MoonECAT nested commit `c8a5294`，完成
  `ECAT-P2-008-MULTISLAVE-RECOVERY`。
- root只同步deterministic implementation evidence、Class B matrix、architecture/status/migration和
  task dependency；不在root解析ESI/ENI/PDO/WKC/AL/DC/CopyInfo，也不新增第二个recovery owner。
- 本任务不改变root MoonBit、public `.mbti`、operation/result schema、manifest/composition digest、
  HTTP/Workbench route或artifact schema；不打开NIC/capture、不连接设备。

## Nested Contract Delta

| Surface | 007 `af9051f` | 008 `c8a5294` |
| --- | --- | --- |
| `EtherCatNetworkPlan` | schema v4 | 不变 |
| `moonecat.run-cyclic` | revision 4 | 不变 |
| provider/core result | v4 / v3 | 不变 |
| final executor | ESM/PDO/Base CoE/DC | 同一MainDevice增加A/B/A deterministic recovery regression，不增加facade |
| fixture API | exact-order nominal/few flags | bounded typed faults、defensive observed topology、outstanding metric |
| live/evidence flags | false | 仍为false |

因此root现有SafeOp asset/manifest/composition digest与历史r2 evidence graph均不重签；full-run r4
project/manifest/runnable/provider selection仍由`ECAT2-R2`完成。

## Deterministic Closure

008使用两个不同ESI model组成A/B/A，覆盖full/degraded immutable plan运行前选择、
simulation/replay/fault同core、multi-datagram/per-datagram WKC、mixed feature 103/104、
topology/identity/SII/mapping、mailbox fairness/cancel、AL/device/link/driver/cleanup failure、DC drift、
CopyInfo two-cycle和fresh session/context/authority。SO部分成功时按逐设备AL state执行
device-scoped reverse；global reverse InitCmd不广播到mixed state。active `<HotConnect>`继续拒绝。

这些只证明deterministic implementation。`FailNextSubmit("injected capture-backpressure")`是fixture
中的下层driver failure，不证明真实capture backpressure、pcap完整性或lossless trace；真实两profile
链、cable/device reset、output effect和release soak仍由`ECAT2-V3`保持`Blocked`。

## Current Entry Recheck

P2-008没有恢复旧runtime或CLI。current tracked production path仍是IsoProject/composition拥有的
running Lockwire `LinkSession` → MoonECAT `LockwireEtherCatLinkAdapter` → final `main_device`。
tracked MoonECAT没有`runtime/`、`protocol/`、`hal/`或`cmd/main/` production package；
`cmd/eni_json`只做offline conversion。root `workbench_server/cmd/main`是application host，不是
MoonECAT provider CLI。nested untracked `cmd/main/`不属于本任务或current tracked entry。

## Audit

fresh-eyes review确认root没有需要消费的新operation/result revision或digest，因此只做docs/task
convergence。审查修复了architecture/status/migration中“008仍待完成”、E08/Class B仍只有计划证据、
R2/R4/P2-009依赖未推进三类stale state；没有把deterministic matrix升级为live、Hot Connect、
Class B/conformance或hardware recovery claim。最终`PASS`，Critical/High/Medium/Low未解决项均0。

## Validation

- nested commit：`c8a5294`；nested `TASKS.md` P2-008为Done，P2-009只等待root R2。
- nested实现验证：`moon check --target all` 67 warnings/0 errors；workspace四目标
  1587/1587、1587/1587、1588/1588、1622/1622；standalone provider consumer
  1033/1033、1033/1033、1033/1033、1055/1055；package boundary 92 packages/222 sources/
  0 violation。完整命令和targeted计数见nested research note。
- root changed Markdown exact `moon fmt --check`、relative-link/decision/task/stale-entry/claim scans和
  `git diff --check` PASS；docs-only，不运行新的root MoonBit/API/Hurl/lifecycle/bundle测试。
- root两处既有code drift、untracked nested repositories、nested `.github/skills`和untracked
  `cmd/main/`均未纳入。
