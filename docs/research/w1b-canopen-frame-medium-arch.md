# W1B CANopen Frame/Medium 本地架构研究

## 范围
- 任务：`W1B-CANOPEN-FRAME-MEDIUM-ARCH`。
- 运行阶段：dev-loop / research / implementation。
- 证据类别：本地源码、本地架构文档、本地已归档任务；不使用 live CAN、SocketCAN/vcan 或外部 oracle 作为本轮证据。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| W1A CANopen binding | `fieldbus_core/canopen/canopen.mbt` | 已有 NMT/SDO/PDO 默认 COB-ID、CiA 402 object bindings、trace fixture 和 ObserverBackend report。 | 采纳 | W1B 不重复对象契约，只补 CAN frame envelope、SDO/PDO frame fixture 和 medium 级模拟证据。 |
| W1A 测试 | `fieldbus_core/canopen/canopen_test.mbt` | ObjectMonitor/ProtocolMonitor 在含 NMT/Heartbeat 的 trace 上仍只检查 8 个 CiA 402 profile event。 | 采纳 | W1B 可在同一 trace 中追加 frame/arbitration/error-state 事件，只要不伪装成 profile object event 或 terminal fault。 |
| K1/W2B 本地 medium 经验 | `lockwire/sim/fabric.mbt`、`fieldbus_core/modbus/framing.mbt` | Fabric/Modbus 使用 deterministic trace fixture、Replay exhaustion 和 digest 作为非实机证据，并把扰动事件表达为 Probe/Meta。 | 采纳 | CAN arbitration/error-state 也先做 Probe/Meta skeleton，不声称真实总线行为。 |
| locked CAN validation | `TASKS.md` `W1V-CANOPEN-ORACLE-VCAN-LOCKED` | SocketCAN/vcan、CANopenNode/python-canopen oracle 和真实 CAN trace 均被锁定。 | 拒绝作为本轮证据 | W1B 只完成纯 MoonBit 架构切片，真实 oracle/diff 不进入 Done 条件。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| CAN frame envelope | `CanopenFrameEnvelope`、`CanopenFrame`、`CanopenFrameKind` | `fieldbus_core/canopen` | 使用标准 11-bit COB-ID、DLC 和 payload digest 表达 frame 形状，避免引入 SocketCAN 类型。 |
| expedited SDO | `CanopenSdoExpeditedFrame` | `fieldbus_core/canopen` | 只覆盖 W1A 使用的 index/subindex/value digest，不实现 segmented/block SDO 状态机。 |
| PDO fixture | `CanopenPdoFrame` | `fieldbus_core/canopen` | RPDO1/TPDO1 对应 W1A 的 controlword/target_position/statusword/actual_position。 |
| 仲裁与错误状态 | `CanopenArbitrationSample`、`CanopenErrorCounters`、`CanopenErrorStateSample` | `fieldbus_core/canopen` | 用 lower COB-ID wins 和 error counter threshold 表达架构能力，但不模拟真实位级 arbitration 或 error frame。 |
| trace/report | `canopen_frame_medium_trace_fixture`、`CanopenFrameMediumReport` | tests / `TASKS.md` evidence | 组合 W1A profile trace 与 frame/medium Probe event，证明 replay/digest 与 monitor 共存。 |

## 风险与开放问题
- 本轮没有实现 bit-level CAN arbitration、ACK/error frame、bus-off recovery、SocketCAN/vcan 或 CANopenNode oracle。
- SDO 仅覆盖 expedited fixture，segmented/block transfer 和 abort code 留给后续协议栈或 locked validation。
- Error-state skeleton 只按 error counter threshold 分类，不声称真实控制器状态机或物理层诊断。

## 实现目标
- `fieldbus_core/canopen/frame.mbt`：新增 frame envelope、SDO/PDO fixture、arbitration/error-state skeleton、trace fixture 和 report。
- `fieldbus_core/canopen/canopen_frame_test.mbt`：覆盖 frame validity、COB-ID priority、SDO/PDO fixture、Replay/digest、ObserverBackend 共存。
- `fieldbus_core/FieldbusCore.mbt`、`.mbti`：re-export W1B public API 并审计接口变化。
- `TASKS.md`：完成后归档 `W1B-CANOPEN-FRAME-MEDIUM-ARCH`，保留 `W1V` locked validation。

## 来源
- `TASKS.md`，访问日期 2026-06-30：W1B 验收与 W1V locked validation 边界。
- `docs/research/w1a-canopen-cia402-local.md`，访问日期 2026-06-30：CANopenNode 默认 COB-ID、NMT/SDO/PDO 参考行为与 W1A 非目标。
- `fieldbus_core/canopen/canopen.mbt`、`fieldbus_core/canopen/canopen_test.mbt`，访问日期 2026-06-30：W1A binding、trace 和 monitor 共存行为。
- `lockwire/trace/trace.mbt`，访问日期 2026-06-30：Replay、portable digest 与 TraceDirection 能力。
