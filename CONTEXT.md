# Isochronon

Isochronon 是把多种工业通信协议放到同一确定性运行、回放、故障和符合性验证方法中的整体架构。各协议、对象语义、工程模型和运行底座保持独立所有权，通过明确接缝组合。

## Language

**Lockwire**:
协议无关的确定性运行与传输底座，只定义帧如何移动、时间如何推进、事件如何排序、故障如何作用以及运行如何记录和回放。
_Avoid_: 协议框架、工程框架、设备模型

**Link Session**:
一个 endpoint 对链路的运行视图，是协议侧替换 simulation、live、replay 和 fault 组合时使用的统一接缝。
_Avoid_: Medium、协议连接、全网会话

**Medium World**:
包含多个 endpoint 并决定传播、交换、仲裁和拓扑行为的介质世界。
_Avoid_: Link Session、设备网络工程

**Framing Discipline**:
把带时间事实的有序 byte-stream chunk 按固定长度、长度字段、分隔符或静默间隔机制组装为 Frame Lease 的有状态 Lockwire Adapter。
_Avoid_: 协议解析器、checksum validator、Link Session 核心方法

**Frame Lease**:
对一个 frame 在特定生命周期阶段的不可伪造所有权许可；许可决定调用者能否写入、提交、读取或释放该 frame。
_Avoid_: 裸 buffer、slot id、C pointer

**Run Epoch**:
一次不可变运行配置的作用域，关联 seed、装饰器顺序、故障计划、Recording policy、资源预算和 evidence。
_Avoid_: 业务调度器、工程 revision、物理连接

**Session Capability**:
一个 Link Session Adapter 能提供的协议无关机制及其限制，例如支持的链路家族、帧资源、时间、truth point、Recording、fault 和 copy path 能力。
_Avoid_: 协议功能、运行需求、操作者授权、验证证据

**Capability Requirement**:
一次 provider run plan 对 Session Capability 提出的最小值、必须集合和允许集合；未满足时该 Run Epoch 不得启动。
_Avoid_: 自动降级提示、backend 默认值

**Negotiated Capabilities**:
Session Capability 满足一次 Capability Requirement 后得到并冻结到 Run Epoch 的确切能力契约。
_Avoid_: Adapter 的全部潜在能力、Capability Evidence、Run Authorization

**Capability Evidence**:
对 Session Capability 的 declared、observed 或 verified 状态及其来源所作的证明记录；它描述证据强度，不授予运行权限。
_Avoid_: Session Capability、Run Authorization

**Run Authorization**:
操作者或工程策略对一次 Run Epoch 中 live I/O、live fault 或手动动作作出的显式许可。
_Avoid_: backend 支持、设备已验证、永久全局开关

**Live Fault Authorization**:
绑定一次 Run Epoch、精确 live endpoint、Fault Plan 和有界 fault scope 的一次性 Run Authorization；允许 live I/O 本身不能替代它。
_Avoid_: `allow_live`、全局 fault 开关、可复用 token

**Family Fault**:
只对某一链路家族成立的传输机制故障，例如 CAN error frame/bus-off 或 serial break；它由该 family 的 Session executor 执行。
_Avoid_: 协议错误、设备状态、跨 endpoint 拓扑故障

**Truth Point**:
frame 在运行路径中具有明确观察含义的命名阶段，例如协议提交视角或链路实际收发视角。
_Avoid_: 任意日志位置、隐式装饰器顺序

**Transcript**:
按 truth point、因果关系和时间顺序保存的双向 frame 交换事实，可用于严格回放和字节级对照。
_Avoid_: 仅 RX fixture、普通日志

**Recording Policy**:
一次 Run Epoch 对 frame 内容和运行事实的保留等级；它决定工件只能用于摘要、可用于回放，还是可用于完整取证。
_Avoid_: 日志级别

**Trace Budget**:
一次 Run Epoch 为 Recording 冻结的有界资源额度，包括可记录事件、payload 字节、chunk 大小和待写 chunk 数；额度耗尽必须产生显式结果。
_Avoid_: 可自动扩张的缓存、隐式磁盘容量

**Transcript Incomplete**:
一次 Recording 因事件或 payload 丢失、sink 失败、资源耗尽或终结未完成而不能证明 transcript 完整的状态；该状态不能用于严格回放或 Evidence Closed。
_Avoid_: 可回放、部分成功

**Transcript Complete**:
一次 Recording 已通过 orderly drain 保存并校验其 policy 要求的全部双工事实和终结状态；它是严格回放的前提，但不等于协议符合或 Evidence Closed。
_Avoid_: 场景成功、协议正确、实机验证完成

**Provider Harness**:
把具体协议栈的运行接口接到 Link Session，并执行协议用例、返回 typed result 与 evidence facts 的协议提供者入口。
_Avoid_: Lockwire backend、IsoProject workbench

**Architecture Closed**:
统一接缝、Adapter 和自动化 simulation/replay/fault 证据已经闭合，但真实链路仍明确标记为未验证的状态。
_Avoid_: live complete、设备互操作完成

**Evidence Closed**:
真实接口、设备、链路工件和外部 oracle 已验证同一运行纵切的状态。
_Avoid_: runner available、descriptor complete、manual entry exists

**External Oracle**:
独立于被测协议实现、消费实际链路工件并解码或对照其结果的外部工具或参考实现；它提供符合性证据，但不参与 runtime 控制流。
_Avoid_: 同一 codec 的 roundtrip、内部 mock、容器可读取检查
