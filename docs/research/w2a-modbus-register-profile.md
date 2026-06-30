# W2A Modbus Register Profile 本地架构研究

## 范围
- 任务：增加 Modbus register-backed Query/Command 与 event-less lifecycle 退化模型，先做本地 binding/contract/trace fixture。
- 运行阶段：dev-loop / research / implementation。
- 证据类别：本地源码、本地架构文档、本地已归档任务。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 架构路线 | `docs/Isochronon-architecture.md` §1.2、§7 | W2 要补 register-backed Query/Command 与 event-less lifecycle 退化模型；Modbus 位于 W4 后、W5 前。 | 采纳 | 本轮只做对象契约和本地 trace，不做 TCP/RTU framing。 |
| Binding primitives | `isocontract/contract.mbt` | 已有 CoE/CANopen/Zenoh binding kind 和 lint，但没有 Modbus register kind。 | 扩展 | 需要 `ModbusRegister` 才能审计 holding/input register binding，不应退化为泛化 `TraceLabel`。 |
| Object/Protocol monitor | `isocontract`、`concord/protocol_ast` | Query/Lifecycle 不强制方向；Command/Signal/Event 有方向、freshness、authority lint。 | 采纳 | Modbus 的 lifecycle 退化可以表达为 holding register write + input status read，不需要事件对象。 |
| W4A/CANopen 包模式 | `fieldbus_core/zenoh_mirror`、`fieldbus_core/canopen` | medium-local asset、binding、contract、protocol、trace fixture、ObserverBackend report 已有惯例。 | 采纳 | W2A 应沿用同样 package shape。 |
| live Modbus 设备 / libmodbus | `TASKS.md` `W2V-MODBUS-LIVE-DEVICE-LOCKED` | 真实 TCP/RTU 设备、串口/网口、libmodbus oracle、soak 均 locked。 | 拒绝作为本轮证据 | 用户要求真实验证先锁定；W2A 只做 local architecture。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| binding kind | `BindingKind::ModbusRegister` | `isocontract`、`fieldbus_core/modbus` | `index` 表示 register address，`channel` 表示 `holding_register` / `input_register`。 |
| register asset | `ModbusRegisterProfile` | `fieldbus_core/modbus` | 记录 object id、label、register area、address、word count、方向和行为。 |
| event-less lifecycle | `modbus.lifecycle` Lifecycle object | contract/protocol/trace | 用 holding register write + input status read 表达 lifecycle，不制造不存在的 event channel。 |
| monitor report | `ModbusRegisterProfileReport` | tests / TASKS evidence | 汇总 object count、checked/matched steps、`eventless_lifecycle=true`、`live_device_evidence=false`。 |

## 风险与开放问题
- W2A 不实现 MBAP、RTU CRC、t3.5 静默定界；这些属于 W2B。
- `ModbusRegister` lint 只校验 register index 与 channel，不校验 function code、word count 或设备地址范围；后续 framing/device profile 可继续细化。
- Lifecycle 退化为 register state，不代表真实设备状态机或外部 oracle。

## 实现目标
- `isocontract/contract.mbt`、`isocontract/ingest.mbt`：新增 `ModbusRegister` binding kind 和 lint/ingest 支持。
- `fieldbus_core/modbus/modbus.mbt`：新增 Modbus register profile、contracts、protocol、trace fixture、observer report 和 profile report。
- `fieldbus_core/modbus/modbus_test.mbt`、`isocontract/contract_test.mbt`：覆盖 register lint、holding/input register binding、Query/Command/lifecycle monitor。
- `fieldbus_core/FieldbusCore.mbt`、`fieldbus_core/moon.pkg`：root facade re-export W2A API。
- `TASKS.md`：完成后归档 `W2A-MODBUS-REGISTER-PROFILE`，保留 W2B 为下一项。

## 来源
- `TASKS.md`，访问日期 2026-06-30：W2A 验收和 `W2V` locked validation 边界。
- `docs/research/non-live-protocol-architecture-roadmap.md`，访问日期 2026-06-30：W2 非实机任务拆分。
- `docs/Isochronon-architecture.md` §1.2、§2.3、§7，访问日期 2026-06-30：Modbus 能力向量、Object Contract 和 W2 路线。
- `isocontract/contract.mbt`、`isocontract/ingest.mbt`，访问日期 2026-06-30：binding kind / lint / ingest 扩展点。
- `fieldbus_core/canopen/canopen.mbt`、`fieldbus_core/zenoh_mirror/zenoh_mirror.mbt`，访问日期 2026-06-30：medium-local adapter 包形状。
