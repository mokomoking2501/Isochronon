# Isochronon 架构 v3.5：对象契约 · MPST-style 控制协议 · 多协议确定性模拟栈

> **定位**：v2 给出了 DST 内核的理论基底（PDES 推进、执行时间模型 κ、时钟域、E2-replay/E2-conform、δ 分解）——这些**全部不动**，推导仍以 v2 为准。v3 做三件事：① 把介质层泛化为四类家族以承载 PROFINET / CANopen / PROFIBUS DP / Modbus；② 把"协议接入"形式化为一份可执行清单；③ 把整套架构映射到 **MoonBit 现阶段实际具备的语言与工具特性**上，给出包布局与实现决策。
>
> 设计哲学一句话：**内核协议无关、介质承载 MAC 语义、profile 层吃掉跨总线复用、一切接缝走语言原生机制**（virtual package + trait object + extenum），不发明语言没有的东西。
>
> **v3.1 修订**（经特性核查）：① `extenum`（MoonBit v0.9.2，2026-05，晚于本文初版的知识基线）确认为跨包可扩展枚举——`+=` 扩展构造子、匹配带 `@pkg.C` 前缀、**穷尽性强制通配符**；据此立"开放词汇表 / 封闭状态空间"二分规则（§5.4）。② moonchor 确认为**库级动态 EPP**（HasChor/ChoRus 谱系，Backend 注入式投影）——编舞侧 codegen 取消，conformance monitor 由 ObserverBackend 派生（§5.5）；但器件描述摄取不是编舞可替代之物，且 ENI 实为运行时解析（修正 v3 的 pre-build 错置）。③ 收编 v0.9.2 周边：`declare` 关键字接清单脚手架、async 的 `raw_fd`/signal、`suberror` 旧语法弃用。
>
> **v3.2 修订**：去 PROFIBUS DP（接入波取消、类目保留备复活），入 zenoh——但 zenoh 不是第五条总线而是**第二个域**：架构显式分为确定性现场域与分布式协调域（§1），zenoh 以协议包形态绑定既有介质（§2.3），包络改为随机包络 + liveness 义务（§3.1），接入清单分叉出分布式模板（§4 ①′–⑤′），moonchor 增第四后端 ZenohBackend（§5.5），实现走 moonzenoh 确定性子集 ‖ zenoh-pico FFI 双轨（§5.1）。唯一接近内核的改动是 K1 场景层故障编排（§7）。
>
> **v3.3 修订**（修正 v3.2 的范畴错误）：主从站是分布式的退化情形，"现场域 / 协调域"的二分把**约束强度**误当成了**总线种类**。废除两域二分，代之以**能力向量**（§1.1）——单 initiator / 有界延迟 / 全序投递 / 分区可能 / 时钟同步保证 五个声明式分量，每协议（乃至每条链路）在谱上取自己的坐标。E2 强度、包络类型、分支裕量义务、故障词汇全部改为**读向量分量**触发，而非读盒子标签（§3.1 / §6.2 / §2.3 触发条件重写）。zenoh 降回普通协议包（与 CANopen/Modbus 平级，只是向量取值更松），协调域盒子删除，接入清单两套模板并回一套（§4）。现场总线只是向量取"严格"端的特例。骨架因此比 v3.2 更小。
>
> **v3.4 修订**（纯路线图调整，架构骨架不动）：PROFINET RT 工程量过重（SwitchedFabricMedium + 背景流量发生器 + PI 强制认证对接），从 W3 降级后置为 W5，不在主线关键路径。zenoh 提前——**K1 + W4′ 升为紧随 W1 的优先支线**（理由见 §7）：它落在能力向量最松端、最早把经典分布式 DST（分区/愈合/迟到加入）接回这套架构，且 wasm 演示叙事价值最高、零 FFI 可跑、不依赖任何真机硬件。新主线序：W0 → W1 → {K1, W4′} → W2 → W5(PROFINET)。SwitchedFabricMedium 与背景流量发生器随 W5 后置，故 zenoh 的 TCP/UDP 绑定在 W4′ 阶段先用 Fabric 介质的**最小可用实现**（仅延迟/丢失/乱序，不含 netload 级交叉流量建模），完整 Fabric 待 W5 补齐。
>
> **v3.5 修订**（架构推进版）：在 v3.4 的能力向量 / DST / 接入清单骨架上补足两块缺口。① 新增 **Object Contract 层**（§1.2）：把应用可见对象显式建模为 Signal / Command / Query / Event / Lifecycle，并给出 timing / freshness / authority / validity / binding 语义；能力向量回答“链路能保证什么”，Object Contract 回答“这个通信对象是什么、何时有效、能绑定到哪里”。② 新增 **Protocol Contract 层**（§1.3）：把 MPST-style global protocol / local projection / monitor 变成 Concord/spec 的显式工件，而不是只隐含在 moonchor 宿主代码里；moonchor 继续负责可执行编舞，协议 AST 负责静态检查、投影、conformance 和 lint。③ 接入清单由“五件套”升为**六件套**（§4），新增对象契约/绑定验收；§3.3 补随机包络的负载剖面、场景语法与置信口径；路线图新增 **W−1 Contract Kernel**，先落对象契约与协议 AST，再推进 W0/W1/K1。
>
> **2026-07-29 工程组合裁决**：工程声明、provider companion manifest 和 runtime runner 是三个独立组合面，不再用一个“provider 配置对象”混装。`IsoProject` 只声明工程意图；最终 backend 在运行前固定 positive `workbench_composition_generation`、embedded manifest bundle catalog 和后续 runner assignments；`RunProfilePlan` 是由 active project revision 编译出的执行视图，不是第二份工程真源。E17 只闭合 manifest catalog 与 provenance，不动态加载 provider、不读取工程给出的路径，也不把离线选择提升为 live 证据。

---

## 0. 命名与体系

本体系定名 **Isochronon**。

**命名的层级**——名字命的是**整体架构 / 方法论**这一层，不是任何单一工件。三层身份须分清：

```
方法论    把硬实时确定性约束与分布式协调约束统一在一条能力谱上，
          由单一确定性模拟（DST）内核驱动、用 E2-replay/E2-conform 对齐真机
  ↓
架构      Isochronon —— 即本文档描述的那套结构与决策（v2 内核 + v3.x 泛化）
  ↓
工件      Concord（编舞）· moonecat / moonecat-esc（EtherCAT）·
          moonzenoh（最松向量协议）· Lockwire（确定性传输内核）· spec（契约）·
          fieldbus-core · 各 moon* 协议包
```

工件各有其名、各论各的；Isochronon 是统摄它们的伞名，**不吞并**任何子工件的命名（不拿 Lockwire 指代整体，亦不拿 Isochronon 指代某个包）。

**词源理据**——iso-chronos，"等时"。一词双关，恰好命中本架构区别于一切现有 DST 的那一点：

1. **isochronous**——EtherCAT DC / TSN 的等时实时性，体系的硬实时一端（能力向量 `有界延迟=是 ∧ 时钟同步保证=物理钟` 的极点）。
2. **单一时间轴**——§4.2 的 PDES 推进把多个物理时钟域与混合逻辑时钟域**统一到一根虚拟时间轴**上等时步进；这正是数据库 DST（单逻辑时钟）做不到、而本架构的全部差异化所在。

名字本身独特、可检索、无近义工件撞名，适合作顶层 mooncake 命名空间根。

**命名空间约定**：

- 顶层组织/命名空间根：`Isochronon`（文档、仓库组、叙事统一用此名）。
- mooncake 包：保持既有具体名（`mokomoking2501/lockwire`、`mokomoking2501/moonecat`、`mokomoking2501/moonzenoh`、`mokomoking2501/fieldbus-core`…），归于 Isochronon 体系之下但各自独立发布（OSC2026 的 ~8 包计划即此体系的切片）。
- 文档族：本系列文档统一以 `Isochronon-architecture-vX` 命名；版本链语义不变（v2 = 理论内核，v3.x = 泛化与落地，v3.5 = 当前）。

**身份取舍**——Isochronon 偏冷峻、学术，这对"可被引用的方法"是优点；若用作 OSC2026 参赛项目的对外叙事名，可在其上另起一个更具象的展示名，但**方法论/架构层始终以 Isochronon 为正名**，不混用。

---

## 1. 总体分层（v3.5 修订）

