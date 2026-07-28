# Lockwire 全工作区能力边界调研

日期：2026-07-27

## 1. 结论

结合 `moon.work` 中 8 个成员、架构文档、当前公开 `.mbti`、生产包依赖和 `TASKS.md` 核对后，可以把 Lockwire 的边界确定为：

> **Lockwire 是协议无关的确定性运行与传输底座。它拥有“怎么运行”的机制，不拥有“数据、设备、协议和工程项目是什么意思”的语义。**

这一能力边界后续已经通过逐项 grilling 固化为 Frame-first Link Session、Run Epoch、命名 truth point、strict Replay、provider composition 和双层 evidence 的 accepted baseline，详见 [`lockwire-link-session-design-decisions.md`](lockwire-link-session-design-decisions.md) 与 [`ADR-0001`](../adr/0001-lockwire-link-session-seam.md)。

这条边界在当前实现的**依赖方向、公开词汇和数据所有权上已通过 B4 重构和独立审计闭合**：Lockwire 的生产包没有反向 import `isocontract`、`concord`、`fieldbus_core`、`isoproject`、`MoonECAT` 或 `profinet_master`；协议和工程层通过 trace、live transport、HAL/IO adapter 等接缝向下使用 Lockwire。B4 已将 provider driver identity 留在 `fieldbus_core/*_master_harness`，将 PROFINET/DCP/SNMP load fixture 上移到 `fieldbus_core/profinet_load_profile`，并将根 facade 收缩为稳定、协议无关接口。

`scripts/check-package-boundaries.ps1` 先运行 `moon info`，再扫描 workspace 中 tracked + relevant untracked `moon.pkg`、Lockwire source 和 required generated-interface facts；MoonBit oracle 同时守住反向依赖、production vocabulary、required `.mbti` 缺失和根 facade structural allowlist。当前输出 `package_boundary_check=PASS`：109 个 package、207 个 source/interface facts、54 个 required interfaces、root imports 7/7，反向依赖、词汇、结构和 import 违规均为 0。`lockwire/test/**` 与 `*_test.mbt`/`*_wbtest.mbt` 是保留协议 evidence 文本的窄例外，普通 production package 没有例外。

因此，当前应采用下面的能力判定：

| 状态 | 判定 |
|---|---|
| 已形成可用底座 | 帧/字节运行原语、虚拟时间、确定性事件排序、fault/trace/replay、scenario/event/resource/observe、离线介质模型、native live transport 接缝、部分 native C adapter |
| 已有接缝但未闭环 | 同一协议核心跨 sim/real/replay/fault、统一 Medium 装饰器、完整 Medium 家族 trait、真实 reactor、真实嵌入式后端、端到端零拷贝 |
| 应由 Lockwire 补齐 | 协议无关的 SocketCAN、TAP/TUN、serial/RS-485 transport adapter，以及相应 generic capability/evidence |
| 不应由 Lockwire拥有 | PDO/SDO/WKC、CiA 402、PROFINET/EtherCAT 状态机与 codec、设备寄存器、Object Contract、MPST/编舞、provider runtime composition、工程项目模型、workbench UI |
| 横切交付事项 | Lockwire 自身 mooncakes 发布可以由 M7 跟踪，但发布不是运行内核能力；timeline viewer 应消费 Lockwire trace，由 IsoProject workbench/UI 层拥有 |

## 2. 调研范围和判定方法

### 2.1 工作区范围

当前 `moon.work` 成员为：

```text
lockwire
isocontract
concord
fieldbus_core
isoproject
isoproject_workbench_frontend
MoonECAT
profinet_master
```

本次以以下证据优先级判定当前能力：

1. 生产代码与 `moon.pkg` 依赖；
2. `pkg.generated.mbti` 公开 API；
3. `TASKS.md` 的 Done / Deferred / Blocked 证据状态；
4. `docs/lockwire-plan.md` 与 `docs/Isochronon-architecture.md` 的架构约束；
5. README 的边界说明。

