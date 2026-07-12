# E3 Run Profile Plan Artifact 研究

## 范围
- 任务：把 `IsoProject` 工程模型转换为 deterministic run/test plan artifact。
- 运行阶段：headless/offline plan generation；不执行真实 I/O、不打开 NIC、不运行浏览器 UI。
- 证据类别：本地 E1/E2 工程模型、本地 Lockwire trace/wasm/digest 先例、本地 MoonBit 测试。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E1 工程模型 | `isoproject/IsoProject.mbt` | `RuntimeProfile` 已保存 kind、`lockwire_backend`、`trace_route`、`evidence_policy` 与 live 标记；task/application/device/provider 关系可静态遍历。 | 采纳 | E3 不新增工程语义，只从 E1 模型派生 plan。 |
| E2 文本摄取 | `isoproject/ingest/` | JSON/YAML-like fixture 可生成同一 typed `IsoProject`。 | 采纳 | E3 可以直接消费 typed model；文本格式不是本轮重点。 |
| Lockwire core digest | `lockwire/core/core.mbt` | `SimDigest` 提供稳定 seed/mix/event_count 口径。 | 采纳 | E3 plan report 需要可比较 digest，但不需要执行 Lockwire runner。 |
| Lockwire wasm helpers | `lockwire/wasm/wasm.mbt` | 已有 native/wasm digest 一致性、benchmark text 和 wasm-facing package identity。 | 采纳为 artifact 引用 | E3 只登记 `sim-wasm` timeline event stream/viewer artifact，不实现浏览器 UI。 |
| 工程设计研究 | `docs/research/e1-engineering-framework-design.md` | 明确 wasm timeline viewer 并入 E3/E4 离线 artifact，不作为单独 UI 任务。 | 采纳 | E3 输出 artifact 描述，E4 再进入 commissioning report evidence slot。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| plan 根对象 | `RunTestPlan` | `mokomoking2501/isoproject/plan` | 把同一工程的多个 runtime profile 收敛为一个可比较 artifact。 |
| profile plan | `RunProfilePlan` | plan builder / tests | 保存 Lockwire backend、trace/observer/report route、provider slot、task/app 绑定和 no-live flags。 |
| artifact 描述 | `RunPlanArtifact` / `RunPlanArtifactKind` | profile plan | trace digest、observer report、run report、wasm timeline event stream/viewer 都用同一引用形状表达。 |
| wasm timeline | `WasmTimelineEventStream` + `WasmTimelineViewer` artifact | `sim-wasm` profile | 满足浏览器可消费 artifact 描述，但不实现在线 workbench。 |
| digest/report | `RunTestPlan::to_text()` + `@core.SimDigest` | CI / 后续 E4 | 同 seed 同工程稳定，字段可比较，且不声称 live execution。 |

## 风险与开放问题
- E3 plan 是静态 artifact，不证明 Lockwire runner、真实 OS adapter、浏览器渲染或 commissioning evidence。
- `real-linux` / `real-embedded` profile 可以被计划化，但默认 `may_execute_live_io=false`；真实运行仍由 Locked Validation Backlog 和 E4 evidence slot 承接。
- 当前不做文件 I/O、CLI 命令、浏览器 timeline viewer 实现或 hash 加密承诺；digest 是本地稳定比较口径。

## 实现目标
- `isoproject/plan/moon.pkg`：新增子包依赖 `mokomoking2501/isoproject`、`mokomoking2501/lockwire/core`、`mokomoking2501/lockwire/wasm`。
- `isoproject/plan/plan.mbt`：实现 run/test plan 类型、builder、stable text report 与 digest。
- `isoproject/plan/plan_test.mbt`：覆盖 `sim-native`、`sim-wasm`、`replay`、`fault-campaign` 同工程 plan、wasm timeline artifact、digest 稳定和 no-live 边界。
- `isoproject/README.mbt.md`：补充 plan 子包边界。
- `TASKS.md`：归档 E3，保留 E4 commissioning report 后续任务。

## 来源
- `TASKS.md`，访问日期 2026-07-02：E3 验收项。
- `isoproject/IsoProject.mbt`，访问日期 2026-07-02：runtime/task/application/provider model。
- `isoproject/ingest/ingest.mbt`，访问日期 2026-07-02：E2 typed model 输入边界。
- `lockwire/core/core.mbt`，访问日期 2026-07-02：`SimDigest` 稳定混合口径。
- `lockwire/wasm/wasm.mbt`，访问日期 2026-07-02：wasm-facing helper 与 package identity。
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-02：E3/E4 wasm timeline artifact 裁决。