```
┌────────────────────────────────────────────────────────────────────┐
│ Profile 层             CiA 402 / PROFIdrive / 应用 profile          │
│                        profile 状态机复用与设备族语义               │
├────────────────────────────────────────────────────────────────────┤
│ Object Contract 层     Signal / Command / Query / Event / Lifecycle │
│   （v3.5 新增）        timing · freshness · authority · binding      │
├────────────────────────────────────────────────────────────────────┤
│ Concord / Protocol     moonchor 可执行编舞 + MPST-style 协议 AST     │
│ Contract 层（v3.5 明确） projection · local monitor · trace conform  │
├────────────────────────────────────────────────────────────────────┤
│ 协议包                  moonecat │ mooncanopen │ moonpnio │          │
│                        moonmodbus │ moonzenoh（能力向量取值不同，    │
│                        不是另类域）                                │
├────────────────────────────────────────────────────────────────────┤
│ fieldbus-core          OD 语义 · framing 公共件 · ENI/EDS/GSDML ingest│
│                        profile 接入点 · 对象绑定公共基元             │
├────────────────────────────────────────────────────────────────────┤
│ spec                   不变量 · 包络矩阵谓词 · Π 定义 · 实验框架 F   │
│                        E2 关系 · 时序分支裕量 · 契约 lint            │
├────────────────────────────────────────────────────────────────────┤
│ Lockwire               Medium 家族（§2）+ 装饰器栈 +                 │
│                        FramingDiscipline + NodeProcessing(κ 包裹)    │
├────────────────────────────────────────────────────────────────────┤
│ Reactor（virtual pkg） reactor_sim │ reactor_epoll │                 │
│                        reactor_threadx   ← 编译期三选一              │
└────────────────────────────────────────────────────────────────────┘
```

内核协议无关性是一个**需要被反复证实的主张**而非声明：每接入一个新 Medium，S0 验收项（确定性自检、线性化合法性）原样重跑（§4 横切验收）。v3.5 增加的 Object Contract 与 Protocol Contract 不改变 v2 内核；它们把“应用语义”和“控制协议正确性”显式化，并把原本散落在 profile、Π、spec、moonchor 中的接口约束收束为可审计工件。

Lockwire 在这一分层中只负责“怎么跑”：帧和字节怎样传输、时间怎样推进、事件怎样排序、故障怎样注入、场景怎样执行/记录/回放，以及后端怎样替换。PDO/SDO/WKC、CiA 402、PROFINET 状态机、设备寄存器、MPST、Object Contract 和工程项目模型都属于上层；不得因为 provider composition 或 workbench 接入而下沉到 Lockwire。

### 1.1 能力向量（取代 v3.2 的两域二分）

主从站是分布式的退化情形——EtherCAT 主轮询从 = star 拓扑上单 initiator、零分区、全序、有界延迟；CAN 多主放松一档；zenoh 放松到尽头（多 initiator、分区、无全序、无界延迟）。这是一条**连续谱**，不是两个物种。故废除"现场域/协调域"二分，代之以每协议（乃至每条链路）在谱上的坐标——**能力向量**：

| 协议/链路 | 单 initiator | 有界延迟 | 全序投递 | 分区可能 | 时钟同步保证 |
|---|---|---|---|---|---|
| EtherCAT | 是 | 是（闭式） | 是 | 否 | DC <1µs |
| CANopen | 否 | 是（RTA） | 是（仲裁） | 否 | SYNC 窗口 |
| Modbus | 是 | 是 | 是 | 否 | 无 |
| zenoh（TCP/UDP） | 否 | 否 | 否 | 是 | HLC（仅因果） |
| **zenoh-over-serial** | 否 | **是**（P2P 串行） | 否 | 会重连 | HLC（仅因果） |

末行是二分模型放不下、向量却精确描述的混合体：传输确定性靠现场端、投递保证靠分布端。**这五个分量是架构行为的真正驱动量，且不齐步走**——因此需要向量而非单一标签。它落在 `spec` 里每个协议的声明式表头，下列机制全部改为**读分量**触发：

- **E2 强度**（§6.2）：`有界延迟 ∧ 全序` 为真 → 带 δ 包络的强相等；任一为假 → 退到"逻辑符合 ∧ 分位包络"。EtherCAT 自动落前者，zenoh 落后者，zenoh-over-serial 落"传输有界但投递无序"的中间档——盒子给不出，向量算得出。
- **包络类型**（§3.1）：`有界延迟` 决定该列填闭式/RTA/NC（最坏界）还是分位+liveness（随机界）。
- **分支裕量义务**（§6.2）：`时钟同步保证` 决定能否对绝对时间分支——有 DC/有界才许，仅因果序（zenoh）则禁（spec lint）。
- **故障词汇**（§2.3）：`分区可能` 为真才解锁 Partition/Heal 与 K1 编排器；EtherCAT 此位为假，本就测不了也不会被要求测。
- **时钟域类型**（v2 §4.4）：`时钟同步保证` 取 HLC 档时，时钟域模型用**混合逻辑时钟**（zenoh/uhlc），与物理钟并列。

差异化机制一个没丢——v2 那套全在，只是触发条件从"看盒子"改成"读向量"，更细更准，且一套规则覆盖整条谱（现场总线 = 向量取严格端的特例）。

**两条铁律仍在**（现按分量表述）：网关上凡 `有界延迟=否` 的协议任务一律低优先级、其干扰入 κ 记账（zenoh 不进控制环关键路径）；凡含 FFI 黑盒的轨永在确定性边界外，sim 内只认纯 MoonBit 实现（zenoh-pico ↔ moonzenoh）。

### 1.2 Object Contract 层（v3.5 新增）

能力向量描述的是**协议/链路能力**；Object Contract 描述的是**应用可见通信对象**。两者不能互相替代：

```
Capability Vector  回答：这条链路/协议能保证什么？
Object Contract    回答：这个对象是什么、何时有效、谁能写、如何绑定？
Protocol Contract  回答：哪些角色可以按什么顺序交换哪些对象？
```

Object Contract 的最小对象族固定为五类，避免把所有协议强行压成 pub/sub，也避免把 EtherCAT PDO 周期循环伪装成会话消息：

| 对象 | 语义 | EtherCAT / CANopen 典型绑定 | zenoh 典型绑定 |
|---|---|---|---|
| **Signal** | 最新值、周期采样、可带 source timestamp | TxPDO / TPDO / process image | `put`/pub 到 key expression，常作降采样镜像 |
| **Command** | 设定值、控制字、一次性命令，带 authority 与有效期 | RxPDO / RPDO / controlword / setpoint | command key，进入 gateway command buffer |
| **Query** | 参数读取、诊断、配置访问 | SDO / CoE / mailbox / Modbus register | queryable / get-reply |
| **Event** | 报警、状态变化、故障上报 | EMCY / AL state / WKC/DC 诊断 | event key / pub-sub |
| **Lifecycle** | 设备状态机、控制模式、恢复流程 | ESM / NMT / CiA 402 / PROFIdrive | session state / admin key / orchestrated state |

规范形态：

```yaml
object: cell.axis_1.actual_position
kind: Signal
schema: i32
semantics: latest_value
source_clock: ethercat_dc
timing:
  period: 1ms
  max_age: 2ms
  deadline: none
reliability:
  ordered: true
  loss_policy: latest_only
safety:
  authority: read_only
  validity: sampled_at_source
binding:
  ethercat:
    type: TxPDO
    index: 0x6064
    subindex: 0
  zenoh:
    key: cell/axis/1/state/actual_position
    publish_rate: 50Hz
    mirror: derived_not_control
```

Object Contract 的关键规则：

1. **绑定合法性由能力向量判定，不由协议名判定。** `deadline=hard ∧ max_age≤T` 的对象必须绑定到 `有界延迟=是` 的路径；`source_clock=physical` 的绝对时间分支必须要求 `时钟同步保证=物理钟` 或有明确 clock-bridge 证明。zenoh 可以承载 mirror、diagnostic、soft command，但不能单独承载硬实时闭环对象。
2. **Signal 与 Command 分离。** 一个对象可以有现场绑定与分布式镜像，但写路径与读路径必须分开声明；否则 gateway 很容易把 telemetry 的 best-effort 语义误用到 motion command。
3. **freshness 是对象属性，不是 transport 属性。** 同一个 TxPDO 值在 EtherCAT 本地是 1 ms fresh，在 zenoh 订阅端可能是 20 ms fresh；两者必须是同一源对象的不同 view，而非同一个有效性断言。
4. **安全策略在对象层落位。** `authority_required`、`valid_range`、`validity_window`、`timeout_action` 属于 Command Contract；MPST 只保证顺序合法，不能替代数值安全和权限校验。

对象契约在实现上可由 `isocontract` 包承载：schema、timing、safety、binding 是数据；合法性规则在 `spec/contract_lint` 中实现；运行时监视器消费 trace 事件检查 `max_age`、deadline、authority、range、timeout_action。

### 1.3 Protocol Contract 层：MPST-style AST + moonchor（v3.5 明确）

v3.4 的 moonchor 负责**可执行编舞**，但库级 CP 没有独立的全局类型对象。v3.5 明确补一份 **Protocol Contract** 工件：一个 MPST-style 的小型协议 AST，作为 Concord/spec 的静态对象。

```
GlobalProtocol
  ::= Send(from, to, label, payload_schema, edge_contract)
    | Choice(owner, branches)
    | Rec(name, body) | Continue(name)
    | Timeout(edge, fallback)
    | Fault(edge, recovery)
    | Parallel(groups)        // 仅限可证明互不干扰的控制面分支
```

它与 moonchor 的关系是“双工件同源约束”，而不是互相替代：

