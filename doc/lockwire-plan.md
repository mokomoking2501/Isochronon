# Lockwire：现状梳理与「提取·泛化·补内核」计划 v1

> 定位：三层栈（Concord → moonecat/moonecat-esc → Lockwire）最底层的施工图。litmus 既定："怎么走 → Lockwire；什么意思 → 协议栈/Concord；仿哪颗芯片 → 设备模型包"。本文回答：Lockwire 从今天的 moonecat 单体里**怎么长出来**，以及它要新建什么。
>
> 体例同 clock-layer-v1：凡 v2/v3.2/clock-layer-v1/4 月耦合度评估已定的事实只引用不重开；新提的设计标【提议】；依赖外部校对的标【假设待校对】。

---

## 1. 现状盘点

### 1.1 架构侧已确立（既定，不重开）

| 既定项 | 内容 | 对 Lockwire 的约束 |
|---|---|---|
| 三层分解 + litmus | 虚拟从站三分：帧移动与时序→Lockwire（泛型 Endpoint/Node trait）；ESC 硬件行为→moonecat-esc；协议语义→moonecat/Concord | Lockwire **不得含协议语义**；设备模型只经 Endpoint trait 进来 |
| Medium + Reactor 接缝（v2 §4.1） | madsim 范式支点：协议代码 runtime-agnostic，生产/仿真构造期注入；MoonBit 走不了 libc 符号覆盖，注入是唯一解 | 接缝即 Lockwire 的公开 API 面；determinism 零成本的前提 |
| 装饰器栈 | FaultNic / RecordingNic / Medium（VirtualBus·RealMedium·ReplayNic）自由组合：取证=Recording(Real)，压测=Fault(Virtual)，回放=Replay(trace) | 三态装饰器必须对**任意** Medium 成立，不限以太网 |
| PDES 内核语义（v2 §4.2） | 虚拟真值 t 私有；同刻因果独立事件由 seeded PRNG 抽合法线性化（因果序/物理 FIFO/程序序三约束）；lookahead=环路最小传播延迟；空闲压缩、非空闲相位精确保留 | 内核的确定性契约已定型，照实现 |
| κ 接口（v2 §4.3） | `vtime.advance(κ.cost(path_id))`，零代价/WCET 预算/实测采样三模式 | 内核暴露 charge 钩子，代价模型注入 |
| 时钟（v2 §4.4 → clock-layer-v1） | 时钟域模型与七环境取数路径已由 clock 计划承接 | **Lockwire 自身不读钟**——一切时间经 lockwire/clock |
| 故障模型 | 边界故障（FaultNic：drop/reorder/dup/corrupt/latency/clock-skew）+ 代码内 buggify；safety/liveness 双模式；swarm | 故障是介质层公民 + 注入能力，两种粒度缺一不可 |
| v3.2 §2.1 介质家族 | P2P（薄）/ SegmentInterpreter（厚）/ SwitchedFabric / ArbitratedBus / TokenMultidrop（类目保留，接入波取消） | **介质是家族不是单 trait**——薄厚语义差异不可抹平 |
| v3.2 两域 + 铁律 | 确定性现场域 ∥ 分布式协调域共用 DST 内核与虚拟时间轴；铁律：zenoh 不进控制环关键路径；zenoh-pico FFI 永在确定性边界外，sim 只认 moonzenoh；网关=新测试面 | 铁律要有**包边界**承载，不能只是文档句 |
| 内核协议无关性 | 是"需反复证实的主张"：每接入新 Medium，S0 验收项（确定性自检、线性化合法性）原样重跑 | CI 形态：介质 × S0 矩阵 |
| 能力纪律（v2 #11） | 除注入的 Reactor/Medium/seeded PRNG 外不得触碰环境权威 | Lockwire 是纪律的**提供方**，自身必须先自洽 |

### 1.2 代码侧现状（事实基线：4 月耦合度评估 + 主干 ARCHITECTURE.md，2026-06-12 拉取校对）

