# CL5 CiA 402 Scenario Loop 研究

## 范围
- 任务：用 Lockwire scenario/replay/fault 跑一条 CiA 402 controller-gateway-drive 闭环：enable -> set target -> actual feedback -> fault -> reset。
- 运行阶段：offline/synthetic scenario + trace conformance；不进入真实 EtherCAT/CANopen I/O、外部 oracle、pcapng artifact 或发布阶段。
- 证据类别：本地 `lockwire/scenario`、`lockwire/trace`、`lockwire/fault`、CL4 adapter、W0 profile、CL3 ObserverBackend。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| CL5 backlog | `TASKS.md` `CL5-CIA402-SCENARIO-LOOP` | 要求同 seed native/wasm-gc digest 一致，Recording -> Replay digest 一致，正常路径和 stale command / out-of-order status / injected fault 负例可复现，并归档 combined conformance report；不得声明真实设备行为。 | 采纳 | 直接定义验收边界。 |
| Lockwire scenario | `lockwire/scenario/scenario.mbt` | `SimEnv` 提供 seed、virtual time、`timeout`、`run_until_event`、`step/peek/checkpoint`；本包协议无关。 | 采纳但不修改 | CL5 应在 profile/adapter 侧消费 scenario API，不能让 `lockwire/scenario` import CiA 402。 |
| Lockwire trace/replay | `lockwire/trace/trace.mbt` | `Recording` 记录 `TraceEvent`，`Replay::from_log` 回放同一 `TraceLog`，`digest` 包含 backend，`portable_digest` 忽略 backend label。 | 采纳 | native/wasm-gc 一致性应使用 portable digest；同一 log 的 Recording -> Replay digest 必须逐项一致。 |
| Lockwire fault | `lockwire/fault/fault.mbt` | `FaultPlan` 可用 seed 与 schedule 产生 `FaultHit`，`FaultHit::to_trace_event` 写入 `@trace.Fault` 事件。 | 采纳 | injected fault 负例使用终端 fault 事件，使后续 reset command 被 ObjectMonitor 拒绝。 |
| CL4 adapter | `fieldbus_core/moonecat_cia402_adapter/adapter.mbt` | 已提供 MoonECAT DS402 asset table、canonical binding/contract/protocol、8 步 trace fixture 与 ObserverBackend facade。 | 采纳 | CL5 不复制 contract/protocol，只把 CL4 fixture 升级为 scenario-driven Recording/Replay loop。 |
| ObjectMonitor | `isocontract/contract.mbt` `ObjectMonitor::check_trace` | `@trace.Fault` 会设置 terminal fault，之后出现 command object 则报 `command observed after terminal fault`；profile-level `cia402.fault.detected` 是 Rx event，不触发 terminal fault。 | 采纳 | 正常 fault -> reset 路径仍允许 profile-level fault event；injected fault 用终端 fault 负例。 |
| ProtocolMonitor | `concord/protocol_ast/protocol_ast.mbt` `ProtocolMonitor::check_trace` | monitor 只消费已知 protocol label，检查 controller role 下 Tx/Rx 顺序；未知 fault/meta label 被忽略。 | 采纳 | out-of-order status 负例应触发 ProtocolContractFailure；injected fault 负例主要由 ObjectMonitor 捕获。 |
| 文档约束 | `docs/lockwire-plan.md` §13.2/§13.4/§13.6，`docs/Isochronon-architecture.md` §1.3/§4/§5.5 | 场景层是确定性仿真程序；trace 是运行产物；ObserverBackend 消费 trace 做 conformance；热路径与真实 I/O 不混入 offline fixture。 | 采纳 | CL5 只交付 synthetic scenario loop，不声明 E2-replay 或 real trace。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 包边界 | `mokomoking2501/fieldbus_core/cia402_scenario_loop` | `run_cia402_scenario`、root facade re-export | 协议语义属于 fieldbus/profile 层；Lockwire 保持协议无关。 |
| 场景变体 | `Cia402ScenarioVariant` | `Nominal`、`StaleCommand`、`OutOfOrderStatus`、`InjectedFault` | 一组 API 覆盖正例和三个负例，便于 CL6 artifact 继续复用。 |
| 场景报告 | `Cia402ScenarioReport` | 包含 seed/backend/variant、trace、scenario digest、recording digest、replay digest、portable digest、fault report、combined conformance | 把 Recording/Replay/Fault/Observer 的结果统一为可归档对象。 |
| controller-gateway-drive 表达 | trace 保持 controller local projection，报告与 research 记录 gateway loop 语义 | public trace label 仍匹配 `CiA402EnableFaultReset` | 当前 Protocol AST 只有 controller/drive 两个角色；gateway 在 CL5 是 offline loop mediator，不扩展 protocol role，避免与 CL3/W0 合约不一致。 |
| native/wasm-gc digest | 使用 `TraceLog::portable_digest` 比较 SimNative/SimWasm backend profile | 测试中同 seed 对比 | `TraceLog::digest` 有意包含 backend code，不能用它声明跨 backend 一致。 |
| injected fault | `FaultPlan` + `FaultHit::to_trace_event` | terminal `@trace.Fault` 插入 profile fault 后、reset 前 | 使 ObjectMonitor 捕获 fault 后继续 command；ProtocolMonitor 对未知 fault label 保持协议无关。 |