`docs/lockwire-plan.md` 第 129 行附近的“当前缺口”是早期快照，不能单独作为现状依据。

### 2.2 判定规则

每项能力按四个问题判断：

1. **数据是否透明**：Lockwire 只搬运 `Bytes`、Frame、时间戳、endpoint、fault 和 trace 元数据，还是已经解释协议字段？
2. **决策是否协议无关**：同一机制能否不改内核地服务至少两种协议或两类介质？
3. **依赖是否单向**：协议/工程层可以依赖 Lockwire，Lockwire 不得依赖或枚举上层语义。
4. **证据是否匹配声明**：descriptor、host mock、offline fixture、local loopback、真实 NIC/板级运行必须分别标注，不能互相替代。

## 3. 架构约束

`docs/lockwire-plan.md:46-77` 明确区分 Isochronon、Lockwire、协议栈、Concord 和 fieldbus-core；`docs/lockwire-plan.md:96-113` 将硬边界固定为：

```text
怎么走       -> Lockwire
什么意思     -> 协议栈 / Concord / fieldbus-core / spec
仿哪颗芯片   -> 设备模型包
```

Lockwire 只可暴露 Reactor、Medium、Clock、Trace、Fault、Frame/Buffer、Endpoint，以及协议无关的 Scenario/Event/Resource/Probe。

`docs/Isochronon-architecture.md:55-86` 给出的整体分层与当前工作区基本一致：

```text
Profile / Object Contract / Concord
                 |
协议包与 fieldbus_core
                 |
Lockwire
                 |
Reactor / OS / HAL backend
```

因此，“Lockwire 只负责怎么跑”不是对所有底层代码的泛称，而是一个严格的所有权判据：

- 可以知道 Ethernet frame、CAN frame id、serial byte、queue、deadline、clock、link state；
- 不可以知道 EtherCAT WKC、CoE SDO、CANopen PDO、PROFINET AR、CiA 402 transition、Object authority 或 choreography role；
- 可以记录 opaque label，但不能把协议 label、协议 fixture 或 provider 源码目录固化为 Lockwire 的领域模型。

## 4. 当前实现事实

### 4.1 Lockwire 已经拥有的能力

| 能力族 | 当前实现证据 | 边界判定 |
|---|---|---|
| 帧与传输原语 | `lockwire/core` 的 `Frame`、`TxEvent`、`RxEvent`、`EndpointId`、`Medium`、`PointToPointMedium` | Lockwire 所有 |
| 时间 | `lockwire/clock` 的 `VTime`、`VirtualClock`、clock domain/cross-stamp；native clock 接缝 | Lockwire 所有 |
| 确定性排序 | `lockwire/sim` 的 P2P、segment、fabric、switched fabric、arbitrated bus 离线 runner 和 stable digest | Lockwire 所有 |
| 故障 | `lockwire/fault` 的 `FaultPlan`、seed、fault campaign、topology fault | Lockwire 所有，fault payload 必须保持 opaque |
| 记录与回放 | `lockwire/trace` 的 `Recording`、`Replay`、`TraceLog`、artifact、digest | Lockwire 所有 |
| 场景执行 | `lockwire/scenario` 的 `Event`、`ProcessHandle`、`AnyOf`、`AllOf`、step/run/checkpoint；`resource` 和 `observe` | Lockwire 所有 |
| 后端替换接缝 | `lockwire/live_transport` 的开放 `LiveTransportKind` / `LiveTransport` 与 handler chain | Lockwire 所有 |
| native transport | UDP loopback、Npcap/raw socket/pcap writer、interface discovery、manual gated send/capture、FramePool | Lockwire 所有，但真实运行证据必须单列 |
| wasm/offline 输出 | digest、trace、artifact 和离线运行面 | Lockwire 所有；产品 UI 不属于 Lockwire |

这些能力已经构成真实的“运行底座”，不应再沿用早期计划中“Lockwire 包不存在、PDES 未实现”的描述。