| 工件 | 责任 | 边界 |
|---|---|---|
| **Protocol AST** | global protocol、local projection、静态 lint、monitor 生成 | 不执行真实通信，不碰介质 |
| **moonchor 函数** | 同一控制流程的可执行编舞，通过 Backend 投影到 Sim/Bus/Observer/Zenoh | 不负责反推出完整全局类型 |
| **ObserverBackend** | 消费 pcapng/trace，按 local protocol 检查 conformance | 只验证被执行场景，不证明全集 |
| **Object Contract** | payload/schema/timing/safety/binding 的语义源 | 不规定多方交互顺序 |

基本约束：

- **控制角色固定，观察角色动态。** Controller / Gateway / Safety / EtherCATMaster 这类角色进入 MPST-style session；Dashboard / Logger / Cloud Debugger 只作为 Object mirror 的 subscriber，不强制进入 session。
- **热数据面不进 MPST。** 周期 PDO 循环保留手写热路径；它发出的 trace event 交给 ObserverBackend 检查。MPST-style AST 只管 control plane、configuration、authority、fault recovery、query session。
- **跨能力边的时间分支必须 lint。** 若协议边跨 `有界延迟=否` 或 `时钟同步保证=HLC` 的链路，则禁止绝对时间分支；只能写 `logical order`、`timeout with fallback` 或随机包络下的 liveness 断言。
- **projection 不是信仰，是工件。** 每个 GlobalProtocol 必须投影成各角色 LocalProtocol；投影结果进入 runtime monitor，与 moonchor 的角色执行 trace 对齐。

示例：

```text
protocol AxisAuthority {
  Controller -> Gateway: RequestAuthority(axis_id)
  Gateway -> Safety: Check(axis_id)
  Safety -> Gateway: Granted | Denied
  choice Safety {
    Granted:
      Gateway -> Controller: AuthorityGranted(token)
      Controller -> Gateway: SetTarget(position, seq, deadline)
      Gateway -> EtherCATRT: CommitNextCycle(target)
      EtherCATRT -> Gateway: Applied(cycle_id) | MissedDeadline
      Gateway -> Controller: Ack | Timeout
    Denied:
      Gateway -> Controller: AuthorityDenied(reason)
  }
}
```

这就是 MPST 在 Isochronon 中的正确位置：**它是控制面协议正确性工件，不是通信抽象的唯一根。**

---

## 2. 介质家族与故障语义

### 2.1 介质家族

| 介质类 | 协议 | MAC 语义（即仿真对象） | 特征非确定性 |
|---|---|---|---|
| **PointToPointMedium**（薄） | Modbus RTU、点对点以太网 | 字节/帧流 + 延迟/丢失/损坏 | RTU 的 t3.5 静默定界=**时间即帧界**，分支裕量义务下沉到 framing 层 |
| **SegmentInterpreter**（厚） | EtherCAT | 按线序遍历拓扑、逐从站在途读写（FMMU/SM）、累加端口延迟 | 环路传播、DC 相位（v2 §4.4–4.5） |
| **SwitchedFabricMedium** | PROFINET RT、EtherNet/IP、Modbus TCP | 存储转发、每端口优先级队列、**背景流量发生器** | 排队延迟、交叉流量干扰、netload 下丢帧；IRT 红/绿相位=离线调度 |
| **ArbitratedBusMedium** | CAN / CANopen（CAN FD 加帧格式即可） | 逐位优先级仲裁=**非抢占调度器**、位填充、错误帧+自动重传、错误禁闭状态机(TEC/REC) | 帧时长数据相关（填充位）、重传级联、bus-off |
| **TokenMultidropMedium** | PROFIBUS DP（类目保留，接入波取消——v3.2） | RS-485 半双工多点 + 令牌轮转 + 循环轮询；DP-V2 等时模式接时钟域 | 令牌轮转时序、GAP 更新、串行重试 |

### 2.2 故障语义解释表（每介质必交付的工件）

FaultNic 原语不变，**语义由介质解释**——这张表是接入清单①的强制交付物，不允许有空格：

| 原语 | 以太网系 | CAN | RS-485/DP |
|---|---|---|---|
| corrupt | FCS 失败 → 静默丢弃 | **错误帧广播 + 全网自动重传 + TEC++** | 字符级奇偶/帧错 → FDL 重试 |
| drop | 帧消失 | （物理上罕见；建模为仲裁期扰动） | 字符丢失 → 超时重试 |
| delay | 排队/线路延迟 | 仲裁阻塞（高优先级压制） | 令牌持有/轮询延迟 |
| reorder | 交换网可能 | **不可能**（总线全序）→ 注入即非法，介质拒绝 | 不可能（半双工） |
| dup | 交换网可能 | 重传即受控重复 | 重试即受控重复 |
| clock-* | v2 §4.4 全套 | SYNC 生产者抖动、采样点偏移 | DP-V2 等时时钟扰动 |

CAN 行的要点：在 CAN 上 corrupt ≠ 丢失，而是触发协议内反应链（错误帧 → 重传 → 错误计数 → 可能 error passive/bus-off）。不写进 spec，CAN 的 DST 会系统性测错东西。

### 2.3 传输绑定与故障词汇（按向量分量解锁）

**zenoh 不是新介质类，也不是新域——只是一个 `有界延迟=否 ∧ 分区可能=真` 的普通协议包。** 它按协议设计运行于数据链路/网络/传输层之上：会话协议提供有序 best-effort 与可靠两类通道、优先级、分片（无限 MTU），每次交换仅 4–6 字节开销。因此以**协议包**形态接入，传输绑定落在既有介质上，故障语义全部继承所绑介质：

| zenoh 链路 | 绑定介质 | 该链路向量差异 |
|---|---|---|
| TCP / UDP（单播/组播） | SwitchedFabricMedium（W4′ 阶段用最小实现：延迟/丢失/乱序 + 分组隔离，**不含背景流量发生器**，完整版随 W5 到位，§7） | `有界延迟=否`、`分区可能=真` |
| serial（UART） | PointToPointMedium | `有界延迟=是`（P2P），但 `全序=否 ∧ 会重连` |

**故障词汇由 `分区可能` 分量解锁**（extenum 扩展，§5.4 规则）：`Partition(groups)` / `Heal` / `RouterCrash` / `SessionDrop` / `LateJoin`。仅当协议向量该位为真才接入这组词汇与编排器——EtherCAT 该位为假，不解锁。其中 Partition 是**跨链路相关故障**，单个 FaultNic 装饰器表达不了。落点：场景层**故障编排器**（按 seed 调度跨多个 Medium 实例的相关故障脚本）+ SwitchedFabricMedium 新增**分组隔离原语**（按端口组丢弃跨组帧）。内核语义不动——此即 §7 的 K1。

---

## 3. 包络矩阵与 Oracle 矩阵

### 3.1 R3 包络矩阵（每协议一列，各有成熟理论）

| 协议 | 包络理论 | 关键文献 | spec 谓词形态 |
|---|---|---|---|
| EtherCAT 段 | 闭式算术：帧长/速率 + Σ转发 + Σ线缆 | v2 §7 | `t_frame ≤ bound(topology)` |
| PROFINET RT | Network calculus（到达/服务曲线）；IRT=离线调度验证 | Le Boudec–Thiran；Bouillard et al.；Hanzálek–Burget–Šůcha (IEEE TII 2010, IRT 调度) | `delay ≤ NC_bound(arrival, service)` |
| CANopen | **非抢占固定优先级响应时间分析** | Tindell–Burns–Wellings 1995 → **Davis–Burns–Bril–Lukkien 2007（Refuted, revisited and revised, RTS 35(3)）** | `R_m ≤ D_m`（含最坏位填充） |
| zenoh（`有界延迟=否`） | **随机包络 + liveness 义务**：负载剖面下分位延迟；分区愈合后有界收敛、可靠通道最终交付；**不主张最坏界** | Lamport 1978；Kulkarni et al. 2014（HLC）；zenoh 协议文档 | `P99(delay) ≤ env(load) ∧ ◇converge(heal)` |
| Modbus RTU | 闭式 + 静默定界 | — | `t3.5 裕量 > δ`（§6.2 义务） |
| 主站 CPU（横切） | 响应时间分析 + WCET | Joseph–Pandya；Audsley；Wilhelm（v2） | `R_task ≤ T_cycle` |

Davis et al. 2007 兼任 v2 §6.3 背离分类 (b) 类（"包络本身错了"）的史实注脚：原 CAN 分析被工业界使用十二年后被证明有缺陷并修正。

（v3.2：DP 行随接入波取消移出两矩阵，TTR 理论与 Tovar–Vasques 引文降为 §8 备查；类目未删，客户需求出现时按统一模板复活。v3.3：本列填什么由协议的 `有界延迟` 分量决定——真 → 闭式/RTA/NC 最坏界；假 → 随机包络 + liveness 义务，此时文档与代码注释中**禁止出现最坏界措辞**，由 lint 看守。zenoh 因该位为假落随机界，并非因为它属于某个"域"。）

