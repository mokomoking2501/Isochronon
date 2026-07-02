# L5A 仲裁总线介质研究

## 范围
- 任务：`L5A-ARBITRATED-BUS-MEDIUM`
- 运行阶段：Lockwire 离线 simulation/trace/replay 层
- 证据类别：本地

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `L5A-ARBITRATED-BUS-MEDIUM` | 要求协议无关 `ArbitratedBusMedium` 骨架：仲裁、frame slot、error-state/fault 词汇和 trace/replay；CANopen 只作为上层使用者，不把 CANopen 语义塞进 Lockwire。 | 采纳 | 这是当前 dev-loop 的直接验收口径。 |
| `docs/lockwire-plan.md` | §5.2、§9.1、§10.4、§15 L5 | Medium 家族包括 `ArbitratedBusMedium`；语义为非抢占优先级仲裁、帧级时长估计、错误帧、自动重传、TEC/REC、bus-off/recovery；fault 语义由 Medium 解释。 | 采纳 | L5A 先实现离线 skeleton，不接 SocketCAN/vcan。 |
| `docs/Isochronon-architecture.md` | §2.1、§2.2、§3.1 | `ArbitratedBusMedium` 对应 CAN/CANopen，MAC 语义是逐位优先级仲裁、位填充、错误帧、自动重传、错误禁闭状态机；CAN 上 `reorder` 非法，应拒绝。 | 采纳 | 用 generic arbitration id / slot / error counter 表达 MAC 行为，拒绝 reorder fault。 |
| `lockwire/sim/switched_fabric.mbt` | L3F/L3G | 已有离线 `run_*`、`Report::passes()`、trace digest、replay count、no-live flags 模式。 | 采纳 | L5A 沿用 report + deterministic digest 结构。 |
| `fieldbus_core/canopen/canopen.mbt` | CANopen profile skeleton | CANopen 已有 COB-ID、NMT、SDO/PDO、CiA 402 binding 和 observer fixture。 | 拒绝进入 Lockwire | 这些是协议/对象语义，必须留在 `fieldbus_core/canopen`。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 介质本体 | `ArbitratedBusMedium` | `arbitrate()`、`frame_duration()` | 只表达总线 MAC 规则，不表达 CANopen 对象或服务。 |
| 帧与槽 | `ArbitratedBusFrame` / `ArbitratedBusFrameSlot` | 同时提交的候选帧、winner、loser、开始/结束时间、fault label | 明确 frame slot 与非抢占仲裁结果，便于 trace/replay。 |
| 错误状态 | `ArbitratedBusErrorState` | `ErrorActive`、`ErrorPassive`、`BusOff`、`Recovering` | 后续 CAN/CAN-FD 可以复用 TEC/REC 语义。 |
| 事件词汇 | `ArbitratedBusEventKind` | arbitration win/lost、rx、error frame、retransmit、bus-off、recovery、reorder rejected | 把 fault 解释为介质事件，而不是静默 drop。 |
| 报告 | `ArbitratedBusOfflineReport` | `passes()`、trace digest、same seed、no-live flags | 与 L3F/L3G/L4B 的本地证据闭环一致。 |

## 风险与开放问题
- 本轮只做帧级时长估计和保守 bit stuffing，不做逐位仿真。
- 本轮不接 SocketCAN/vcan、candump、Wireshark 或 CiA conformance。
- 本轮不实现 CANopen SDO/PDO/NMT/OD 语义；这些继续由 `fieldbus_core/canopen` 维护。
- 本轮 fault 只覆盖 corrupt/error-frame/retransmit、bus-off/recovery 与 reorder-rejected 词汇；更完整的 error passive、ACK error、sample point 抖动可后续拆任务。

## 实现目标
- `lockwire/sim/arbitrated_bus.mbt`：新增协议无关仲裁总线离线模型、trace/report fixture。
- `lockwire/sim/arbitrated_bus_test.mbt`：覆盖 arbitration、slot、error/retransmit、bus-off/recovery、reorder rejected、same seed 和无 CANopen 语义泄漏。
- `lockwire/Lockwire.mbt`：导出新增 public API。
- `lockwire/README.mbt.md`：更新 sim 包角色说明。

## 来源
- `TASKS.md`，访问日期 2026-07-03：当前 Open 任务 `L5A-ARBITRATED-BUS-MEDIUM`。
- `docs/lockwire-plan.md`，访问日期 2026-07-03：Medium family、fault interpretation、ArbitratedBus 长线目标。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-03：介质家族、CAN fault 语义、CANopen 包络边界。
- `lockwire/sim/switched_fabric.mbt`，访问日期 2026-07-03：离线 report/trace/digest 模式。
- `fieldbus_core/canopen/canopen.mbt`，访问日期 2026-07-03：CANopen 协议侧对象/服务语义，用作拒绝下沉到 Lockwire 的边界证据。
