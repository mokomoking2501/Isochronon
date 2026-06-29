# W1A CANopen CiA 402 本地接入研究

## 范围

- 任务：`W1A-CANOPEN-CIA402-LOCAL`。
- 目标：先做纯 MoonBit CANopen/CiA 402 本地接入骨架，复用 W0 `fieldbus_core/profile_cia402` 的对象契约语义，不依赖 SocketCAN、vcan、CANopenNode 运行时或真实 CAN 硬件。
- 非目标：不实现 `ArbitratedBusMedium`、位级仲裁、CAN 错误禁闭、EDS/DCF 解析、SDO 分段传输、PDO 映射配置协商、外部 oracle/diff 或真实设备验证。

## 本地证据

- `TASKS.md` 将 W1A 定义为本地纯 MoonBit 任务，并把 SocketCAN/vcan/CANopenNode oracle 拆到 `W1B-CANOPEN-ORACLE-VCAN` blocker。
- `docs/Isochronon-architecture.md` §1.2 规定同一应用对象在 CoE 与 CANopen 上必须共享 Object Contract，只允许 binding 不同；§7 W1 说明 CANopen 增量应复用 OD/SDO/PDO 语义。
- `fieldbus_core/profile_cia402/profile_cia402.mbt` 已登记 `axis.controlword/statusword/mode/target_position/actual_position/fault` 六个对象、CiA 402 index/subindex、CoE/PDO binding，以及 `CiA402EnableFaultReset` 协议流程。
- `concord/protocol_ast/ProtocolMonitor` 会忽略 local protocol 未声明的 label；因此 CANopen trace 可以包含 NMT/Heartbeat 事件，同时 CiA 402 protocol monitor 只消费 profile 级对象事件。

## 参考实现证据

- CANopenNode `301/CO_driver.h` 的 default CANopen identifiers 给出 NMT `0x000`、TPDO1 `0x180 + nodeId`、RPDO1 `0x200 + nodeId`、SDO server response `0x580 + nodeId`、SDO client request `0x600 + nodeId`、Heartbeat `0x700 + nodeId` 等默认 COB-ID。
- CANopenNode `301/CO_NMT_Heartbeat.h` 给出 NMT 状态/命令：pre-operational `127`、operational `5`、stopped `4`，start/stop/pre-op/reset 命令分别为 `1/2/128/129/130`。
- CANopenNode `301/CO_SDOserver.h` 把 SDO download/upload 区分为对象字典 index/subindex 的 client/server 访问；W1A 只记录 expedited/local trace label，不实现完整 SDO 状态机。
- CANopenNode `301/CO_PDO.h` 区分 RPDO 与 TPDO，且 PDO 处理只在 NMT operational 下进入数据面；W1A 只把 `axis.target_position/controlword` 映射到 RPDO1，把 `axis.statusword/actual_position` 映射到 TPDO1。

参考链接：

- <https://github.com/CANopenNode/CANopenNode/blob/master/301/CO_driver.h>
- <https://github.com/CANopenNode/CANopenNode/blob/master/301/CO_NMT_Heartbeat.h>
- <https://github.com/CANopenNode/CANopenNode/blob/master/301/CO_SDOserver.h>
- <https://github.com/CANopenNode/CANopenNode/blob/master/301/CO_PDO.h>

## 设计决策

- 包位置采用 `fieldbus_core/canopen`，而不是新建发布态 `mooncanopen` module。理由：W1A 是本地 profile/binding 骨架，仍属于 `fieldbus_core` 的接入压测，不承诺独立协议栈发布面。
- 在 `isocontract.BindingKind` 增加 `CanopenSdo`，避免把 CANopen SDO 伪装成 `CoeSdo` 或退回 `TraceLabel`。`CanopenPdo` 继续要求 `index/subindex/channel`，`CanopenSdo` 要求 `index/subindex/channel`。
- 在 `profile_cia402` 增加 `cia402_contracts_for_bindings(bindings)`，使 CoE 与 CANopen 使用同一份 contract construction 逻辑；CANopen 包只提供新的 binding array。
- CANopen trace fixture 使用同一 `CiA402EnableFaultReset` protocol label，外加 NMT enter-operational 和 heartbeat label。ObjectMonitor/ProtocolMonitor 只检查登记的六个 CiA 402 对象，NMT 事件作为本地 trace coverage 证据。

## 验收计划

- `isocontract`：新增 `canopen_sdo` ingest/lint 正负例，确认 public binding kind 扩展不破坏已有 CoE/PDO/Zenoh binding。
- `fieldbus_core/canopen`：测试 CANopen COB-ID 计算、NMT command/state code、CANopen binding 与 CoE binding 的 object/schema/timing/safety 复用关系、NMT/SDO/PDO trace fixture 覆盖、ObserverBackend report 通过。
- `fieldbus_core` facade：re-export 本地 CANopen 接入 API，并刷新 `.mbti` 作为 public API evidence。
- 验证命令：`moon check`、`moon test isocontract`、`moon test fieldbus_core\\canopen`、`moon test fieldbus_core`、`moon fmt --check isocontract fieldbus_core`、`moon info isocontract`、`moon info fieldbus_core\\canopen`、`moon info fieldbus_core`、`moon check fieldbus_core\\canopen --target all`、`moon check fieldbus_core --target all`、`git diff --check`。