### 4.2 已实现但证据等级有限

#### Live transport

`lockwire/live_transport/live_transport.mbt` 已提供开放 ADT 和运行时 handler 注册；`lockwire/driver/native/live_transport_plugin.mbt` 已把 Npcap、raw socket、UDP 接入同一 transport surface。

这证明了**可替换 transport seam 已存在**，但不能自动推出：

- 任一完整协议栈已经在所有后端运行；
- 真实 NIC、权限、pcap/tshark、设备互操作已验证；
- live 路径已经零拷贝。

#### Native FramePool

`NativeFramePool` 和 slot 生命周期有 native 测试，但 `LiveTransport` 的 send/receive 仍以 `Bytes` 为边界，`NativeFramePool::stage_link_session_frame` 和 `read_link_session_frame` 也存在 Bytes/copied-slot 路径。当前只能声明：

> 已有 native FramePool 和受控生命周期，不是 DMA、AF_XDP 或完整 hot-path zero-copy。

#### Reactor / embedded

`lockwire/reactor` 当前公开的是 backend profile descriptor。epoll、IOCP、ThreadX 的 `live_runtime=true` 表示目标能力属性，不等于实际 reactor 实现已经跑通。

`lockwire/hal/embedded` 已有 host-side transport 形状、C hook 和 evidence plan，但源码注释和 `TASKS.md` 都明确板级 DMA、ETH descriptor、ThreadX build、CAN-FD、UART/RS-485 仍需外部工程和实机证据。

### 4.3 介质家族现状

计划要求的家族是：