## 风险与开放问题
- 本轮不实现真实 gateway actor、BusBackend、moonchor backend 或 pcapng/sidecar；controller-gateway-drive 是 offline scenario loop 语义，不是网络拓扑证明。
- `TraceLog::digest` 包含 backend label，因此跨 backend 一致性必须报告 `portable_digest`，不能误写成普通 digest。
- `InjectedFault` 负例的 protocol monitor 可能仍通过，因为未知 terminal fault label 不属于 Protocol AST；combined report 应以 ObjectContractFailure 失败。
- full native `moon test` 在 Windows 普通 shell 可能需要 `vcvars64.bat`；本轮 native target 验证应沿用 W0 记录的 MSVC 环境加载方式。

## 实现目标
- `fieldbus_core/cia402_scenario_loop/moon.pkg`：新增 scenario loop 包依赖。
- `fieldbus_core/cia402_scenario_loop/scenario_loop.mbt`：实现 scenario-driven Recording/Replay/Fault/Observer report。
- `fieldbus_core/cia402_scenario_loop/cia402_scenario_loop_test.mbt`：覆盖 nominal、portable digest、replay digest、stale/out-of-order/injected fault 负例。
- `fieldbus_core/FieldbusCore.mbt`、`fieldbus_core/moon.pkg`：re-export CL5 常用 API。
- `TASKS.md`：通过 audit/validation 后归档 CL5，明确 offline 边界和下一项 CL6。

## 来源
- `TASKS.md`，访问日期 2026-06-28：CL5 验收与 offline 边界。
- `lockwire/scenario/scenario.mbt`，访问日期 2026-06-28：`SimEnv`、`timeout`、`run_until_event`、`checkpoint`。
- `lockwire/trace/trace.mbt`，访问日期 2026-06-28：`Recording`、`Replay`、`digest`、`portable_digest`。
- `lockwire/fault/fault.mbt`，访问日期 2026-06-28：`FaultPlan`、`FaultRule`、`FaultHit::to_trace_event`。
- `fieldbus_core/moonecat_cia402_adapter/adapter.mbt`，访问日期 2026-06-28：CL4 canonical binding、trace fixture、ObserverBackend facade。
- `isocontract/contract.mbt`，访问日期 2026-06-28：ObjectMonitor timing、terminal fault 与 command-after-fault 检查。
- `concord/protocol_ast/protocol_ast.mbt`，访问日期 2026-06-28：ProtocolMonitor label/order/direction 检查与 combined conformance report。
