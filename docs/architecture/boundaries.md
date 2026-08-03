# 职责边界

## Isochronon

Isochronon 是把工程意图、对象语义、角色协议、运行底座、provider 和证据闭合为一次可复现执行的方法与模块集合。它不以某个总线、设备类型或 UI 为中心。

## Lockwire

Lockwire 只负责“怎么跑”：

- 帧和字节怎样传输；
- 时间怎样推进和被测量；
- 同时事件怎样形成确定性全序；
- 故障怎样在运行边界被授权和注入；
- 场景怎样等待、恢复、结束；
- 运行事实怎样记录、回放和投影；
- simulation、replay、native base backend 怎样替换，以及 recording/fault decorator 怎样显式组合。

Lockwire 不负责“数据是什么意思”，因此不得拥有：

- PDO、SDO、WKC 或其他总线协议语义；
- CiA 402、PROFINET、Modbus、CANopen 状态机；
- 设备寄存器、GSDML、ESI、对象字典；
- MPST、`GlobalProtocol` 或 Object Contract；
- `ProjectDocument`、任务配置或工程库模型；
- provider-specific commissioning operation，例如 MoonECAT 的
  `inspect-bus-identity`。

IEEE 802.1AS/gPTP 是一个例外于“纯 primitive”的**链路层时间同步子系统**，但不例外于协议中立边界：它可位于 `lockwire/ethernet/gptp`，只输出通用时间同步测量与时钟质量事实，不解释 PROFINET/60802 工程语义。

## 语义与控制流

- `isocontract` 拥有单个逻辑对象的值域、约束、authority、freshness、timeout 和有效性。
- `concord` 拥有多角色交互的全局协议与可投影的控制流。
- `isoconformance` 消费 Object Contract、Global/Local Protocol 和 Lockwire RunTrace，给出一致性判定。
- profile 拥有行业/设备语义，例如 CiA 402 的唯一状态机真相。

## 工程与执行

- `isoproject` 持久化工程意图、依赖要求、任务、部署、角色和链路要求；不得导入具体 provider。
- provider 拥有协议实现、manifest、execution requirements、runner/commissioning action 和 observation normalization。
- composition root 在运行前冻结实现选择；active session 期间禁止切换。
- Workbench 是 headless application API 的适配器和 UI，不拥有编译、执行或证据真相。

## Assurance

- `isoassurance` 只拥有 policy、assessment、scoped signed claim、revocation/supersession、grant 和 trust verification；
- protocol/capture decoder 属于 stack/Lockwire owner，filesystem/process/private key 属于 host composition；
- 独立 verifier 消费已提交 artifact，不拥有 NIC；runtime/provider/Workbench 不能自签 claim；
- `AssuranceGrant` 只解决 production policy，`RunPermit` 单独授权一次 exact effect set；
- smoke harness、source scanner、发布审计和外部 oracle 属于 test/release tooling，不能成为生产运行时的自我证明字段。

完整 live 边界见 [真实 Backend、验证运行与 Assurance](real-backend-and-assurance.md)。
