# E4 Commissioning Report Skeleton 研究

## 范围
- 任务：建立工程 commissioning/report 骨架，把 E3 run/test plan 转为 scan/import/check/plan/run/record/replay/report 的 evidence slot。
- 运行阶段：headless/offline report generation；不执行真实 I/O、不打开 NIC、不运行 TShark、不运行浏览器。
- 证据类别：本地 E1/E2/E3 工程模型、本地 Lockwire trace/report 先例、本地 Locked Validation Backlog。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E1 工程模型 | `isoproject/IsoProject.mbt` | `IsoProject::lint()` 能静态检查 device/application/task/library/runtime profile 绑定，并统计 live profile。 | 采纳 | E4 的 check slot 只记录工程静态验收边界，不做 live commissioning。 |
| E3 run/test plan | `isoproject/plan/plan.mbt` | `RunTestPlan` 已记录 profile plan、digest、trace/observer/report route、provider slot、wasm timeline event stream/viewer artifact 和 `may_execute_live_io=false`。 | 采纳 | E4 应消费 plan artifact，而不是重新解释 runtime profile。 |
| Lockwire trace/report 先例 | `lockwire/trace/trace.mbt` | report 类型使用 status/count/text 口径，`Missing` 明确表示未测量或无证据。 | 采纳 | E4 evidence slot 需要区分 `present`、`missing`、`blocked`，避免把计划描述伪装成实机证据。 |
| Locked Validation Backlog | `TASKS.md` | `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 保存真实 NIC/raw socket/zero-copy/设备互操作缺口，`W5V-PROFINET-LIVE-ART-NETLOAD-LOCKED` 保存 pcap/tshark、ART/netload、认证缺口。 | 采纳 | E4 report 必须能链接 blocker id，而不是用 replay/mock 替代 live evidence。 |
| 工程设计研究 | `docs/research/e1-engineering-framework-design.md` | 明确 E4 只做离线 commissioning report/evidence slot，workbench/live UI 后置。 | 采纳 | wasm timeline viewer 是 report artifact slot，不是本轮浏览器 UI。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| evidence slot | `CommissioningEvidenceSlot` | `mokomoking2501/isoproject/commissioning` | 用统一 schema 表达 scan/import/check/plan/run/record/replay/report、observer verdict、timeline 与 live blocker。 |
| slot 状态 | `CommissioningEvidenceStatus` | report/tests | `present` 表示离线可证明的 artifact/slot 已生成，`missing` 表示尚无 verdict/file，`blocked` 表示依赖 Locked Validation Backlog。 |
| report 根对象 | `CommissioningReport` | `iso_project_commissioning_report(plan)` | 汇总 plan digest、trace、observer verdict、timeline artifact、blocked live evidence 与 no-live flags。 |
| wasm timeline | `WasmTimelineArtifact` slot | `sim-wasm` profile | 承接 E3 `WasmTimelineEventStream` / `WasmTimelineViewer` 描述，但不实现浏览器渲染。 |
| live blocker | `blocker_id` 字段 | report text / tests | 把 live NIC、pcap/tshark、认证、真实设备互操作显式链接到 `D1V` / `W5V`，保持诚实边界。 |

## 风险与开放问题
- E4 report 不是 commissioning runner；`present` 只代表离线 plan/report slot 已形成，不代表真实设备运行。
- `ObserverVerdict` 当前应保持 `missing`，因为没有运行 observer backend，也没有 pcap/trace verdict artifact。
- `WasmTimelineViewer` 只是 artifact slot；浏览器 UI 与在线 workbench 继续由 E5 或后续任务裁决。
- live NIC、pcap/tshark、认证、真实设备互操作必须保持 `blocked`，并链接 `TASKS.md` blocker id。

## 实现目标
- `isoproject/commissioning/moon.pkg`：新增子包依赖 `mokomoking2501/isoproject` 与 `mokomoking2501/isoproject/plan`。
- `isoproject/commissioning/commissioning.mbt`：实现 evidence slot、report、fixture、stable text。
- `isoproject/commissioning/commissioning_test.mbt`：覆盖离线 fixture report、observer verdict missing、timeline slot、live blocker、deterministic text。
- `isoproject/README.mbt.md`：补充 commissioning 子包边界。
- `TASKS.md`：归档 E4，保留 live/workbench 后续边界。

## 来源
- `TASKS.md`，访问日期 2026-07-03：E4 验收项与 `D1V` / `W5V` blocker。
- `isoproject/IsoProject.mbt`，访问日期 2026-07-03：工程 lint/report 输入边界。
- `isoproject/plan/plan.mbt`，访问日期 2026-07-03：E3 plan artifact、digest、trace/observer/report route、wasm timeline slot。
- `lockwire/trace/trace.mbt`，访问日期 2026-07-03：report status 与 missing evidence 表达先例。
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-03：E4 离线 report 与 workbench/live UI 分界。
