# E14 协议运行时映射目录研究

> 2026-07-29 E17 命名回填：本文形成时的 `source_adapter_id` 已 breaking rename 为 `trace_source_id`；本文以下 “source adapter” 表述是 E14 历史语义，当前公开 schema/code 以 `trace_source_id` 为准。

## 范围
- 任务：把 E13 写死的单一 `cia402-deterministic-runner -> axis-control/cia402-enable-fault-reset` 规则提升为显式、可编译、revision-bound 的多 session runtime mapping catalog。
- 运行阶段：本地 deterministic simulation/replay；catalog 编译和 `ProtocolMonitor` 执行均不连接 provider、不打开 NIC、不认证 trace source。
- 证据类别：本地架构、本地 E11-E13 工件、本机 MoonBit 实现、localhost Hurl/lifecycle。
- 非目标：不修改 Protocol AST；不把 selector 写入 `IsoProject` 文档；不接真实 Lockwire/MoonECAT/PROFINET producer；不声明 pcap、timing 或 live evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon 架构 | `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.5 | Π 实现映射应是可 diff 的运行时数据表与通用解释器，Protocol AST 负责角色投影，Observer/monitor 负责执行迹。 | 采纳 | E14 应抽出数据目录和编译器，不能继续在 evaluator 内按 fixture 数量写条件。 |
| E11/E12 session 工件 | `isoproject/protocol_session_binding/assessment.mbt` | session、edge、role projection 已有 canonical application/asset/protocol/global index/label/object/from/to role/device identity，并固定 2:1 conservation。 | 作为编译 oracle | catalog 必须逐字段匹配这些工件，禁止从 profile、device family 或 label alone 推断。 |
| E13 runtime monitor | `isoproject/workbench_protocol_monitor/{monitor,types}.mbt` | 唯一 AxisAuthority session、9 条 exact selector、单 current epoch、真实 `ProtocolMonitor`、revision/session/runtime/monitor gate。 | 保留 evaluator，替换 plan owner | source classification、2:1 投影和 monitor 执行已正确；缺口是 catalog identity、多 session 独立状态和 fail-closed 编译。 |
| Workbench read model | `workbench_shared`、`workbench_response_boundary`、`workbench_backend`、frontend Protocols view | `/api/runtime/protocols` 已有 typed decode/no-live gate，并进入 runner/report/artifact。 | 原 endpoint 升级 | 不增加重复 route；资源应同时公开 catalog plan、all-session epoch 与 selected-session detail。 |
| 本机 PROFINET sibling | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a` | shared contract 与 Hurl 按 resource owner 扩展，backend 不复制 domain validation。 | 继续采纳分层 | catalog/compiler 留在 feature package，shared 只声明 schema/status，Hurl 验证 wire shape。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| catalog declaration | `WorkbenchProtocolMappingCatalog` + `WorkbenchProtocolMappingDefinition` | explicit mapping id/application/asset/protocol/source adapter/session namespace/rules | identity 全显式；catalog 可由测试、后续 provider adapter 或 composition root 注入。 |
| rule declaration | 扩展 mapping rule 为 selector + global edge + sender/receiver role/device 或 terminal/ignored class | compiler 与 runtime classifier 共用同一 defensive value | 编译时证明规则指向正确 session endpoint，运行时只解释已通过的 plan。 |
| catalog compiler | `compile_workbench_protocol_mapping_catalog(project, revision, catalog)` | E12 assessment → plans/issues/counts | 拒绝 duplicate id/target/source adapter/selector、missing/duplicate edge、unknown session/protocol/role/device、terminal policy 缺失和 unmapped project session。 |
| per-session epoch | store 内每个 compiled plan 独立 current resource，`resource_for_mapping`/`reset_mapping` | source adapter 选择唯一 plan；runtime/monitor sequence 在 plan 内单调 | 同 revision 两个 session 可 sequence=1 独立执行，重置一个不会清除另一个。 |
| typed read model | selected-session detail + `mapping_plans` + `session_epochs` | `/api/runtime/protocols`、Protocols UI、runner/report | 单 session E13 字段不漂移，多 session 又能检查完整 catalog 和 epoch 状态。 |
| report provenance | protocol mapping/application/asset/source adapter identity | runner event/resource、commissioning report、artifact | 防止只有 sequence/status 而无法确认 verdict 属于哪个 session mapping。 |

## 风险与开放问题
- 同一个 source adapter 对应多个 project session 时，现有 runtime snapshot 缺少独立 stream key；E14 选择 fail closed，要求每个 mapping 的 `source_adapter_id` 唯一。后续真实 provider 若能提供 AR/session/endpoint key，应扩展 source identity，而不是放宽为 label guessing。
- catalog 只属于 composition/runtime adapter 层，不进入 `IsoProject` canonical document；否则工程声明会耦合某个 runner trace label/payload 细节。后续若需要用户配置，应单独设计 provider-owned adapter manifest 和签名/版本策略。
- `/api/runtime/protocols` schema 需要从 v1 升为 v2，因为 owner predicate 和 provenance 语义改变；endpoint 数仍为 40，typed state 数仍为 20。
- 生产 deterministic runner 本轮仍只执行默认 mapping；双 session 通过 package-level工程 fixture 验证 catalog/compiler/epoch，不伪称已有多 provider 并发 runner。
- Browser Plugin 不可用时只报告 DOM token、bundle、Node、Hurl 和 lifecycle，不声称视觉/交互 PASS。

## 实现目标
- `isoproject/workbench_protocol_monitor/catalog*.mbt`：declarative catalog、compiler、typed plans/issues 与双 session/负例测试。
- `isoproject/workbench_protocol_monitor/{monitor,types}.mbt`：compiled-plan evaluator、per-session epoch、selected detail 与 aggregate read model。
- `isoproject/workbench_runner/`、`isoproject/workbench_report/`：mapping identity provenance。
- `isoproject_workbench_frontend/app/ui.mbt`：catalog plan 与 session epoch inspection。
- `isoproject/workbench_backend/api.hurl`、lifecycle/bundle/README/TASKS：schema v2、单 session兼容、reset/no-live 与提交证据。

## 来源
- `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.5，访问日期 2026-07-12：Π 数据表、通用解释器、local projection/monitor 分工。
- `docs/research/e13-project-protocol-runtime-monitor.md`，访问日期 2026-07-12：exact selector、terminal epoch、单 session 边界和开放问题。
- `isoproject/protocol_session_binding/assessment.mbt`，访问日期 2026-07-12：canonical session/edge/role/device/local projection 工件与静态 predicate。
- `isoproject/workbench_protocol_monitor/{monitor,types,monitor_wbtest}.mbt`，访问日期 2026-07-12：E13 evaluator、provenance gate、typed resource 与负例。
- `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，访问日期 2026-07-12：shared/backend/frontend/Hurl owner 分层；本轮未新增外部 clone。