```text
Medium
|- PointToPointMedium
|- SegmentMedium
|- SwitchedFabricMedium
`- ArbitratedBusMedium
```

当前 `lockwire/core/pkg.generated.mbti` 只有公开 `Medium` 和 `PointToPointMedium` trait。另一方面，`lockwire/sim` 已有：

- `SegmentLine`；
- `MinimalFabric`；
- switched fabric offline/QoS/IRT model；
- `ArbitratedBusMedium` concrete model。

所以准确结论是：

> 介质行为模型已经覆盖多家族，但统一 core trait 体系尚未固化；“有模型”不等于“公共家族接口已闭合”。

### 4.4 装饰器现状

`Recording`、`Replay`、`FaultPlan` 都已实现，但它们目前分别是 trace recorder/replayer 和 payload fault engine，没有实现统一的 `Medium -> Medium` wrapper contract，也没有公开 `RecordingMedium` / `FaultMedium`。

因此文档中的：

```text
Recording(Fault(RealMedium))
```

仍是目标组合形状，不是当前统一 API。

### 4.5 同一协议核心跨后端现状

全工作区已经出现两个真实适配接缝：

- `fieldbus_core/moonecat_live_adapter.LockwireNic` 包装 `lockwire/live_transport.LiveTransport` 并实现 MoonECAT `hal.Nic`；
- `fieldbus_core/profinet_live_adapter.ProfinetLockwireRawEthernetAdapter` 和 `ProfinetLockwireClockAdapter` 将 Lockwire live transport/clock 接入 PROFINET DCP 路径。

这证明：

1. Lockwire 的 live transport 可以被不同协议 provider 复用；
2. 协议 codec 和状态机留在 provider，上层适配器只做 seam translation；
3. provider adapter 放在 `fieldbus_core` 而不是 Lockwire 的方向正确。

但当前没有一个经端到端测试证明的统一：

```text
run(same_protocol_core, sim | real | replay | fault)
```

具体缺口包括：

- MoonECAT/PROFINET 尚未通过同一 runner contract 覆盖 sim、real、replay、fault；
- PROFINET 当前 Lockwire live adapter 主要闭合 DCP，不代表 AR/RT IO/Alarm/Record 全栈；
- Replay 和 FaultPlan 尚未作为同一 transport/Medium decorator 接入 provider runner；
- `E5C3B2` 仍 Deferred，workbench 的真实 provider runner 尚未接入；
- `D57V`、`D1V`、`D2V`、`R1V` 等真实链路证据仍锁定。

## 5. 全工作区能力所有权

| 模块 | 应拥有 | 不应拥有 |
|---|---|---|
| `lockwire` | opaque frame/bytes、time、event ordering、Medium behavior、fault、scenario、resource、trace/replay、generic OS/HAL/live backend seam | 协议字段、协议状态机、profile、对象含义、provider catalog、工程项目 |
| `isocontract` | Object Contract、schema、timing、freshness、authority、binding、ObjectMonitor | transport/backend 实现、协议 wire codec |
| `concord` | Global/Local Protocol、projection、role/order、ProtocolMonitor、ObserverBackend、静态 choreography contract | 热数据面循环、NIC/Medium、设备寄存器 |
| `fieldbus_core` | profile 语义、对象/协议映射、provider adapter、provider harness、跨协议公共语义 | OS-specific C transport implementation、工程 UI |
| `MoonECAT` | EtherCAT codec、ESC/ESM、PDO/WKC、mailbox/CoE/SDO、master hot path | 通用 deterministic runtime、工程项目模型、长期设备模型所有权 |
| `profinet_master` | DCP/RPC/AR/RT IO/Alarm/Record/GSDML/PROFIdrive 等 PROFINET 语义 | 通用 deterministic runtime、工程项目模型 |
| 独立设备模型包（例如 `moonecat-esc`） | 芯片/设备寄存器、ESC 行为、设备侧时序与故障模型 | 通用 transport/runtime、主站协议状态机 |
| `isoproject` | project、device tree、provider slot、runtime profile、binding、commissioning、evidence lifecycle、workbench server | 协议 codec、底层 NIC C ABI |
| `isoproject_workbench_frontend` | timeline/diagnostics/projects/reports 等 UI | trace truth、协议执行、live transport |

当前 `MoonECAT/hal/mock` 中的 `VirtualSlave`、`VirtualBus` 等证明的是遗留实现落点，不改变目标所有权：可复用的虚拟 ESC/设备寄存器模型应逐步迁入独立设备模型包，MoonECAT 只保留主站协议所需的 HAL contract 和测试 adapter。

### 5.1 Object Contract 和 Protocol Contract 的边界

当前公开 API 已与此所有权一致：

- `isocontract/pkg.generated.mbti` 公开 `ObjectContract`、`ContractRegistry`、`ObjectBinding`、`Authority`、`TimingContract`、`ObjectMonitor`；
- `concord/protocol_ast/pkg.generated.mbti` 公开 `GlobalProtocol`、`LocalProtocol`、projection、`ProtocolMonitor`、`ObserverBackend`；
- `fieldbus_core/profile_cia402/pkg.generated.mbti` 公开 `Cia402State`、controlword/statusword、transition、profile contracts/protocol。

它们可以消费 Lockwire `TraceLog` 和时间事实，但不能因此下沉到 Lockwire。

### 5.2 工程模型和 timeline viewer 的边界

`isoproject/pkg.generated.mbti` 已拥有 `IsoProject`、`DeviceTree`、`ProviderSlot`、`ProtocolAdapterBinding`、`RuntimeProfile` 和 `LinkCapabilityVector`；workbench 后端/前端拥有 session、stream、diagnostics、artifact 和 UI。

因此：

- Lockwire 输出 trace、digest、checkpoint、artifact schema；
- IsoProject 选择 provider/backend、管理工程 revision/session/evidence；
- workbench frontend 渲染 timeline。

浏览器 timeline viewer 不应再列为 Lockwire 内核缺口。`TASKS.md` 已将它并入 E3/E4 工程工作台路线。Lockwire 若提供 wasm-friendly trace 数据是合理的，但不拥有产品级 viewer。

## 6. 跨层接缝

### 6.1 Transport seam

```text
协议栈 HAL/IO trait
        ^
fieldbus_core provider adapter
        ^
lockwire/live_transport
        ^