### 3.2 Oracle 矩阵（外部验证，扩列自 v2 讨论）

| 协议 | 解码 oracle | 一致性工具 | 差分参考 | 硬件 tap / T_real | 认证 |
|---|---|---|---|---|---|
| EtherCAT | Wireshark ecat/ecat_mailbox | ETG CTT（从站，桥接打虚拟器件） | SOEM / IgH / TwinCAT | Beckhoff ET2000 | ETC（德/日/中/北美） |
| PROFINET | Wireshark pn-rt/pn-io | PI **ART tester** + Netload 鲁棒性测试（可先在 Fabric 介质内复刻再对标真测）+ GSDML checker | p-net | Procentec ProfiShark | **PI 强制认证** |
| CANopen | Wireshark + candump | CiA 一致性测试（CiA 310 计划） | **CANopenNode**；python-canopen | Kvaser/PEAK 硬时戳；**SocketCAN vcan = 零成本虚拟介质桥** | CiA |
| zenoh | **zenoh-dissector**（官方 Rust 版 Wireshark 插件，复用 zenoh 源码 codec、随协议版本同步；钉 Wireshark 库版本、混合压缩抓包不支持） | 互通差分：moonzenoh ↔ zenohd / zenoh-pico（×{TCP,UDP,serial}） | 官方 Rust 实现 + zenoh-pico | 标准以太网 tap（pcapng 直入） | **无认证体（如实声明）** |
| Modbus | Wireshark mbtcp/modbus | — | libmodbus | — | — |

### 3.3 随机包络的实验语法（v3.5 新增）

凡能力向量含 `有界延迟=否` 的协议（典型为 zenoh TCP/UDP），不得写最坏界；但随机包络也不能只是一组散点图。v3.5 把随机包络固定为三件东西：**负载剖面、故障场景语法、统计口径**。

```
LoadProfile ::= {
  endpoints: Int,
  routers: Int,
  links: LinkSpec[],
  payload: Distribution(bytes),
  publish_rate: Distribution(hz),
  fanout: Distribution(subscribers),
  reliability: reliable | best_effort | mixed,
  priority_mix: Map[Priority, Ratio],
  session_churn: JoinLeaveRate,
  seed: UInt64
}

FaultScenario ::= NoFault
                | Partition(groups, start, duration)
                | Heal(time)
                | RouterCrash(router, start, duration)
                | SessionDrop(peer, start, duration)
                | LateJoin(peer, time)
                | BurstLoss(link, start, duration, p)
```

随机包络谓词统一写成：

```text
Quantile(delay(object_view), q, load_profile, scenario) ≤ env_q
  with confidence ≥ α over seed_set S

HealConvergence(scenario) ≤ C
ReliableEventuallyDelivered(session, after_heal_window) = true
CausalityViolationCount(HLC_trace) = 0
```

建议默认报告口径：`P50 / P95 / P99 / P99.9` 延迟、heal 后收敛时间、最终交付率、乱序率、重复率、drop 率、trace conformance 失败率；真实后端再额外记录 CPU/memory/network。`env_q` 的含义必须带 load profile 与 scenario 名称，不允许脱离实验条件说“zenoh 延迟上界”。

这使 zenoh 的论文叙事从“测了几个场景”收敛为：

```
在给定负载剖面与分区脚本下，逻辑符合性由 Protocol/Object monitor 保证；
性能由分位包络给出；分区愈合后的 liveness 由收敛谓词给出。
```

---

## 4. 协议接入清单（正式化）★

每接入一个协议 P，必须交付**六件套**；任何一件缺验收即不算接入完成。v3.5 的变化是：对象级通信语义从 profile/Π/spec 中抽出，成为清单③的独立工件。**一套模板覆盖整条谱**——每件的具体形态由 P 的能力向量（§1.1）决定，现场总线只是向量取“严格”端的特例。

**① Medium（MAC 语义）/ 传输绑定**
- 内容：介质实现 + §2.2 故障语义解释表（无空格）+ lookahead 声明（该介质的最小传播延迟，供 PDES 分段推进）。**叠加协议**（运行于既有传输之上者，如 zenoh）：此件退化为传输绑定声明（§2.3，故障语义继承所绑介质），不新增介质类。
- 验收：S0 三件套在该介质（组合）上**原样重跑**——同 seed 双跑字节级一致；RNG 步数对齐自检；quickcheck 线性化合法性（因果/链路 FIFO/程序序三不变量）。`分区可能=真` 者额外：partition/heal 脚本凭 seed 完美复放。
- 工具：`lockwire/sim` 内核测试夹具 + K1 故障编排器（按 `分区可能` 分量解锁）。

**② 器件/节点模型**
- 内容：至少一个参考模型 + 描述文件 ingest（编译期器件/夹具 → pre-build codegen；操作员配置 → 运行时解析，§5.5）。**`单 initiator=否` 者**：模型为 peer/router 行为体（如 moonzenoh 本体——会话建立、可靠+BE 通道、分片，**钉协议版本**）；**含 FFI 黑盒者**：纯 MoonBit 实现 ‖ FFI 双轨，两轨互为 oracle（§5.1 铁律）。
- 验收：(a) 与一台**经认证的真实设备/对端**做粒度 E2-replay（录真实响应灌给模型逐帧比对）；(b) 官方一致性工具打虚拟器件（CTT / ART / CiA 适用子集——物理层项除外）；无官方一致性体者（如 zenoh）以互通差分替代（moonzenoh ↔ zenohd/zenoh-pico ×{TCP,UDP,serial}）。
- 工具：oracle/ctt-bridge 或 diff_zenohd + RecordingNic。

**③ Object Contract / Binding（v3.5 新增）**
- 内容：为该协议至少登记一组对象契约：Signal / Command / Query / Event / Lifecycle；每个对象必须声明 schema、timing/freshness、reliability、safety、binding。现场协议给出 PDO/SDO/register/state-machine 绑定；key-space 协议给出 key expression、queryable、pub/sub view、mirror 策略。派生 view 必须指向 source object，不能复制出第二个“真源”。
- 绑定合法性：`spec/contract_lint` 读取对象契约与协议能力向量。若对象要求 hard deadline、bounded freshness、absolute time branch 或 physical clock，则绑定路径必须满足相应能力；否则 lint 失败。`有界延迟=否` 的协议可声明 soft command、diagnostic query、telemetry mirror，但不得单独声明 hard realtime sink。
- 验收：(a) 至少一个端到端对象例：`axis.actual_position`、`axis.target_position`、`axis.statusword`、`axis.lifecycle`；(b) 同一对象在两个协议上复用语义，绑定不同但 contract 不分叉（例如 CiA 402 在 CoE 与 CANopen 上共享）；(c) runtime monitor 能从 trace 中检查 `max_age`、deadline、authority、range、timeout_action；(d) zenoh mirror 场景能证明本地周期不被 mirror 发布扰动，扰动计入 κ。
- 工具：`isocontract` typed builder / YAML ingest + `contract_lint` + ObjectMonitor。

**④ 包络实例化**
- 内容：§3.1 矩阵加一行；**包络类型由 `有界延迟` 分量决定**——真 → 闭式/RTA/NC 最坏界；假 → 随机包络（§3.3 负载剖面 + 场景语法 + 置信口径）+ liveness 义务（`◇converge(heal)`、可靠通道最终交付）。`.mbtp` 谓词与运行时 monitor **双轨**（§5.6）。
- 验收：(a) sim 实测 ⊆ 包络；(b) 最坏界者**复现一例文献基准**（CAN→Davis 算例、PROFINET→Hanzálek 调度例、EtherCAT→Cena 路线）；随机界者必须给出 load profile、seed set、quantile、confidence，且分区愈合后以参考时钟计有界收敛；文档/注释**零最坏界措辞**（lint 看守）。
- 工具：spec 谓词 + chart 化回归 + `env_report`。

**⑤ Oracle 绑定**
- 内容：§3.2 矩阵加一行：解码 oracle（强制——所有产生的帧经 pcapng 喂 Wireshark dissector）+ 差分参考对象 + 硬件 tap 选型。
- 验收：(a) ≥10⁴ 帧零解析错误；(b) 差分运行零分歧，或全部分歧被三分类归类（模型缺陷/包络错误/对方 bug——是的，差分会抓到 SOEM/CANopenNode 的 bug，归类要诚实）。