主干现状（刚查证）：分层 CLI/Plugin → Runtime（scan/validate/run/diagnosis/monitor/verdict/topology/EoE/HIL/co-sim）→ Mailbox → Protocol Core → **hal/**；hal traits 为 `Nic`(open/send/recv/close)、`ZeroCopyNic`(acquire_tx/…/release)、`Clock`(now/sleep)、`FileAccess`、`DiagnosticSink`；类型有 `Timestamp(Int64)`、`Duration(Int64)`、`FramePool`、`FrameRef`（零拷贝值类型）、`FrameState`（Free→…→Received 生命周期）；`EcError` 17 变体；目标 ETG.1500 **Class B**。

按 6 月 litmus 对 4 月 PI/PA/PD 评估**重分拣**（这张表就是"提取"的施工清单）：

| moonecat 现有资产 | 4 月评级 | 归属 |
|---|---|---|
| hal traits：Nic/ZeroCopyNic/FramePool/FrameRef/FileAccess | L3 · PI | **lockwire/core**（Nic 以适配器形态过渡，见 §3.7） |
| hal `Clock`(now/sleep) + `Timestamp(Int64)` | L3 · PI | 由 **lockwire/clock** 升级接替——裸 Int64 正是 clock 计划点名的"类型同质"缺口的实物 |
| hal/mock：RecordingNic/ReplayNic/FaultNic/EventRecorder/EventPersistence | L4 · PI | **lockwire/trace + lockwire/fault**（4 月原话"核心可复用资产"） |
| hal/mock：VirtualBus/VirtualSlave(Template)/VirtualMailbox | L4 · **PD** | VirtualBus **冻结为回归网**，由 lockwire/sim 的 SegmentInterpreter 接替；Template/VirtualMailbox → **moonecat-esc**（既定三分） |
| hal/mock：Fuzz 骨架 / ScenarioRunner | L4 · PA | 字节级 fuzz 通道→lockwire/fault；场景引擎→lockwire/sim 战役层；ECAT 字典与脚本留协议侧（沿 4 月结论） |
| hal/native：Linux Raw/Npcap/NativeZeroCopyNic | L3 · PA | **lockwire/os**；移除 `ETH_P_ETHERCAT` 写死过滤（4 月已点名） |
| hal/mcu：McuHal/EventBridge | L1 · PI | **lockwire/hal** 骨架（ThreadX port 结论的落点） |
| EcError 17 变体 | PA | 拆分：LinkDown/SendFailed/RecvTimeout/RecvFailed/InvalidFrame（+通用兜底）→ **TransportError 入 core**；WKC/ESM/Mailbox/SDO/SII/ESI/Config 类留协议侧 |
| MasterConfig/SlaveConfig | PA | cycle_period_ns/recv_timeout_ns/max_retries 留通用骨架入 core；dc_enabled 与 Slave* 专属字段归协议侧 |
| runtime：Monitor/Verdict/Diagnostic/Topology/CyclePerf 框架 | PI/PA | 【提议】**不进 Lockwire**——它们回答"什么意思"，按 litmus 归协议框架侧（即 4 月 fieldbus-core 方向），但**消费 lockwire/trace 的事件格式**；"内核给框架、适配器给指标阈值"的 4 月风险提示原样适用 |

与 4 月路线的关系一句话：4 月 Phase 1–2（PI 抽离、trait 化）≙ 本计划 **L1 迁移轨**；4 月 fieldbus-core ≙ "什么意思"侧框架，与 Lockwire 平行推进；4 月"Modbus TCP 先行压测抽象边界"的结论由 **L4 SwitchedFabric** 承接其传输面。

**缺口清单**（盘点结论，对应"泛化"与"补内核"）：

1. **单体未拆**：Lockwire 作为包不存在，一切仍在 moonecat 仓内；
2. **内核不存在**：VirtualBus 是 EtherCAT 环的**功能仿真**（PD 级，4 月评估），不在虚拟时间轴上——合法随机线性化、κ、lookahead、确定性自检全为规划态；
3. **Nic 是以太网帧中心**：串口/CAN 装不进；Endpoint trait 未定义，虚拟从站与帧移动耦合在 hal/mock 里；
4. **故障注入是 NIC 边界单点**：buggify 不存在；时钟扰动待接 VirtualClock（clock §3.6）；
5. **trace 无域标时戳**：现 `Timestamp(Int64)` 无域概念，E2 归一化（clock §3.8）没有输入格式；
6. **两域无包边界**：moonzenoh 不存在，zenoh-pico FFI 没有隔离舱。

### 1.3 介质家族 × 真实后端矩阵（"泛化"要覆盖的面）

| 介质家族（sim 形态 v3.2 既定） | 真实后端落点 | 现状 |
|---|---|---|
| **PointToPoint**（薄）：字节/帧流 + 延迟/丢损/损坏；RTU t3.5 静默定界=时间即帧界，下沉 framing 层 | UART（termios / Win COM / MCU UART）、点对点 TCP | 无 |
| **SegmentInterpreter**（厚）：线序遍历拓扑、逐从站在途读写（FMMU/SM）、累加端口延迟 | raw socket / Npcap（已有）、MCU MAC | 前身 VirtualBus（PD） |
| **SwitchedFabric**：存储转发、每端口优先级队列、背景流量发生器；IRT 红绿相位=离线表 | 普通 socket（TCP/UDP）、**TAP** | 无 |
| **ArbitratedBus**：逐位仲裁=非抢占调度器、位填充、错误帧+自动重传、TEC/REC 错误禁闭 | SocketCAN、MCU CAN-FD 外设 | 无（CANopen 领域知识在册） |
| TokenMultidrop | — | **非目标**（v3.2：类目保留，波取消） |

横切：TAP 桥一物两用——既是 SwitchedFabric 的真实后端，也是 **CTT-via-TAP** 验证通道（v2 验证层既定）。

### 1.4 生态与先例

reactor 自有的决议已立（ThreadX port 结论 + clock §3.7），不依赖 moonbitlang/async；turmoil/madsim/FDB 是接缝与 buggify 的先例（v2 已据为论证），turmoil 的编译期 feature 切换在本方案对应为构造期注入；zenoh-pico FFI 既有（zenoh-bridge 工作），按铁律永在边界外；gatorcat 作 keyexpr/API 参照（既定）；Extism 插件边界有既有文档——插件轨与确定性边界的关系是新开放问题（§5）。

---

## 2. 需求（从既定架构推导，不新增公理）

**R1 协议无关 + 反复证实义务**：内核只见 Medium 最小义务；每新介质 S0 两项原样重跑。
**R2 一份协议代码**：sim/real 构造期可换，不为测试维护第二套（TigerBeetle 纪律，v2 既定）。
**R3 seed 全决定**：线性化、故障、buggify、κ 采样、背景流量——全部由 seed 派生。
**R4 取证三态全介质成立**：装饰器对任意 Medium 可组合；**记录点 = 真值定义点**须成为显式法则。
**R5 介质=家族**：薄/厚语义差异保留（SegmentInterpreter 是解释器不是队列）。
**R6 零拷贝贯穿**：FrameRef/FramePool 句柄穿过 Medium 与内核事件，1 ms 周期热路径不退化。
**R7 后端矩阵**：Linux/Windows/ThreadX-R52/HPM 裸机 + UART + SocketCAN + TAP 各有落点。
**R8 两域共内核**：铁律以包边界 + lint 执行，moonzenoh 是协调域唯一 sim 介质。
**R9 时间自洽**：Lockwire 不读钟，全部经 lockwire/clock 注入（能力纪律的提供方先自证）。
**R10 迁移零回归**：ETG.1500（Class B 目标）一致性基线不动——延续 4 月文档"非目的"。

**非目标**：并行/联邦仿真（lookahead 仅作储备 API）；PROFIBUS 接入；任何协议语义（litmus 守门）。

---

## 3. 设计

### 3.1 包结构与依赖法则

```
lockwire/core    Frame/FramePool/FrameRef/Channel/Endpoint/Medium 家族/TransportError/Reactor
lockwire/clock   （已立项：clock-layer-v1，tier-0）
lockwire/trace   EventRecorder/Recording/Replay + (domain_id, raw_ns) 时戳 schema（接 clock §3.8）
lockwire/fault   FaultNic 全故障类 + 字节级 fuzz 通道 + buggify 能力
lockwire/sim     PDES 内核 + VirtualClock 宿主 + 四族 sim 介质 + 战役层（scenario/swarm/safety-liveness）
lockwire/os      raw socket / Npcap / serial / SocketCAN / TAP
lockwire/hal     ThreadX-R52 / HPM 裸机（reactor = 事件标志 + 专用调度线程，既定结论）
lockwire/zenoh-boundary   zenoh-pico FFI 桥——铁律②的包边界落点，sim profile 永不引入
```

依赖法则：core ← {clock, trace, fault} ← sim；os/hal 只依赖 core(+clock)；**任何包不触环境权威**（纪律自洽即 R9）。verdict/analysis 不在此清单——见 §1.2 分拣表【提议】。

### 3.2 核心契约（示意，非最终语法）

Medium 的**统一最小义务**只有一条：把注入事件变成被调度事件。

```moonbit
pub trait Medium {
  submit(Self, ev : TxEvent) -> Unit       // 介质据此向内核调度 0..n 个 RxEvent
  lookahead(Self) -> Duration              // 最小传播延迟；保守推进储备，MVP 不消费
}
// 厚介质的家族特化：内核遍历线序时回调端点，在途窗口直接落在 FrameRef 上（零拷贝）
pub trait SegmentMedium : Medium {
  traverse(Self, window : FrameWindow, ep : Endpoint) -> Unit
}
pub trait Endpoint {                       // 站点对介质的样子；moonecat-esc 实现 EtherCAT 版
  on_rx(Self, frame : FrameRef, port : PortId, local : Instant[NodeDomain]) -> Unit
}
```

**Channel 是内核数据结构，不是 trait**：每（链路, 方向）一条 FIFO。【提议】把 v2 §4.2 的三条合法性约束从"规则"降为**结构不变量**——因果序=事件父链（每个被调度事件记录成因事件）、物理 FIFO=Channel 队内不可重排（线性化只在 Channel 之间交织）、程序序=节点任务 seq。合法性由构造保证，S0 验收②的 property 检查降级为防御性双保险；Channel FIFO 不变量是 `.mbtp` 谓词的合适候选。

`FrameState`（Free→Acquired→Filled→Sending→Sent / Receiving→Received）生命周期随 FrameRef 进入 core——它本身就是第二个 moon prove 候选。

### 3.3 内核（lockwire/sim）——"补内核"的主体

事件队列按 VTime 分桶；同刻桶内按 Channel 头与节点 seq 划分依赖，seeded PRNG 抽线性扩展（v2 §4.2 实现化）。κ 以 `charge(path_id)` 钩子接入，空闲期跳推。**确定性自检**：每 N 事件产出（状态摘要, RNG 步数）指纹，同 seed 双跑逐点比对——S0 验收①，与 clock 计划新增的时戳序列自检合并跑。

`buggify(point_id)` 是注入能力：sim 构型 = seed + swarm 门控的触发策略；real 构型 = 常量 false。**编译消除机制是开放问题**（MoonBit 无 cfg；候选：构建 profile 包替换 / MoonMake provider 注入 / 依赖常量折叠），P 阶段试验定案（§5）。

### 3.4 装饰器与记录点法则

栈序自由组合，但**记录点 = 真值定义点**须显式：E2 取证规范栈为 `Fault(外) ∘ Recording(内贴 Medium)`——录的是线上真值；调试可反置录应用视角。命名四个规范栈固化在 trace 文档里：取证栈 / 压测栈 / 回放栈（沿 v2 三例）+ **网关栈**（双介质 Endpoint + 北向干扰记账，v3.2 新测试面）。

### 3.5 四族 sim 介质要点

**P2P**：延迟/丢损管道 + framing 下沉接口（RTU t3.5 的"时间即帧界"在此落地，分支裕量义务随之下沉——v3.2 原文）。
**SegmentInterpreter**：VirtualBus 的泛化继任。线序遍历调 `traverse`，端口延迟与 Δ_asym 取自 clock 层的域模型，DC latch 行为在 moonecat-esc 侧——介质只管"帧走到哪、何时到"，寄存器语义一概不知（litmus）。
**SwitchedFabric**：每端口优先级队列 + seed 驱动背景流量发生器 + netload 丢帧；IRT 红绿相位作为离线表输入。
**ArbitratedBus**：**帧级时长计算而非位级仿真**——帧时长 = f(payload, 填充估计) ± seed 抖动，位填充的数据相关性以计算式保留、不逐位推进；TEC/REC 错误禁闭状态机全保真（它是逻辑不是时序）；重传级联与 bus-off 是战役一等场景。保真边界写进 experimental frame 声明。

### 3.6 两域与网关

moonzenoh = 协调域唯一 sim 介质（随机包络 + liveness 义务，不主张最坏界——v3.2 既定退化路径）；网关 = 同时挂两介质的 Endpoint；北向干扰成为故障类：zenoh 风暴对周期任务的挤占记入网关 κ（v3.2 既定）。铁律的代码化：`zenoh-boundary` 包永不出现在 sim profile 的依赖闭包里——**用依赖图执行铁律，lint 只做兜底**。

### 3.7 迁移轨（strangler，唯一碰主干的动作）

`NicMedium` 适配器：旧 `Nic` 调用面 → 新 Medium，moonecat 主干**零改动**跑通全部现有测试 = 回归网。VirtualBus 冻结只修不增；差分纪律：同一条录制轨迹分别过 VirtualBus 与 SegmentInterpreter，输出逐事件比对，背离必归类（沿 E2 背离分类纪律）。ETG.1500 Class B 基线零回归（R10）。

### 3.8 验证

S0 两项 × 介质矩阵进 CI（协议无关性的"反复证实"机械化）；moon prove 候选两个（Channel FIFO、FrameState 生命周期）；CTT-via-TAP 与 SOEM/IgH 差分沿 v2 验证层；trace schema 即 E2 输入，时戳归一化由 clock P4 承接。

---

## 4. 路线图（L0–L5；与 S0–S3 及 clock P0–P5 互锁）

| 阶段 | 内容 | 互锁 | 完成判据 |
|---|---|---|---|
| **L0** 内核立骨 | core traits（Medium 家族/Endpoint/Channel/TransportError）+ PDES 内核 MVP + P2P 介质（最薄，先证内核） | clock P0 同期；S0 | S0 两项在 P2P 上全绿；同 seed 双跑指纹逐点一致；内核事件吞吐基准入库 |
| **L1** 迁移轨 | PI 资产入位（trace/fault/os）+ NicMedium 适配器 + ETH_P_ETHERCAT 硬过滤移除 + VirtualBus 冻结 | clock P1（取时点改注入）同车 | moonecat 全测试经适配器零改动通过；ETG.1500 基线零回归 |
| **L2** 厚介质 | SegmentInterpreter + moonecat-esc 实现 Endpoint（FMMU/SM 在途读写、端口延迟接 clock）+ ReplayNic 驱动的 E2-replay 最小闭环 | — | 一条真机录制轨迹重放，逻辑迹相等；VirtualBus 差分一致 |
| **L3** 故障完整化 | FaultNic 全故障类 + 时钟扰动接 VirtualClock + buggify + safety/liveness 双模式 + swarm | **与 clock P2 汇合于 DC 伺服战役** | 注入下双模式战役可复现；buggify 命中至少一个边界注入打不到的逻辑路径 |
| **L4** 介质扩列 | SwitchedFabric（Modbus TCP 传输面先行——承接 4 月 Phase 3 结论）+ ArbitratedBus（CAN） | 协议侧 fieldbus 框架并行 | 介质 × S0 矩阵全绿；CAN 重传级联 / bus-off 场景可复现 |
| **L5** 真机与两域 | lockwire/os|hal 后端齐（ThreadX-R52、HPM、serial、SocketCAN、TAP）+ CTT-via-TAP + moonzenoh 接入 + 网关战役 | clock P3（hal 取时）/ P4（E2 归一化）；S3 | S3 真机在 Lockwire 后端跑通；CTT 打通虚拟从站；分区愈合场景中本地硬实时不掉 |

---

## 5. 风险与开放问题

**抽象的双向风险**：单 trait 化的诱惑会把 SegmentInterpreter 的解释器语义削成队列——家族结构防之；反向是家族碎片化——以"内核只见 Medium 最小义务"约束。
**迁移扰动**：297-commit 主干只在 L1 被触碰，strangler + 回归网 + 冻结纪律三重兜底；L1 期间主干 feature 冻结需要排期共识。
**内核性能**：MoonBit 分配/RC 开销已在 κ 模型记账，但内核自身的每事件开销需 L0 即立基准（events/s），FramePool 复用进内核事件对象。
**buggify 门控**：编译消除机制未定（三候选，§3.3），L3 前出结论。
**Extism/WASM 插件 × 确定性边界**：WASM 纯计算确定，但宿主函数面未审计——【提议】sim profile 默认禁插件，审计后白名单放行。
**moonzenoh 成熟度**：L5 前置依赖，需单独立项排期；铁律 lint 作为依赖图执行的兜底，工具待立。
**verdict/analysis 归属**：本文按 litmus 判给协议框架侧（§1.2），需你裁决——若判入 Lockwire，包结构加 lockwire/verdict 一行，依赖法则不变。
**事实基线时效**：4 月评估表 + 今日主干 ARCHITECTURE.md 为准；若仓内已有未入文档的演进，L1 动手前先校对【假设待校对】。

---

## 6. 一句话定位

Lockwire 计划的实质是三个动词：**提取**（4 月 PI/PA 资产按 6 月 litmus 重分拣入位）、**泛化**（Nic → Medium 家族，串口/CAN/交换网/协调域装得进）、**补内核**（VirtualBus 的功能仿真升级为虚拟时间轴上的 PDES 内核）。v2 说"Medium + Reactor 这条接缝是整个 DST 可行性的支点"——本文是那条接缝的施工图，而 clock-layer-v1 是它的授时局。

---

### 依据与参照

内部文档：DST 架构 v2（§4.1 接缝与能力纪律、§4.2 PDES 与合法线性化、§4.3 κ、装饰器栈与故障注入章、验证层）、v3.2（§2.1 介质家族、两域结构与铁律、网关测试面）、clock-layer-v1（时间能力拆分、VirtualClock、trace 时戳 schema）、4 月《MoonECAT → MoonFieldbus》耦合度评估（PI/PA/PD 表、Phase 1–4、零回归非目的）、命名决议链（Lockwire/Concord/moonecat-esc 三分与 litmus）。
主干查证（2026-06-12）：MoonECAT base 分支 ARCHITECTURE.md——hal traits/类型/EcError 17 变体/ETG.1500 Class B 目标。
先例：madsim/turmoil（接缝与切换形态）、FoundationDB buggify、TigerBeetle VOPR（swarm、safety/liveness）、Chandy–Misra–Bryant（lookahead）、Jefferson/Fujimoto（虚拟时间与逻辑进程）。
标准：ETG.1000/1500；ISO 11898（CAN 错误禁闭语义）；IEEE 802.1Qbv（IRT/门控相位的离线表语义参照）。