Npcap / AF_PACKET / UDP / STM32 link backend
```

规则：

- Lockwire transport 只收发 opaque frame/bytes 和通用 link metadata；
- EtherType、protocol filter、frame decode、request/response correlation 由 provider adapter 或协议栈拥有；
- composition root 选择 backend，协议核心不枚举 OS backend。

### 6.2 Simulation seam

协议/profile 层可以把业务动作编码成 frame/bytes，再提交给 Lockwire Medium；Lockwire 返回 delivery/time/fault/trace 事实。协议层随后解释接收到的数据。

协议专用 load profile、报文 fixture、设备行为模型必须定义在 `fieldbus_core` 或协议包，最多调用 Lockwire 的 generic fabric/flow builder。

### 6.3 Trace/monitor seam

```text
Lockwire TraceLog
  |- isocontract ObjectMonitor
  |- Concord ProtocolMonitor / ObserverBackend
  `- IsoProject evidence/workbench
```

Lockwire 定义 trace 的时序与运行事实；上层 monitor 定义“这些事实是否合法、意味着什么”。

### 6.4 Composition seam

backend 选择和 provider lifecycle 应位于：

- provider CLI；
- `fieldbus_core/*_master_harness`；
- `isoproject` runner/workbench composition root。

Lockwire 可提供 neutral descriptor 类型和 capability probe，但不能维护“MoonECAT 应使用哪个源文件”“PROFINET 使用哪个 driver id”。

### 6.5 Evidence seam

Lockwire 可以拥有：

- generic replay/digest oracle；
- package-boundary/capability checker；
- generic live transport preflight 和 artifact checker；
- backend capability/evidence schema。

Provider 或工程层必须拥有：

- DCP/AR/PDO/SDO 等协议结果判定；
- 设备互操作声明；
- protocol-specific pcap/tshark oracle；
- commissioning/report/session 的业务结论。

## 7. 发现的边界债务

### 7.1 `lockwire/driver` 知道 provider catalog（B4 已关闭）

证据：

- `LinkDriverSource` 含 `MoonEcatHalNative`、`ProfinetRawNet`、`ProfinetUdpNet`、`ProfinetPcapDump`；
- `LinkDriverRuntime` 含 `MoonEcatFramePool`；
- `moonecat_link_driver_specs()` / `profinet_link_driver_specs()` 固化 provider id、源码路径和操作清单；
- root `lockwire` facade 继续 re-export 这些 API。

判定：

> `LinkDriverKind`、neutral runtime/capability descriptor 可以留在 Lockwire；具体 MoonECAT/PROFINET catalog 应移到 `fieldbus_core` provider harness 或各 provider adapter。

B4 resolution：删除 `LinkDriverSource` 与 provider-specific catalog，Lockwire catalog 只使用 `lockwire.native.*` id 和自身 source path；provider harness/binding 显式映射这些 generic driver id。`driver/native` capability 也改为 generic `requirement_id`，不再记录 provider binding id。

风险不是协议解析错误，而是反向知识导致：

- 上层目录改名会迫使底层 API 变化；
- 新 provider 要修改 Lockwire；
- root facade 把交付清单误呈现为内核运行能力；
- descriptor 容易被误读成 live evidence。

### 7.2 `lockwire/sim` 暴露 PROFINET fixture（B4 已关闭）

证据：

- `FabricLoadClass::ProfinetRtLoad`；
- `ProfinetRtLoadTraceReport`；
- `profinet_rt_load_profile()`；
- `"profinet.rt.cycle"`、`"background.dcp.identify"`；
- root facade re-export 相应类型和函数。

判定：

> generic fabric queue、priority、IRT phase window、background flow、load-class mechanism 属于 Lockwire；PROFINET/DCP/SNMP 场景配置和命名属于 `fieldbus_core` 或 `profinet_master` 的 test/profile adapter。

建议将底层保留为 generic `RealtimeCyclicLoad` / `AcyclicLoad` / `BestEffortLoad` 和 builder，把 PROFINET fixture 上移。