**⑥ Profile / 编舞 / Protocol Contract**
- 内容：控制面编舞（moonchor 库级动态 EPP——同一份编舞函数以 Backend 注入运行，**四后端** SimBackend / BusBackend / ObserverBackend / **ZenohBackend**，§5.5）+ MPST-style Protocol AST（global protocol / local projection / monitor）+ Π 实现映射（总线事件 → 角色动作的一对多映射；来源为运行时解析的 ENI/配置）+ 驱动类协议接入 profile 层（CiA 402 / PROFIdrive）。`单 initiator=否` 的 key 空间协议：ZenohBackend 把 comm/broadcast 映射到 key 空间 put/sub，`od/<index>/<sub>` 映射约定（rmw_zenoh 为先例）。**混合向量编舞**：一份编舞可组合 BusBackend + ZenohBackend（部分角色在总线内、部分在远端）。
- 验收：(a) Protocol AST 投影为每角色 LocalProtocol，无 orphan receive / mixed choice / 非法 recursion；(b) moonchor 控制流程与 Protocol AST 共享 `protocol_id` 并由测试断言关键 label 对齐；(c) ObserverBackend 对照录制迹逐角色 conformance 通过；(d) 数据面热路径（编舞外手写循环）其迹同样过 ObserverBackend；(e) profile 复用测试（同一 CiA 402 编舞在 CoE 与 CANopen 两条 BusBackend 上跑同一套向量）通过；(f) 混合编舞遵守“`时钟同步保证`≠物理钟者禁跨节点绝对时间分支”规则（§1.1，spec lint）。

工程实现把清单⑥拆成三个可审计、不可互相冒充的组合面，并只用稳定 `provider_id` 关联：

1. **implementation selection**：最终入口通过 `overrides`/静态依赖选择实际代码实现，属于构建轴。
2. **embedded manifest bundle catalog**：provider-owned companion 包导出 immutable text asset，最终入口在运行前显式登记；active project revision 以 `provider_slot_id → provider_id` 与 `manifest_id` exact 选择，得到只包含本工程所需 entry 的 registry。
3. **runner assignments**：把已编译的 project/session/task 分派给具体 runtime producer，属于后续 runtime composition；它不由 manifest asset 暗示，也不属于 E17。

`ProviderSlot` 只保存工程内 slot id 与 `provider_id`；`ProtocolAdapterBinding` 保存 application/protocol asset/provider slot/manifest/trace source/declared digest，不重复 `provider_id`，也不保存包路径、动态库路径或 live 状态。`RunProfilePlan` 由 project revision、runtime profiles、tasks 和 bindings 编译，是 runner 的 revision-bound 输入视图；project document 仍是唯一持久声明真源。`count_slaves` 一类动作是 commissioning action，不是 `RunProfilePlan` 或通用 runtime runner assignment。

**横切验收（每个 P 都要过）**
1. **能力审计**：`tools/capaudit` 对该协议全部包的 import 白名单通过（§5.3）——协议包不得 import 任何 OS 能力。
2. **跨后端确定性差分**：同 seed 在 native 与 wasm 后端产生逐字节相同 trace（§5.3 / v2 §6.5 的执行手段）。
3. **矩阵登记**：§3.1、§3.2 各加一行；对象契约目录加一组示例对象；协议 AST 目录加一个可投影 session。
4. **覆盖率底线**：swarm 战役下 `moon coverage` 不低于既有协议基线。
5. **契约突变测试**：故意注入过期命令、越权 command、乱序 Ack、分区期间可靠通道断言，monitor 必须击杀。

---

## 5. MoonBit 落地设计 ★★

### 5.1 机制映射总表

