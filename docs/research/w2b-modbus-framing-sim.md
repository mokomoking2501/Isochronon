# W2B Modbus Framing 本地模拟研究

## 范围
- 任务：Modbus TCP/RTU framing simulation：MBAP envelope、RTU t3.5 静默定界模型、P2P/Fabric trace fixture 与 replay/digest。
- 运行阶段：dev-loop / research / implementation。
- 证据类别：本地源码、本地架构文档、本地已归档任务。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| W2A register profile | `fieldbus_core/modbus/modbus.mbt` | 已有 register-backed Command/Signal/Query/Lifecycle contract 和 trace fixture。 | 采纳 | W2B 不再重复对象语义，只补 TCP/RTU framing envelope。 |
| P2P medium | `lockwire/sim/sim.mbt` | `P2pLink`、`run_p2p_demo` 提供点对点传输和 deterministic seed digest。 | 采纳 | RTU / 点对点 TCP 的 trace fixture 可用 P2P 语义口径。 |
| minimal Fabric | `lockwire/sim/fabric.mbt` | `run_fabric_partition_heal` 提供 partition/heal/drop/late/reorder trace vocabulary。 | 采纳 | Modbus TCP 的 Fabric fixture 复用 K1 minimal Fabric，不做完整 switched fabric。 |
| RTU t3.5 架构义务 | `docs/Isochronon-architecture.md` §2.3、`docs/lockwire-plan.md` §10.1 | RTU 的 t3.5 静默定界是“时间即帧界”。 | 采纳 | 本轮用 `ModbusRtuFrameBoundary` 明确 t3.5 前后静默窗口。 |
| live Modbus / libmodbus | `TASKS.md` `W2V-MODBUS-LIVE-DEVICE-LOCKED` | 真实设备、串口/TCP、外部 oracle 和 long-run soak locked。 | 拒绝作为本轮证据 | W2B 只做 deterministic local fixture，不接 I/O。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| TCP envelope | `ModbusMbapEnvelope`、`ModbusTcpFrame` | `fieldbus_core/modbus` | MBAP `protocol_id=0`、`length=unit_id+pdu` 可本地检查。 |
| RTU 定界 | `ModbusRtuTiming`、`ModbusRtuFrameBoundary` | `fieldbus_core/modbus` | t3.5 由 baud 推导，前后 silence 是否足够可被测试。 |
| trace fixture | `modbus_p2p_framing_trace`、`modbus_fabric_framing_trace` | `lockwire/trace` | 生成可 replay/digest 的本地 trace，Fabric disturbance 作为 envelope metadata/probe。 |
| report | `ModbusFramingSimulationReport` | tests / TASKS evidence | 汇总 MBAP/RTU/P2P/Fabric/replay/digest 证据并声明 `live_device_evidence=false`。 |

## 风险与开放问题
- CRC 只保留 deterministic placeholder，不是 Modbus RTU 标准 CRC16 实现；外部 oracle 留给 locked validation。
- Fabric fixture 使用 minimal Fabric，不包含背景流量、netload 或完整 TCP 行为。
- t3.5 定界模型只验证静默窗口边界，不声称真实 UART 时钟误差、驱动延迟或串口适配器行为。

## 实现目标
- `fieldbus_core/modbus/framing.mbt`：新增 MBAP、RTU timing/boundary、P2P/Fabric trace fixture 和 simulation report。
- `fieldbus_core/modbus/modbus_framing_test.mbt`：覆盖 MBAP length、RTU t3.5 pass/fail、trace labels、Replay exhaustion 和 digest 稳定。
- `fieldbus_core/modbus/moon.pkg`、`fieldbus_core/FieldbusCore.mbt`：引入 `lockwire/sim` 并 re-export W2B API。
- `TASKS.md`：完成后归档 `W2B-MODBUS-FRAMING-SIM`，保留 W1B 为下一项。

## 来源
- `TASKS.md`，访问日期 2026-06-30：W2B 验收和 `W2V` locked validation 边界。
- `docs/Isochronon-architecture.md` §2.3、§7，访问日期 2026-06-30：PointToPoint / Fabric 与 W2 路线。
- `docs/lockwire-plan.md` §10.1、§10.3，访问日期 2026-06-30：RTU t3.5 和 minimal Fabric。
- `fieldbus_core/modbus/modbus.mbt`，访问日期 2026-06-30：W2A register profile。
- `lockwire/sim/sim.mbt`、`lockwire/sim/fabric.mbt`、`lockwire/trace/trace.mbt`，访问日期 2026-06-30：P2P/Fabric trace/replay/digest 能力。