B4 resolution：`lockwire/sim` 现在只公开 generic load class、`run_fabric_load_profile` 和离线报告；PROFINET/DCP/SNMP label 及 ART/PI evidence boundary 由 `fieldbus_core/profinet_load_profile` 拥有。

### 7.3 状态文档漂移

- `docs/lockwire-plan.md` 的早期“当前缺口”已经落后于实现；
- 部分根 README 尚未呈现已有 native transport surface、manual gated runner 和本地 UDP loopback；如果其“无 native/live I/O”特指尚无真实 NIC/设备运行证据，则该限制仍然有效；
- 但 `TASKS.md` 对真实 evidence 的锁定比 README 更准确。

建议把“架构目标”和“当前能力矩阵”分开维护，避免用计划快照回答当前状态。

## 8. 抽象与接口提案

本节只提出后续收口方向，不代表本次已经实现。

### 8.1 固定三个层次

```text
Mechanism    Lockwire generic runtime/transport
Adapter      fieldbus_core provider adapter
Meaning      protocol/profile/object/concord
```

所有新功能先问“它修改的是运行机制、接缝翻译，还是数据含义”，再决定包位置。

### 8.2 收口 driver descriptor

Lockwire 保留中性结构：

```text
TransportKind
TransportCapability
BackendDescriptor
EvidenceState
```

provider 侧构造：

```text
MoonEcatProviderManifest
ProfinetProviderManifest
```

这样 neutral descriptor 有两个真实 adapter consumer，形成稳定接缝；Lockwire 不再枚举 provider。

### 8.3 收口 Medium 家族

先把已有 concrete model 反推为最小公共义务：

- `SegmentMedium`：window traversal；
- `SwitchedFabricMedium`：port queue、partition/heal；
- `ArbitratedBusMedium`：arbitration/error-frame。

每个 trait 至少由一个 sim model 和一个 adapter/fixture consumer 验证后再公开，避免只为计划形状增加浅接口。

### 8.4 统一装饰器

目标应是 transport/Medium operation envelope，而不是让 fault/trace 理解协议：

```text
MediumOperation
MediumResult
MediumDecorator
|- RecordingDecorator
|- FaultDecorator
`- RateLimitDecorator
```

需要明确：

- decorator 顺序就是 truth point；
- receive/timeout/close/error 也必须进入 envelope；
- FrameRef 生命周期不能在 wrapper 中退化成无条件 Bytes copy；
- real profile 可裁剪 Recording/Fault。

### 8.5 以一个协议闭合四后端

下一阶段不应继续增加 descriptor，而应选择一个已有协议核心，建立最小纵切：

```text
同一 codec/state machine
  + SimTransport
  + LiveTransport
  + ReplayTransport
  + FaultDecoratedTransport
  + 同一上层断言