| 架构概念 | MoonBit 现有机制 | 备注 |
|---|---|---|
| Reactor / 介质后端的世界选择 | **virtual package**（`implement` / `overrides`） | 编译期接缝，零运行时开销 |
| FaultNic/RecordingNic/ReplayNic 叠加 | **trait object `&Medium`** 装饰器 | 运行期接缝，swarm 按场景组合 |
| 能力纪律（无 libc 拦截可用） | **per-package 显式 import 白名单** + 审计脚本 | MoonBit 的 deny-by-default 导入是真优势 |
| 不变量封装（spec keystone） | abstract type（`pub` 非 `(all)`）+ 私有构造子 | 非法状态不可表示，模块边界即证明边界 |
| Object Contract DSL / registry（v3.5） | typed builder + 普通数据表 + 可选 YAML/JSON ingest | Signal/Command/Query/Event/Lifecycle 的 schema、timing、safety、binding 统一登记 |
| MPST-style Protocol AST（v3.5） | 封闭 `enum`/record AST + projection 函数 + monitor builder | 显式 global protocol 工件；不从 moonchor 反编译全集 |
| Contract lint（v3.5） | CLI + `.mbtp`/runtime monitor 双轨 | 检查对象绑定能力、绝对时间分支、deadline、authority、mixed choice |
| ESM / CiA 402 typestate | 幽灵类型参数 / 分立包装类型 | 无 GADT，够用 |
| 故障/错误分类税 | `suberror` 层级 + `raise` 检查传播 | MediumFault ⊥ ProtocolError ⊥ SpecViolation |
| 零拷贝 framing | `Bytes` / `@bytes.View` | 解析不复制 |
| 确定性 PRNG | 自研 splitmix64（纯整型） | 不依赖任何平台熵 |
| 事件队列 | core `priority_queue` 包装 + seeded tiebreak | §4.2(v2) 合法随机线性化 |
| 设备描述 ingest | 二分：操作员配置（ENI）→ **运行时解析**；编译期器件/夹具（EDS/ESI/GSDML）→ **`pre-build`** codegen | v3.1 修正：Class A 主站运行时装载 ENI |
| Π 投影 | 角色级协议 = Protocol AST / moonchor 双工件；帧↔动作实现映射 = 运行时数据表 + 通用解释器 | 表可 diff、可交叉校验；AST 负责投影，moonchor 负责执行 |
| 编舞 | moonchor：**库级动态 EPP（EPP-as-DI）**，`run_choreo(backend, choreo, role)` | 零 codegen；四后端 Sim/Bus/Observer/**Zenoh**；v3.5 起要求与 Protocol AST 以 `protocol_id` 对齐 |
| FFI 黑盒协议双轨 | 纯 MoonBit 子集（入 DST/wasm）‖ 第三方 FFI（生产，边界外）；如 moonzenoh ‖ zenoh-pico | 两轨互通差分即 oracle（v3.2；触发条件：协议依赖 FFI 黑盒，非"域"） |
| 插件词汇表 | **`extenum`**：跨包 `+=` 扩展、匹配带 `@pkg.C`、通配符强制 | 开放词汇表用；协议状态空间禁用（§5.4） |
| 形式谓词 | `.mbtp` + `moon prove`（实验性）/ 运行时 monitor **双轨** | monitor 即 ObserverBackend（§5.5） |
| 黄金迹 / Verdict | `inspect` 快照 + `moon test --update` | MoonECAT 的 Monitor/Verdict 模式直接升级 |
| 属性测试 | `moonbitlang/quickcheck`（Arbitrary） | 线性化合法性、帧 roundtrip |
| 覆盖率元指标 | `moon coverage` | swarm 战役质量监控 |
| 跨后端差分 | `moon test --target native,wasm` | §6.5 算术纪律的 CI 执行点 |
| 浏览器交互演示 | wasm-gc 后端 + Rabbita 前端 | sim.tigerbeetle.com 路线 |
| 真机运行时 | native 后端 + reactor_threadx | 既有 moonbitlang/async→ThreadX 移植分析 |
| FFI 桥（raw NIC / vcan / zenoh-pico） | native `extern "C"`，target 后缀文件隔离 | wasm 侧自动空桩 |

### 5.2 两级注入接缝

**判断**：世界选择（sim vs Linux vs ThreadX）是构建轴——你永远不会把 SimReactor 和真 NIC 混在一个二进制里；装饰器组合是运行轴——swarm 每个场景的 FaultPlan 不同。所以：**编译期 virtual package 选世界，运行期 trait object 叠装饰器**。

```moonbit
// lockwire/reactor/moon.pkg —— 虚拟包，接口由 pkg.mbti 声明
options(
  "virtual": { "has-default": false },
)

// lockwire/reactor_sim/moon.pkg —— PDES 内核在此实现接口
options(
  "implement": "mokomoking2501/lockwire/reactor",
)

// 固件主包 / DST 主包：同一份协议代码，只改 overrides
import {
  "mokomoking2501/lockwire/reactor",
  "mokomoking2501/moonecat/protocol",
}

options(
  "is-main": true,
  "overrides": [ "mokomoking2501/lockwire/reactor_threadx" ], // DST 包写 reactor_sim
)
```

当前工具链验证出的插件边界（K2）：`implement` 包不能被普通包直接 `import`，只能由最终入口或测试入口通过 `overrides` 选择；`overrides` 不从被依赖包自动继承。因此外部协议资产要拆两层：**provider implementation 包**负责实现 virtual slot，**companion vocabulary/evidence 包**作为普通包暴露可 import 的 `extenum` 扩展、artifact helper、evidence helper。这样核心包不反向依赖外部资产，入口包又能显式选择真实/仿真/插件世界。

E17 将 companion manifest 固化为上述第二组合面：provider-neutral descriptor 只携带 `asset_id`、`provider_id`、`manifest_id`、declared digest、embedded UTF-8 text 与 source package/symbol；final backend composition 显式构造 immutable bounded catalog。catalog 与未来 runner assignments 只允许在运行前随新 composition generation 替换，active session 期间不热切换。preview/activate、runner、report 与 artifact 必须同时钉住 project document digest、positive `workbench_composition_generation`、catalog digest 和 per-project resolution digest；任何 generation 或 digest 漂移都在 activation/恢复前 fail closed。

```moonbit
// 示意（非完整语法）。Medium 为 pub(open) trait，方法单态（trait object 约束）。
pub(open) trait Medium {
  send(Self, Bytes) -> Unit raise MediumFault
  recv(Self) -> Bytes raise MediumFault      // 挂起经 reactor，不直接碰 OS
  mtu(Self) -> Int
}

pub struct FaultNic { inner : &Medium, rng : @rng.SplitMix, plan : FaultPlan }
pub impl Medium for FaultNic with send(self, frame) {
  match self.plan.draw(self.rng) {
    Pass       => self.inner.send(frame)
    Drop       => ()                              // 以太网语义
    Corrupt    => self.inner.send(flip_bits(frame, self.rng))
    // ArbitratedBusMedium 收到损坏帧后自行展开：错误帧广播 + 重传 + TEC++
    ClockSkew(p) => raise_clock_perturbation(p)   // 转交时钟域
  }
}
```

孤儿规则核对：第三方介质包定义**自己的类型**、实现 **lockwire 的 trait**——类型属本包，符合"类型所在包或 trait 所在包方可写 impl"的一致性规则，插件式介质生态成立。

与 moonbitlang/async 的关系（v3.1）：reactor_epoll 可**在 async 之上实现**——`raw_fd` 包允许把任意文件描述符（raw socket NIC）挂进其事件循环，signal 支持顺带覆盖进程级取消清理；async 自述内部可能用 OS 线程执行部分 IO，这点非确定性只存在于 real 模式。reactor_sim 是自带的确定性执行器，**完全不经过 async 的事件循环**；北向服务（serve、zenoh 桥）在确定性边界之外，自由使用 async。

### 5.3 确定性纪律的工程化

v2 §4.1 的能力纪律在 MoonBit 上有一个干净的执行点：**包导入是显式白名单**，没有 Rust 那种到处可及的 ambient std。规则：

- 仅 `reactor_epoll` / `reactor_threadx` / `lockwire-media/raw` / `lockwire-media/vcan` 四个包允许出现 OS 能力（FFI、时间、socket）。
- `tools/capaudit` 遍历构建图断言：协议包、介质模型包、profile 包的 import 闭包不含上述四包之外的任何能力源。CI 强制。
- 容器纪律：固定使用迭代序确定的容器（插入序 Map / 排序遍历）；禁止任何按地址/哈希随机化迭代的结构进入协议路径。
- Companion catalog 纪律：最多 64 个 embedded asset，单 asset 最多 64 KiB UTF-8，总量最多 1 MiB；catalog/resource/digest 与声明顺序无关，并对输入/输出 defensive copy。所有 descriptor、duplicate identity/source 与 raw bounds 先检查；任一 catalog/bound 失败时 text 不进入 parser，catalog 合法后也只有 exact `provider_id + manifest_id` 选中的 text 才 decode；未选合法 entry 不影响 activation。
- Resolver 纪律：同一 identity 出现两次即 ambiguous，即使内容相同也不回退；selected content 的 provider/manifest identity、declared digest 与 canonical decoded content 必须一致。一个 asset 可服务多个 binding 并只解析一次，但每个 binding 必须唯一选择、每个 decoded mapping 必须恰好消费；issues 全部计数、按稳定次序最多保留 128 条并公开 dropped count。
- Digest 纪律：catalog digest 覆盖全部 asset，resolution digest 覆盖 selection 与 per-revision registry，均使用当前确定性 `SimDigest` 作为内容等同性标识；它们不等同于签名、来源认证或 live/runtime verification，composition generation 也不进入内容 digest。
- 经验兜底：S0 的同 seed 双跑 + RNG 步数对齐自检（FoundationDB 式）常驻 CI。
- **跨后端差分当 §6.5 的执行手段**：`moon test --target native,wasm` 同 seed 必须产出逐字节相同 trace——任何后端语义泄漏（浮点、溢出、库差异）在此现形。控制路径定点化；协议路径天然整数域。

### 5.4 类型层

```moonbit
// 示意。abstract type：构造子私有，不变量在模块边界一次性证明。
// spec 包对外只给冒烟不出非法值的构造函数。
pub struct WkcExpectation { ... }            // pub 非 (all)：外部不可拆装

// typestate：幽灵参数承载 ESM / CiA 402 状态，非法迁移编译期拒绝。
pub struct Drive[S] { od : OdHandle }
pub struct SwitchedOn {}
pub struct OperationEnabled {}
pub fn enable_operation(d : Drive[SwitchedOn])
  -> Drive[OperationEnabled] raise Cia402Fault { ... }

// 错误分类税：介质故障 ⊥ 协议错误 ⊥ 规格违背，raise 链路全程显式。
pub suberror MediumFault  { LinkDown; RxTimeout(Int64) }
pub suberror ProtocolError { WkcMismatch(expect~ : Int, got~ : Int); StateRefused }
pub suberror SpecViolation { EnvelopeExceeded(component~ : String); BranchMarginTooSmall }
```

CiA 402 状态机用幽灵参数写**一次**，CoE 与 CANopen 两条传输共用同一份——profile 层复用的类型学落点。

**extenum：开放词汇表 / 封闭状态空间二分（v3.1）**

`extenum`（v0.9.2）允许跨包扩展构造子——插件包写 `pub(all) extenum @lockwire.FaultKind += { BusOff }`，扩展 constructor 属于扩展包命名空间，且**穷尽性检查强制通配符**。当前工具链下 extensible enum 不能 `derive(Debug/Eq)`，这进一步说明它只适合作开放词汇表。最后一条直接划出适用边界：

- **用 extenum**：天然需要"未知者跳过"语义的插件面。`TraceEvent`（与 pcapng 自定义块的 skip-unknown 规则同构——工具遇到不认识的事件应跳过而非崩溃）、`FaultKind`（CAN 包 `+=` ErrorFrame/BusOff/ArbitrationLoss，DP 包 `+=` TokenLost）、诊断与统计词汇。核心代码的通配符兜底在这里是**正确语义**而非妥协。
- **禁用 extenum**：协议状态空间——ESM、CiA 402、NMT、CAN 错误禁闭。这些地方穷尽性检查是承重的，漏一个状态分支必须是编译错误；封闭 `enum` + typestate 不动。

注脚两条：`suberror` 本就是 Error 上的开放层级，extenum 是它的一般化（v0.9.2 起 `suberror Err Payload` 旧语法弃用，统一类 enum 声明——本节示意已是新形）；同版的 **`declare`** 关键字（声明待实现元素，缺实现仅告警）恰好接住 §4 清单：新协议包以 declare 骨架起步，六件套即 declare 集合，编译告警就是进度清单。

### 5.5 元编程三分法：编舞 · 运行时解析 · codegen（v3.1 重写）

v3 把四条生成线全部塞进 pre-build 是双重错置。按"这是谁的知识、何时可得"三分：

**(a) 协议结构 → moonchor，零 codegen。** moonchor 是库级动态 EPP（HasChor/ChoRus 谱系）：角色是实现 `Location` trait 的类型，编舞是 `(ChoreoContext) -> T` 的普通 async 函数（`ctx.locally / ctx.comm / ctx.broadcast`，Located 值 + Unwrapper），`run_choreo(backend, choreo, role)` 让每个端点以**同一份函数 + 各自角色**运行——投影是 Backend 注入下的运行时解释（EPP-as-DI），不存在生成步骤；`broadcast` 返回非 Located 普通值，分支共识直接用宿主语言 if/while 表达。Backend 是官方扩展点（local backend 既有，路线图承诺更多后端），本架构供四个：

```
SimBackend       comm/broadcast 落到 VirtualBus + 虚拟时间（DST 战役）
BusBackend(P)    落到协议 P 的真实原语——comm(master, slave_i, pdo) 经
                 Π 实现映射译成 datagram / COB-ID / AR 写（每协议一份）
ObserverBackend  不通信：消费一条录制迹（pcapng），把每个 comm/broadcast
                 期望与迹中事件比对 → conformance monitor 免费派生
ZenohBackend     落到 key 空间 put/sub——远端角色编舞；可与 BusBackend
                 组合成混合向量编舞（v3.5，§4 ⑥）
```

清单⑥的监视器从此不是“生成出来的魔法”——v3.5 起 Concord 保留两份显式工件：**Protocol AST** 与 **moonchor 编舞函数**。Protocol AST 是规格侧对象，负责 global protocol、projection、local monitor、lint；moonchor 是执行侧对象，负责把同一控制流程跑在 SimBackend / BusBackend / ObserverBackend / ZenohBackend 上。两者通过 `protocol_id + label set + object contract reference` 对齐，测试必须证明关键 label 与 payload schema 一致。

诚实边界三条：① 库级 CP **没有独立的全局类型对象**（全局类型隐含在宿主代码里），所以不能幻想从编舞“反编译”出全集；v3.5 的答案是显式 Protocol AST。② **动态解释每次 comm 有开销**——编舞承载控制面（SDO 序列、ESM/402 迁移、authority、fault recovery、profile 流程），数据面热循环（周期 PDO）保持手写，其迹照样过 ObserverBackend，分工线由 κ 预算划定。③ MPST-style AST 不直接表达 PDO 周期实时性；PDO 的 freshness、cycle、WKC、DC 义务落在 Object Contract + 包络谓词 + E2 关系中。moonchor 及其依赖（channel 包）须整体过 capaudit 并改挂 Reactor，方可入确定性核。

**(b) 操作员知识 → 运行时解析。** ENI 是组态工具在**部署时**给出的——Class A 主站本就必须运行时装载任意 ENI，v3 把它放进 pre-build 是错置（修正）。同理在线扫描结果、动态拓扑。落点：`fieldbus-core/eni` 等运行时解析器（XML 子集自写或选社区包，过 capaudit）。

这里必须与 provider companion manifest 分开：manifest 是随 composition 出货、由 final backend 在运行前登记的 bounded embedded asset，不是工程上传文件或任意路径。project preview 只按 exact binding 选择并 decode 所需 asset；production composition 当前只登记 CIA402 asset，双 provider/catalog 只作为离线测试夹具。manifest resolution 证明声明一致性，不证明 provider 已连接、runtime 已验证、NIC 已打开、capture/timing/device evidence 已取得。

**(c) 编译期厂商知识 → pre-build codegen（范围收窄至此）：**

```jsonc
// mooncanopen/od/moon.pkg.json
{ "pre-build": [ {
    "input":  "device.eds",
    "output": "gen_od.mbt",
    "command": "moon run ../../tools/eds_gen -- -i $input -o $output" } ] }
```

生成线收窄为：随固件出货的特定器件 OD（EDS/DCF → `.mbt` 表）、测试夹具从站（ESI → 夹具配置）、GSDML 派生模块表。生成物坚持"数据表而非逻辑"——表可 diff、可由第二实现交叉生成。**ENI 从生成线中移除**：帧↔动作的 Π 实现映射改由 `fieldbus-core/eni` 运行时解析装载（见 (b)），通用解释器逻辑仍只写一次。MoonBit 无表达式级宏（xduce/peek 探索的结论）这一约束，至此只压在 (c) 这一小块上。

### 5.6 测试设施映射

- **内核不变量**：包内 `test` 块（白盒）；线性化合法性、lookahead 正确性走 quickcheck（`Arbitrary` 生成同刻事件批 + seed，断言因果/FIFO/程序序三不变量）。
- **黄金迹**：`inspect` 快照承载 Verdict——`run_sim(seed=42, scenario=boot_3_slaves).digest()` 对快照,`moon test --update` 维护。MoonECAT 既有 Monitor/Verdict 模式平移。
- **谓词双轨**：`.mbtp` + `moon prove`（实验性,ESM 骨架已验证可跑）负责能证的；同一谓词**必须**同时落一份运行时 monitor（conform 监视器复用），prove 不成熟不阻塞工程。
- **覆盖率**：`moon coverage` 接 swarm 战役,作元指标与变异测试（往协议里种已知 bug,要求战役击杀）配套。
- **CI 矩阵**：`moon test --target native,wasm` × {seed 池} × {介质}。

### 5.7 trace 格式 = pcapng（决策）

`lockwire/trace` 主格式定为 **pcapng**（ns 时戳 + 自定义块存 VTime/时钟域侧车数据）：RecordingNic 写 pcapng,ReplayNic 读 pcapng。一举三得——Wireshark dissector 自动成为全协议解码 oracle（清单④的强制项零成本）;真机 tap（ET2000/ProfiShark/candump）的输出天然同构,E2-replay 的 T_real ingest 不需要格式转换;生态工具(tshark 过滤、mergecap)白拿。自有二进制格式仅作 VTime 精度侧车,不另立门户。

### 5.8 后端矩阵与 FFI 边界

| 后端 | 角色 | 限制 |
|---|---|---|
| native (Linux) | 开发主战场:DST 战役、差分、oracle 桥 | C FFI 在此:raw NIC、vcan、zenoh-pico |
| native (ThreadX) | 真机固件:reactor_threadx + RealMedium;北向 zenoh-pico FFI(官方有 ThreadX/STM32 集成路径) | κ 标定数据来源(PMU/mcycle);zenoh 任务低优先级,北向干扰入 κ 记账 |
| wasm-gc | 浏览器交互模拟器(Rabbita 前端),教学/竞赛展示 | 无 C FFI→桥接包以 target 后缀文件给空桩;纯 sim 不受影响 |
| js | 工具脚本(可选) | 不进确定性差分基线 |

浏览器模拟器值得单列:SegmentInterpreter + 时钟域 + FaultNic 全部纯 MoonBit、零 FFI,wasm 直出——"sim.moonecat" 是 OSC2026 叙事里最直观的交付物,且与 native 的逐字节差分本身就是 §5.3 的常驻测试。

### 5.9 MoonBit 现阶段做不到的事（诚实清单）

- **无表达式级宏** → 协议结构走 moonchor 库级 EPP，残余 codegen 收窄到编译期厂商数据（§5.5）；接受啰嗦换可审计。
- **无 HKT** → transducer 级抽象受限（xduce 教训），介质/装饰器 API 保持一阶。
- **trait object 无泛型方法** → Medium 接口单态化为 `Bytes` 进出，类型化帧在 FramingDiscipline 层恢复。
- **extenum 穷尽性强制通配符** → 只用于开放词汇表，协议状态空间禁用（§5.4）。
- **moonchor 无静态全局类型工件、动态解释有开销** → spec 谓词自备协议 AST；控制面编舞/数据面手写的分工由 κ 划线（§5.5）。
- **`moon prove` 实验性** → 谓词双轨（§5.6），证明是加分项不是依赖项。
- **语言无共享内存线程** → 对 DST 是**结构性优势**（不存在可泄漏的抢占非确定性）;代价是真机多核(R52 双核)并行要走进程级分割 + 消息传递,不走线程。
- **wasm 无 C FFI** → oracle 桥/真介质 native-only,以 target 后缀文件隔离,接口不分叉。

---

## 6. 包布局（六层 mooncake 树，v3.5）

```
mokomoking2501/lockwire            vtime · rng(splitmix64) · trace(pcapng) ·
                          reactor(virtual) · reactor_sim · reactor_epoll ·
                          reactor_threadx · medium(trait+装饰器) · sim(PDES)
mokomoking2501/lockwire-media      p2p · segment_ecat · fabric · can · token_dp ·
                          raw(native) · vcan(native)
mokomoking2501/isocontract         object_contract · schema · timing · freshness ·
                          authority · validity · binding_ast · contract_lint ·
                          object_monitor
mokomoking2501/concord             protocol_ast(MPST-style) · projection · local_protocol ·
                          monitor_builder · moonchor_backends(Sim/Bus/Observer/Zenoh) ·
                          protocol_lint
mokomoking2501/fieldbus-core       od · framing · eni(运行时解析) · binding_primitives ·
                          profile_cia402 · profile_profidrive
mokomoking2501/moonecat            spec · protocol · mailbox · dc · esc(器件模型) ·
                          object_bindings · cmd · serve
mokomoking2501/mooncanopen         cia301 · nmt · sdo · pdo · emcy · esc 模型 · eds 表 ·
                          object_bindings
mokomoking2501/moonpnio            rt · ar · 器件模型 · gsdml 表 · object_bindings
mokomoking2501/moonmodbus          tcp · rtu(t3.5 framing) · object_bindings
mokomoking2501/moonzenoh           session · pubsub · reliability · frag ·
                          zenoh_backend · keymap(object mirror/queryable) ·
                          object_bindings
mokomoking2501/oracle              ctt_bridge · diff_soem · diff_canopennode ·
                          diff_zenohd(互通矩阵) ·
                          conform_monitor(TRON 风格,消费 spec/contract 谓词)
mokomoking2501/tools               esi_gen · gsdml_gen · eds_gen(编译期器件/夹具) ·
                          capaudit · env_report · tracecheck
```

依赖方向自上而下单调。`isocontract` 不依赖具体协议包；具体协议只提供 `object_bindings`。`concord` 可引用 `isocontract` 的 schema 与 object id，但不引用协议实现；Protocol AST 投影生成的是 monitor/local protocol，不生成热路径代码。`spec` 与各协议包同层互引谓词但不引实现。OSC2026 的 ~8 包计划可保持 lockwire / lockwire-media / fieldbus-core 三层切片；v3.5 额外把 `isocontract` 与 `concord` 作为论文叙事中的“形式化接口层”单列。

---

## 7. 接入次序与路线图合并

接入波次（每波 = 跑一遍 §4 六件套）。v3.5 的关键变化是先做 **W−1 Contract Kernel**，再做总线扩展；否则 Object Contract 与 Protocol AST 会在 CANopen/zenoh 接入时被动补洞。

- **W−1（新增，架构前置）：Contract Kernel。** 交付 `isocontract` 与 `concord/protocol_ast` 的最小闭环：Object Contract typed builder、YAML/JSON ingest、binding AST、contract_lint、ObjectMonitor；MPST-style Protocol AST、local projection、ProtocolMonitor、ObserverBackend 对接；示例对象固定为 `axis.actual_position / axis.target_position / axis.statusword / axis.lifecycle`，示例协议固定为 `AxisAuthority`。验收：同一 trace 同时过 ObjectMonitor 与 ProtocolMonitor；故意注入越权 command、过期 command、乱序 Ack、fault 后继续 command，monitor 全部击杀。
- **W0（立即，零新介质风险）：CiA 402 抽取到 profile + object contract 层。** 不需要任何新介质——moonecat 的 CoE 已经实现 CiA 301 语义；把 402 状态机从 CoE 专用提升为协议无关，typestate 化（§5.4），并登记对象契约：controlword/statusword/mode/target/actual/fault。W0 的验收不只看状态机通过，还要看对象绑定 lint 通过、Protocol AST 的 enable/fault/reset 流程可投影。
- **W1：CANopen。** 理由：OD/SDO/PDO 语义从 CoE 直接复用，增量最小；vcan 提供零成本外部 oracle，candump/python-canopen/CANopenNode 全是免费差分对象；ArbitratedBusMedium 是真正的新介质类，最早检验“内核协议无关”主张；Davis 2007 包络现成；W0 的 402 对象契约立即在第二总线上复用。
- **K1 + W4′：zenoh（继续提前，但目标更清晰）。** 紧随 W1。v3.5 的 zenoh 支线不再只是“分布式 DST 演示”，而是 Object mirror + Protocol session 的综合验收：本地 EtherCAT/CANopen 周期对象镜像到 zenoh；远端 authority/session 通过 ProtocolMonitor；分区/愈合脚本验证 liveness 与随机包络；本地硬实时周期不抖，zenoh 任务干扰计入 κ。W4′ 阶段仍先用 Fabric 最小实现（延迟/丢失/乱序 + K1 分组隔离，不含背景流量发生器）；完整 Fabric 随 W5 补齐。
- **W2：Modbus（TCP + RTU）。** fieldbus-core 既定计划；RTU 的 t3.5 时间定界压测 §6.2 义务下沉，便宜但有理论价值。v3.5 要求补对象契约：register-backed Query/Command 与 event-less lifecycle 的退化模型；TCP 侧同样先用 Fabric 最小实现。
- **W5：PROFINET RT（后置）。** 工程量最重：SwitchedFabricMedium **完整版**（背景流量发生器、netload 级交叉流量）+ p-net 差分 + ART/Netload 路线对接产品认证（PI 强制）。此波同时补齐 W4′/W2 欠下的完整 Fabric 介质。IRT 视产品需要再后置。理由：重，且其主交付物（完整 Fabric）是被 zenoh/Modbus 以最小实现绕过的——把它放在确定性机制、对象契约、控制协议、分布式机制都已验证之后，风险与产出比最佳。

与 S 阶段合并：S0–S2（内核硬化，EtherCAT 为载体）期间并行 W−1；W0 可与 S2 并行；S3（真机、κ 标定、E2-replay）期间 W1 在 sim 侧推进，其 vcan oracle 不依赖 S3 硬件；{K1, W4′} 紧随 W1，全程 sim 侧、零真机依赖，可与 S3 并行；S4（包络/conform）起 W1、W4′ 进入清单③–⑥验收；W2 → W5(PROFINET，补齐完整 Fabric)殿后。关键路径上不再有 PROFINET，也不再把 zenoh 只当“桥接演示”。

---

## 8. 本版新增依据（增量,总表见 v2 §10）

**文献**
- Z. Hanzálek, P. Burget, P. Šůcha, *Profinet IO IRT Message Scheduling with Temporal Constraints*, IEEE Trans. Industrial Informatics 6(3), 2010.
- K. Tindell, A. Burns, A. Wellings, *Calculating Controller Area Network (CAN) Message Response Times*, Control Engineering Practice 3(8), 1995.
- R. I. Davis, A. Burns, R. J. Bril, J. J. Lukkien, *Controller Area Network (CAN) Schedulability Analysis: Refuted, Revisited and Revised*, Real-Time Systems 35(3), 2007.
- E. Tovar, F. Vasques, *Real-Time Fieldbus Communications Using Profibus Networks*, IEEE Trans. Industrial Electronics 46(6), 1999.（v3.2 起备查——DP 接入波取消）
- G. Shen, S. Kashiwa, L. Kuper, *HasChor: Functional Choreographic Programming for All*, ICFP 2023.（库级 CP 谱系）
- S. Kashiwa et al., *Portable, Efficient, and Practical Library-Level Choreographic Programming*, arXiv:2311.11472.（EPP-as-DI——moonchor 投影机制的理论名）
- L. Lamport, *Time, Clocks, and the Ordering of Events in a Distributed System*, CACM 21(7), 1978.（协调域因果序的根，v3.2）
- S. Kulkarni, M. Demirbas, D. Madeppa, B. Avva, M. Leone, *Logical Physical Clocks*, OPODIS 2014.（HLC——zenoh/uhlc 时戳的理论基，v3.2）
- K. Honda, N. Yoshida, M. Carbone, *Multiparty Asynchronous Session Types*, POPL 2008.（MPST 的 global/local protocol 与 projection 理论根，v3.5）
- P.-M. Deniélou, N. Yoshida, *Multiparty Session Types Meet Communicating Automata*, ESOP 2012.（MPST 与 CFSM/monitor 的桥，v3.5）
- R. Alur, D. L. Dill, *A Theory of Timed Automata*, Theoretical Computer Science 126(2), 1994.（时序状态机与实时谓词背景，v3.5）
- A. Benveniste et al., *Contracts for System Design*, Foundations and Trends in Electronic Design Automation 12(2–3), 2018.（assume-guarantee / contract-based design 背景，v3.5）

**标准 / 规范**
- IEC 61158 / 61784（现场总线族;PROFIBUS/PROFINET、EtherCAT 等 CP 收编）
- ISO 11898（CAN）;CiA 301 / 310（一致性测试计划）/ 402;CiA 1301（CANopen FD,前瞻）
- IEC 61800-7（驱动 profile 统一映射:CiA 402 与 PROFIdrive 各为 profile type 并定义到各总线的映射——profile 层的标准依据）
- PROFIdrive Profile(PI);PROFINET 认证体系(ART、Netload、GSDML)

**工具 / 实现**
- p-net、CANopenNode、python-canopen、SocketCAN/vcan、libmodbus
- Procentec ProfiShark / ProfiTrace;Vector CANoe;Kvaser/PEAK 硬时戳接口
- MoonBit:virtual package(`implement`/`overrides`)、`pre-build` 钩子、**`extenum`/`declare`(v0.9.2)**、`moon prove`(实验性)、`moon coverage`、multi-target test、moonbitlang/quickcheck、moonbitlang/async(raw_fd/signal,+ThreadX 移植分析)
- moonchor(Milky2018/moonchor;MoonBit Pearls Vol.4)——库级动态 EPP:Location trait + run_choreo + Backend 注入
- Eclipse zenoh(v3.2):会话协议(有序 BE/可靠通道、优先级、分片,链路层之上即可运行);zenoh-pico(传输:TCP/UDP/serial/WebSocket;平台含 ThreadX/Zephyr/FreeRTOS,官方 STM32+ThreadX 集成路径);zenoh-dissector(Rust 版 Wireshark 插件,复用协议 codec);uhlc(HLC 时戳);rmw_zenoh(protocol-over-zenoh 映射先例)

---

### 一句话定位（Isochronon v3.5）

**Isochronon = 能力向量驱动的多协议确定性模拟与符合性验证栈，v3.5 起显式加入对象契约与 MPST-style 控制协议。** 内核(v2)不动；**没有两个域，只有一条能力谱**——单 initiator / 有界延迟 / 全序 / 分区 / 时钟同步五分量构成的向量，标定每个协议落在谱上哪一点，E2 强度、包络类型、义务集、故障词汇全部由读分量触发。v3.5 在此之上补两层：**Object Contract** 把 Signal / Command / Query / Event / Lifecycle 的 freshness、deadline、authority、validity、binding 显式化；**Protocol Contract** 把 MPST-style global protocol / local projection / monitor 变成 Concord/spec 的静态工件，moonchor 继续负责可执行编舞。接入清单升为**六件套**：Medium、节点模型、对象契约、包络、Oracle、Profile/编舞/协议契约。路线序调整为：**W−1(Contract Kernel)** → W0(CiA 402) → W1(CANopen) → **{K1, W4′}(zenoh, Object mirror + Protocol session)** → W2(Modbus) → W5(PROFINET)。这样 Isochronon 不只是“协议桥接”或“总线仿真”，而是把现场硬实时、分布式数据空间、对象语义、控制协议正确性放进同一套可复放、可差分、可监控的研究框架。