```

验收必须同时证明：

- 协议包无 backend 分叉；
- 四种运行通过同一 adapter trait；
- replay 耗尽和 fault seed 可复现；
- live evidence 与 offline evidence 分开；
- Lockwire 不新增任何协议枚举或常量。

MoonECAT 已有 `hal.Nic` 和 `LockwireNic`，接缝更接近该目标；但具体纵切仍应由 provider harness 拥有，而不是写进 Lockwire。

## 9. 外设和交付能力归属

| 项目 | Lockwire 应拥有的部分 | 上层应拥有的部分 | 当前判定 |
|---|---|---|---|
| SocketCAN | CAN frame transport、timestamp、error/link metadata、generic arbitration evidence | CANopen NMT/SDO/PDO/OD、CiA 402 | Lockwire live adapter 未闭合 |
| TAP/TUN | packet transport、interface lifecycle、generic capture | IP/应用协议语义、工程配置 | 未闭合 |
| serial/RS-485 | byte transport、half-duplex direction、idle/timestamp、generic framing seam | Modbus RTU function/register 和设备语义 | 只有 HAL hook/evidence plan，未闭合 |
| timeline viewer | trace schema、wasm-friendly artifact | 工程 UI、筛选、session/revision、诊断含义 | 归 IsoProject workbench，不是 Lockwire core 缺口 |
| mooncakes 发布 | Lockwire 包元数据和独立安装验证 | workspace release orchestration | M7 Blocked；属于交付，不改变能力边界 |

## 10. 最终边界守门规则

后续评审可以直接使用以下规则：

1. **词汇规则**：Lockwire 生产 API 不新增协议、profile、设备、project、provider 专名。
2. **数据规则**：payload 对 Lockwire 保持 opaque；解析出的字段不得进入 Lockwire core/trace schema。
3. **依赖规则**：Lockwire 不 import 上层模块；协议包不 import OS/native backend；adapter/composition package 承接连接。
4. **后端规则**：Lockwire 定义 backend seam 和 generic implementation，composition root 选择 backend。
5. **证据规则**：descriptor、mock、offline、loopback、manual live、真实设备 evidence 分级记录。
6. **零拷贝规则**：只要 public/live seam 仍把 frame materialize 为 `Bytes`，就不能宣称端到端 zero-copy。
7. **UI 规则**：Lockwire 产出可视化数据，不拥有工程 viewer。
8. **扩展规则**：新 provider 只应新增 adapter/manifest，不应修改 Lockwire provider enum/catalog。

按这些规则，当前 Lockwire 的核心边界是可确定的，主要问题不是“底座不存在”，而是：

- 已实现能力需要从早期文档快照中重新基线化；
- 两处 provider/protocol 专用公开词汇需要上移；
- 多后端、装饰器、Medium 家族、zero-copy 和真实 backend 仍需用运行证据闭合。

## 11. 资料对照

| 来源 | 访问日期 | 现有具体实现/约束 | 采用 | 不采用或保留意见 |
|---|---|---|---|---|
| `docs/lockwire-plan.md` | 2026-07-27 | Lockwire 只回答“怎么跑”；R1-R15；Medium 家族和 decorator 目标 | 架构边界、依赖法则、目标接口 | 第 129 行附近早期状态快照不能作为当前实现事实 |
| `docs/Isochronon-architecture.md` | 2026-07-27 | 整体分层、Object/Protocol Contract、provider admission checklist | 全工作区所有权 | 路线图中的目标后端不能当作已实现证据 |
| `lockwire/*/pkg.generated.mbti` 与源码 | 2026-07-27 | 当前 public API、concrete model、live transport、native/hal/reactor 形状 | 实现事实 | descriptor 的 `live_runtime=true` 不当作 live run 证明 |
| `isocontract/pkg.generated.mbti` | 2026-07-27 | Object Contract 和 monitor owner | 所有权证据 | 不下沉到 Lockwire |
| `concord/*/pkg.generated.mbti` | 2026-07-27 | Protocol AST、observer、choreography contract | 所有权证据 | CH1B/CH2-CH5 未闭合部分不算运行能力 |
| `fieldbus_core/*/pkg.generated.mbti` 与 adapter 源码 | 2026-07-27 | profile、provider adapter/harness、MoonECAT/PROFINET live seam | adapter/composition owner | provider-specific catalog 不应继续留在 Lockwire |
| `isoproject/*` 与 frontend | 2026-07-27 | project/workbench/session/artifact/UI | 工程层 owner | 不把 workbench 视为 Lockwire runtime |
| `MoonECAT/*`、`profinet_master/*` | 2026-07-27 | 实际协议 codec/state/hot path | 协议 owner | 不把协议语义迁入 Lockwire |
| `TASKS.md` | 2026-07-27 | live/backend/packaging 的当前证据状态 | Blocked/Deferred 边界 | 不用 Done 的 descriptor/mock 推导真实设备闭环 |
| `scripts/check-package-boundaries.ps1` | 2026-07-27 | 107 个包的依赖边界检查 PASS | 依赖方向证据 | 只能证明静态依赖，不证明运行闭环 |
