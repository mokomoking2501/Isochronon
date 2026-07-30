# Lockwire：确定性测跑一体运行底座计划 v1.2

> **历史计划警告（2026-07-30）**：本文保留为 Lockwire 早期推导和实施记录，不再定义当前规范接口或当前缺口。`Reactor`、Medium family trait、`observe`、资源模型、trace/transcript、OS/HAL 和部分零拷贝/PDES 状态描述已经过时。目标架构以 [`docs/architecture/runtime-and-link.md`](architecture/runtime-and-link.md)、[`docs/architecture/time-and-tsn.md`](architecture/time-and-tsn.md)、[`ADR-0004`](adr/0004-lockwire-runtime-backend-and-trace.md) 和 [`ADR-0008`](adr/0008-lockwire-ethernet-gptp.md) 为准；当前事实以 [`docs/status/current-capabilities.md`](status/current-capabilities.md)、代码、公开 `.mbti` 和 `TASKS.md` 为准。
>
> **AR2 实现状态（2026-07-30）**：当前代码已用 `lockwire/runtime`
> 的 `LinkBackend`/lease、显式 immutable registration/catalog、固定
> `[Recording, Fault, Backend]`、唯一 `RunTrace` 和 `SimulationKernel` 替换本文
> 早期的 `Reactor`、`SimEnv`、`TraceLog`、`observe`、生产 `os/hal/reactor`、
> `live_transport` 与 plugin registry。下文保留这些旧名只用于历史推导，不是可用
> API 或待兼容 surface；实现与证据见
> [`AR2 研究`](research/ar2-lockwire-runtime-reset.md)。
>
> **定位**：Lockwire 是 Isochronon 体系中最底层、最适合独立申报和先行落地的工件。它不是完整多协议栈，也不是单一协议模拟器，而是 MoonBit 的 **deterministic run-test substrate**：同一份协议代码可以在仿真、回放、故障注入、真机 I/O、浏览器可视化等后端之间切换。
>
> **一句话**：基础库即运行底座；测试不是旁路夹具，而是同一运行底座的一种后端构型；复杂测试不是脚本，而是可复现的离散事件仿真场景。
>
> **v1.2 修订目标**：在 v1.1 的“测跑一体 + 多后端矩阵”基础上，参考 SimPy 的 process-based discrete-event simulation 经验，新增 `scenario / resource / observe` 三个上层包：用 `SimEnv / Event / Process / AnyOf / AllOf` 表达复杂测试场景，用 `Resource / Container / Store` 表达 CPU、DMA、buffer、queue 等拥塞点，用 `Probe / TraceSink / MetricSink` 表达结构化观测。底层 PDES、typed time、seeded legal linearization、Medium 家族、trace/replay/fault 边界不变。
>
> **2026-07-28 accepted follow-up**：Lockwire 的定位不变，但协议侧统一运行接缝已经细化为 Frame-first Link Session；Medium 保留多 endpoint 介质世界职责，Recording/Fault/Replay 进入命名 truth-point pipeline。详细裁决见 [`lockwire-link-session-design-decisions.md`](research/lockwire-link-session-design-decisions.md) 和 [`ADR-0001`](adr/0001-lockwire-link-session-seam.md)。当本计划中的早期接口示例与该 accepted baseline 冲突时，以后两者为准；当前实现状态仍以代码、`.mbti` 和 `TASKS.md` 为准。

---

## 0. v1.2 总结

### 0.1 项目主张

Lockwire 是一个用 MoonBit 实现的确定性测跑一体运行底座：

```text
Protocol Core
  ↓
Lockwire API: Reactor / Medium / Clock / Trace / Fault
  ↓
Scenario Layer: SimEnv / Event / Process / Resource / Probe
  ↓
SimBackend / ReplayBackend / FaultBackend / RealBackend / WasmViewer
```

它要达成的不是“另写一套模拟器”，而是：

```text
同一份协议核心
同一套运行接口
不同后端构型
同一 trace 语义
同一 seed 可复现
同一场景程序可单步、可回放、可可视化
```

因此：

- **开发效率**：协议核心只写一次，sim/real/replay/fault 仅替换后端。
- **验证效率**：native/wasm/replay 同 seed 差分，bug 可复现、可回放、可定位。
- **展示效率**：wasm-gc 跑纯模拟器与可视化，浏览器即可复现实验。
- **运行效率**：嵌入式 native/ThreadX/bare-metal 直接跑真实后端，避免把模拟层带进硬实时路径。
- **建模效率**：复杂测试写成场景仿真，不再堆叠临时 mock 与断言脚本。

### 0.2 与 Isochronon 的关系

```text
Isochronon: 方法论 / 多协议确定性模拟与符合性验证架构
Lockwire:   底层确定性运行底座 / 传输与时间模拟内核
moonecat:   EtherCAT 协议栈与主站逻辑
moonecat-esc: 虚拟 ESC / 芯片行为模型
Concord:    控制面编舞、协议契约与观察者
fieldbus-core / spec: 语义层、对象层、包络、E2、oracle
```

Lockwire 只回答：

```text
帧/字节怎么走？
时间怎么推进？
事件怎么排队？
故障怎么注入？
运行怎么记录和回放？
复杂测试场景怎么表达、单步、组合和观测？
同一份协议代码怎么在 sim/real/wasm/replay 间切换？
```

Lockwire 不回答：

```text
PDO/SDO/WKC/ESM 是什么？
CiA 402 状态机是否合法？
zenoh keyexpr 的应用语义是什么？
某个器件寄存器该如何响应？
某个 profile 的命令序列是否正确？
```

### 0.3 v1.1 → v1.2 的关键修缮

| 项 | v1.1 表述 | v1.2 修缮 |
|---|---|---|
| 测试形态 | unit/property/replay/swarm 为主 | 新增 **scenario simulation test**：复杂测试是一组可组合 actor、event、resource、fault、probe |
| SimPy 参照 | 尚未纳入 | 吸收 Environment/Event/Process/Resource/Monitoring 思想，但不照搬 Python generator、无单位时间、同刻 FIFO、monkey patch |
| 场景控制 | `scenario / swarm runner` 粗粒度 | 新增 `lockwire/scenario`：`run / run_until_time / run_until_event / step / peek / checkpoint` |
| 事件抽象 | 内核事件队列为主 | 新增用户可见 `Event[T]`、`Timeout`、`ProcessHandle[T]`、`AnyOf`、`AllOf` |
| 资源竞争 | 主要通过 κ 与 fault 表达 | 新增 `lockwire/resource`：CPU、DMA、FramePool、Tx/Rx queue、token bucket 等有限资源建模 |
| 观测 | trace 是一等产物 | 新增 `lockwire/observe`：Probe、TraceSink、MetricSink、ResourceProbe、EventProbe，不用 monkey patch |
| Medium 边界 | 介质是家族 | 保持不变；Resource 不替代 Medium，只表达节点内部资源和拥塞点 |
| 时间语义 | typed clock/domain | 保持不变；不采纳 SimPy 的 unit-less time |
| 同刻线性化 | seeded legal linearization | 保持不变；不采纳 SimPy 的单纯 FIFO event id 作为最终语义 |
| MVP | core/sim/trace/fault/wasm/segment toy | 加入 minimal scenario/event，resource/observe 作为 MVP+ 或 stretch |

---

## 1. 既定事实与 Lockwire 边界

### 1.1 litmus 不变

三层分解继续作为守门规则：

```text
怎么走       → Lockwire
什么意思     → 协议栈 / Concord / fieldbus-core / spec
仿哪颗芯片   → 设备模型包，如 moonecat-esc
```

对 Lockwire 的约束：

1. **不得含协议语义**：不得知道 WKC、ESM、SDO、PDO、NMT、CiA 402、zenoh keyexpr 的业务含义。
2. **只暴露运行接缝**：Reactor、Medium、Clock、Trace、Fault、Frame/Buffer、Endpoint，以及不含协议语义的 Scenario/Event/Resource/Probe。
3. **只定义可复现运行语义**：虚拟时间、事件队列、确定性随机、线性化、记录、回放、故障注入。
4. **协议无关性必须反复证实**：每新增一种 Medium，S0 确定性自检和线性化合法性原样重跑。

### 1.2 从 moonecat 单体中提取的资产

| moonecat 现有资产 | 归属 | 处理方式 |
|---|---|---|
| `Nic` / `ZeroCopyNic` / `FramePool` / `FrameRef` / `FileAccess` | `lockwire/core` | 抽成协议无关接口；旧 `Nic` 以适配器过渡 |
| `Clock` / `Timestamp(Int64)` | `lockwire/clock` | 升级为带 domain 的时钟模型，避免裸 Int64 同质化 |
| `RecordingNic` / `ReplayNic` / `FaultNic` / `EventRecorder` | `lockwire/trace` + `lockwire/fault` | 成为全介质装饰器，不限以太网 |
| `VirtualBus` | 回归网，后续由 `SegmentInterpreter` 接替 | 冻结只修不增；用差分纪律迁移 |
| `VirtualSlaveTemplate` / `VirtualMailbox` | `moonecat-esc` | 属于“仿哪颗芯片”，不进入 Lockwire |
| Linux Raw / Npcap / NativeZeroCopyNic | `lockwire/os` | 去掉 EtherCAT 硬编码过滤，变成真实 I/O 后端 |
| McuHal / EventBridge | `lockwire/hal` | ThreadX/HPM/bare-metal 骨架 |
| `EcError` 17 变体 | 拆分 | LinkDown/Timeout/InvalidFrame 等入 `TransportError`；协议错误留协议侧 |
| Runtime Monitor/Verdict/Diagnostic/Topology/CyclePerf | 不入 Lockwire | 这些回答“什么意思”，但消费 `lockwire/trace` 事件 |

### 1.3 当前缺口

1. **Lockwire 包尚未独立存在**：接口仍散落在 moonecat `hal/` 与 mock 体系里。
2. **PDES 内核尚未实现**：VirtualBus 是 EtherCAT 功能仿真，不是虚拟时间轴上的确定性内核。
3. **Nic 过于以太网中心**：串口、CAN、TAP、fabric、segment 等无法自然表达。
4. **Endpoint trait 未定型**：虚拟从站、真实节点、网关节点缺统一运行形态。
5. **trace 缺 domain timestamp**：无法直接承担 E2-replay/E2-conform 的统一输入。
6. **故障注入仍偏边界**：缺 buggify、swarm、分区/愈合相关故障编排。
7. **sim/real/wasm 还不是同一构型体系**：缺 target/profile 纪律和 CI 差分基线。

---

## 2. 核心设计原则

### 2.1 测跑一体原则

测试不是模拟生产环境的另一套 mock，而是同一运行底座的一个后端：

```text
Production run  = Protocol Core + RealReactor   + RealMedium
Simulation run  = Protocol Core + SimReactor    + SimMedium
Replay run      = Protocol Core + SimReactor    + ReplayMedium(trace)
Fault campaign  = Protocol Core + SimReactor    + Fault(FooMedium)
Forensics run   = Protocol Core + RealReactor   + Recording(RealMedium)
Browser demo    = Protocol Core + WasmSimRunner + SimMedium + TraceViewer
```

这个原则决定了两个边界：

- 协议代码不得直接读 OS time、socket、random、文件系统、外设寄存器。
- 后端可替换，但 trace schema、seed 语义、frame 生命周期、错误分类必须一致。

### 2.2 构建轴与运行轴分离

不要追求“一个二进制打天下”。

```text
构建轴：选择世界
  reactor_sim
  reactor_epoll
  reactor_threadx
  reactor_baremetal
  wasm_sim

运行轴：组合装饰器
  Recording
  Replay
  Fault
  Buggify
  RateLimit
  Digest
```

构建轴应尽量零运行时开销；运行轴用于测试、取证、压测和回放。

### 2.3 native 与 wasm 的正确分工

| 后端 | 角色 | 不做什么 | 关键收益 |
|---|---|---|---|
| `native + reactor_sim` | CI、批量仿真、swarm、oracle、差分 | 不接真实外设 | 事件吞吐最高，适合跑大规模 seed 池 |
| `native Linux + reactor_epoll` | raw NIC、TAP、SocketCAN、serial、pcapng、工具桥 | 不承担硬实时控制 | 接真实 I/O 与外部 oracle |
| `native ThreadX / bare-metal + reactor_threadx` | 嵌入式真机直跑 | 不带重型 sim/UI/parser | 真实执行效率、低延迟、κ 标定 |
| `wasm-gc + reactor_sim` | 浏览器模拟显示、教学、OSC 展示、bug 复现 | 不接 C FFI、不接真实 NIC、不声称硬实时 | 分发效率和可视化效率最高 |
| `ReplayBackend` | 真机轨迹回放、回归 | 不创造新事实 | 把真实运行变成可复现测试 |
| `FaultBackend` | 故障注入、swarm、liveness/safety 战役 | 默认不进入生产热路径 | bug 可复现、可收缩、可归因 |

一句话：

```text
native 负责执行效率，wasm 负责可视化与分发效率，replay/fault 负责验证效率。
```

### 2.4 能力向量替代“两域”

v1 残留了 v3.2 的“确定性现场域 / 分布式协调域”措辞。v1.2 采用 v3.3/v3.4 后的修正：

```text
没有两个物种，只有一条能力谱。
```

每条协议/链路用能力向量描述：

```text
single_initiator
bounded_delay
total_order
partitionable
clock_sync
```

Lockwire 不把 zenoh 特判成“另一个域”。zenoh 是能力向量更松的协议包；它绑定到既有 Medium，如 SwitchedFabric 或 PointToPoint。区别仅在：

- `bounded_delay=false` → 不主张最坏时延界，只能给随机包络与 liveness 义务。
- `partitionable=true` → 场景层解锁 Partition/Heal/LateJoin/SessionDrop 等故障词汇。
- FFI 黑盒实现，如 zenoh-pico，永远在确定性边界外；sim 路径使用纯 MoonBit 子集。

---

## 3. 需求

### 3.1 功能性需求

**R1 协议无关**：Lockwire core 不知道任何协议语义。每个新 Medium 都必须通过 S0 确定性自检与线性化合法性检查。

**R2 一份协议代码**：sim/real/replay/fault/wasm 只替换后端，不维护第二套协议实现。

**R3 seed 全决定**：线性化、故障、buggify、κ 采样、背景流量、分区脚本、延迟抖动全部由 seed 派生。

**R4 trace 是一等运行产物**：trace 同时是仿真 truth、回放输入、取证产物、差分 oracle 输入、CI golden output。

**R5 记录点 = 真值定义点**：Recording 装饰器的位置决定“线上真值”还是“应用视角”，规范栈必须命名固化。

**R6 介质是家族，不是单 trait**：P2P、SegmentInterpreter、SwitchedFabric、ArbitratedBus 的 MAC 语义不能被 `send(bytes)` 抹平。

**R7 零拷贝贯穿**：FrameRef/FramePool 句柄穿过 Medium、事件队列、trace 快照；1 ms 热路径不得因抽象退化。

**R8 时间自洽**：Lockwire 自身不读环境时间；所有时间经 `lockwire/clock` 或注入的 Reactor/Clock 取得。

**R9 后端裁剪**：嵌入式真机 profile 不引入 sim、wasm UI、重型 parser；wasm profile 不引入 C FFI、raw NIC、zenoh-pico。

**R10 迁移零回归**：moonecat 现有 ETG.1500 Class B 基线在 NicMedium 适配迁移期不回退。

**R11 分布式故障由能力向量解锁**：Partition/Heal/LateJoin 等只在 `partitionable=true` 的链路/协议上可用。

**R12 性能可度量**：L0 起引入 events/s、alloc/event、copy/frame、trace throughput、native/wasm digest 一致性等基准。

**R13 场景优先测试**：复杂测试应写成 scenario simulation test：actor、event、resource、fault、probe、stop condition、assertion 同属一个可复放场景。

**R14 事件组合一等化**：超时、帧到达、进程结束、资源获得、故障发生、deadline miss 都应能以 `Event[T]` 表达，并支持 `AnyOf / AllOf`。

**R15 资源拥塞可建模**：RT CPU、DMA、FramePool、Tx/Rx queue、带宽 token、日志缓冲、网关北向任务等必须能作为有限资源进入仿真；资源层不得替代 Medium 家族。

### 3.2 非目标

首期不做：

- 完整 EtherCAT master 重写。
- 完整 CANopen、PROFINET、zenoh 协议栈。
- MPST、Object Contract、profile 语义验证。
- PROFIBUS 接入。
- 并行/联邦仿真；lookahead 仅保留 API 余地。
- 浏览器 wasm 对真实硬件行为的完整替代。
- 把所有模式塞进一个二进制。
- 把 Lockwire 做成 MoonBit 版完整 SimPy；v1.2 只吸收其场景层 API 经验，不复制其 Python 运行模型。

---

## 4. 总体架构

### 4.1 包结构

```text
lockwire/core
  Frame / FramePool / FrameRef / FrameState
  TxEvent / RxEvent / Channel / Endpoint
  Medium family traits
  TransportError
  Reactor interface

lockwire/clock
  VirtualClock / ClockDomain / Instant[Domain]
  domain timestamp schema

lockwire/trace
  Recording / Replay
  Event schema
  pcapng writer/reader + VTime sidecar
  digest / golden trace tools

lockwire/fault
  Fault decorator
  FaultPlan
  deterministic fuzz channel
  buggify hooks
  partition/heal scenario hooks

lockwire/sim
  PDES kernel
  seeded scheduler
  P2P medium
  SegmentInterpreter
  minimal SwitchedFabric
  ArbitratedBus skeleton
  scenario / swarm runner substrate

lockwire/scenario
  SimEnv
  Event[T] / Timeout / ProcessHandle[T]
  AnyOf / AllOf
  Actor / Scenario builder
  run / run_until / step / peek / checkpoint

lockwire/resource
  Resource / PriorityResource / PreemptiveResource
  Container
  Store / PriorityStore / FilterStore
  resource events and queue metrics

lockwire/observe
  Probe
  TraceSink / MetricSink
  EventProbe / ResourceProbe
  structured monitoring hooks

lockwire/os
  raw socket
  Npcap
  serial
  SocketCAN
  TAP
  pcapng ingest/export tools

lockwire/hal
  ThreadX-R52
  HPM / bare-metal skeleton
  UART / MAC / CAN-FD HAL binding

lockwire/wasm
  wasm-gc sim runner
  trace export/import
  browser-friendly event stream
  visualization adapter boundary

lockwire/zenoh-boundary
  zenoh-pico FFI bridge for real/native profiles only
  no dependency from sim or wasm profile
```

### 4.2 依赖法则

```text
core  ← clock
core  ← trace
core  ← fault
core + clock + trace + fault ← sim
core + clock + trace + sim ← scenario
core + clock + trace + scenario ← resource
core + trace + sim + scenario ← observe
core + clock ← os
core + clock ← hal
core + trace + sim + scenario + observe ← wasm
zenoh-boundary ← core + os/hal only
```

硬规则：

1. `core` 不得依赖 `sim`、`os`、`hal`、`wasm`。
2. `sim` 不得依赖 FFI、真实 socket、真实时间、环境随机数。
3. `scenario/resource/observe` 不得依赖协议包或 OS 能力，只消费 core/sim/trace 原语。
4. `wasm` 不得依赖 C FFI、raw NIC、zenoh-pico。
5. `os/hal` 不得依赖重型仿真器；Recording/Fault 必须可裁剪。
6. 协议包、设备模型包、profile 包不得 import OS 能力源；由 `tools/capaudit` 检查。

### 4.3 两级注入接缝

构建期选择世界：

```jsonc
// 示例：真机固件
{
  "is-main": true,
  "import": ["mokomoking2501/lockwire/reactor", "mokomoking2501/moonecat/protocol"],
  "overrides": ["mokomoking2501/lockwire/reactor_threadx"]
}
```

运行期叠装饰器：

```moonbit
let medium = RealMedium(...)
let recorded = Recording(medium, sink=pcapng)
let protected = RateLimit(recorded)
run(protocol, protected)
```

仿真/压测：

```moonbit
let medium = P2PMedium(...)
let faulted = Fault(medium, plan=FaultPlan.from_seed(seed))
let recorded = Recording(faulted, sink=golden_trace)
run(protocol, recorded)
```

---

## 5. Core 契约

### 5.1 Medium 最小义务

Medium 的统一最小义务是：把发送事件变成 0..n 个接收事件，并声明保守 lookahead。

```moonbit
pub trait Medium {
  submit(Self, ev : TxEvent) -> Unit raise TransportError
  lookahead(Self) -> Duration
}
```

这个接口不承诺所有介质都像队列。它只是内核的最小交汇点。

### 5.2 Medium 家族特化

```moonbit
pub trait PointToPointMedium : Medium {
  bind(Self, a : EndpointId, b : EndpointId) -> Unit
}

pub trait SegmentMedium : Medium {
  traverse(Self, window : FrameWindow, ep : Endpoint) -> Unit
}

pub trait SwitchedFabricMedium : Medium {
  set_port_queue(Self, port : PortId, q : QueueDiscipline) -> Unit
  isolate(Self, groups : Array[PortGroup]) -> Unit
  heal(Self) -> Unit
}

pub trait ArbitratedBusMedium : Medium {
  arbitrate(Self, candidates : Array[TxEvent]) -> TxEvent
  error_frame(Self, cause : FaultKind) -> Unit
}
```

原则：

- 内核只依赖 `Medium` 最小义务。
- 协议/设备模型可按需依赖更具体的介质家族。
- 家族特化不能泄漏协议语义，只表达 MAC/传输行为。

### 5.3 Endpoint

```moonbit
pub trait Endpoint {
  on_rx(Self, frame : FrameRef, port : PortId, local : Instant[NodeDomain]) -> Unit
  on_tick(Self, now : Instant[NodeDomain]) -> Unit
}
```

Endpoint 是节点暴露给介质的形态。moonecat-esc、toy node、zenoh router model、CAN node model 都可以实现 Endpoint，但具体状态机不进入 Lockwire。

### 5.4 Channel 与线性化

Channel 是内核数据结构，不是 trait。

```text
每条链路、每个方向、每个 FIFO 约束源对应一个 Channel。
```

同刻事件的线性化遵守三条结构不变量：

1. **因果序**：每个调度事件记录 parent event；子不能先于父。
2. **物理 FIFO**：同一 Channel 内不可重排；线性化只在不同 Channel 头之间交织。
3. **程序序**：同一节点任务 seq 不可逆序。

S0 property test 不是唯一保障，而是对结构不变量的防御性双保险。Channel FIFO 是 `.mbtp`/`moon prove` 的候选之一。

### 5.5 Frame 生命周期

FrameState 进入 `lockwire/core`：

```text
Free
  → Acquired
  → Filled
  → Sending
  → Sent
  → Receiving
  → Received
  → Released
```

目标：

- 非法状态不可表示或不可越权构造。
- FrameRef 在 trace、Medium、事件队列间传递不复制 payload。
- real hot path 默认不分配；FramePool 复用。

---

## 6. lockwire/sim：PDES 内核

### 6.1 事件队列

事件按虚拟时间 `VTime` 分桶：

```text
bucket[VTime] = events occurring at same virtual time
```

同刻桶内：

1. 按 Channel 头、parent event、node seq 构造 partial order。
2. 由 seeded PRNG 抽取合法 linear extension。
3. 每次抽取消耗的 RNG 步数进入 digest。
4. 每 N 事件输出 `(state_digest, rng_steps, event_count)` 自检指纹。

同 seed 双跑必须逐点一致。

### 6.2 κ 执行时间模型

```moonbit
pub trait CostModel {
  cost(Self, path_id : PathId) -> Duration
}

pub fn charge(path_id : PathId) -> Unit {
  vtime.advance(cost_model.cost(path_id))
}
```

三种模式：

| 模式 | 用途 |
|---|---|
| zero-cost | 逻辑行为测试、快速 CI |
| WCET-budget | 预算验证、硬实时裕量检查 |
| sampled-cost | 从 native/PMU/mcycle 采样，回灌仿真 |

网关北向干扰，如 zenoh 风暴、日志洪泛、UI dump，应通过 κ 记账进入本地周期任务预算，而不是隐形影响。

### 6.3 buggify

```moonbit
pub fn buggify(point_id : String) -> Bool
```

- sim 构型：由 seed + swarm gate 决定是否触发。
- real 构型：常量 false，且应尽量编译消除。
- open issue：MoonBit profile/package 替换、provider 注入、依赖常量折叠三种方案择一。

buggify 用于覆盖边界 FaultNic 打不到的逻辑路径，例如：错误状态延迟清理、重试计数漏增、超时分支走错。

### 6.4 空闲压缩与非空闲精确保留

- 无事件区间直接跳到下一个事件时间。
- 存在周期任务、framing margin、RTU t3.5、DC latch 等非空闲时间义务时，不做错误压缩。
- lookahead 作为未来并行/保守推进 API 预留；MVP 不以并行仿真为目标。

---


## 7. SimPy-style 场景层：复杂测试即复杂仿真

### 7.1 借鉴边界

SimPy 给 Lockwire 的启发不在底层内核，而在**用户如何表达复杂仿真测试**：

```text
Environment  管理时间、事件队列、run/step/peek
Event        表达等待、完成、失败、超时
Process      表达主动组件，且 process 本身可被等待
AnyOf/AllOf  表达事件组合和 race
Resource     表达有限容量拥塞点
Monitoring   表达进程、资源、事件的观测
```

Lockwire 只吸收这些 API 思想，不复制 SimPy 的实现约束：

| SimPy 设计 | Lockwire 处理 |
|---|---|
| Python generator process | 不强制照搬；MoonBit 可用显式状态机、async-style Process 或 scenario builder DSL |
| unit-less `env.now` | 不采纳；Lockwire 必须使用 typed time 与 clock domain |
| 同刻事件按 FIFO/eid | 不采纳为最终语义；Lockwire 保持 seeded legal linearization |
| monkey patch monitoring | 不采纳；Lockwire 使用结构化 Probe/TraceSink hook |
| Resource/Container/Store | 吸收，但只用于节点内部资源和拥塞点，不替代 Medium 家族 |

### 7.2 `lockwire/scenario`

`lockwire/scenario` 是 `lockwire/sim` 上方的用户建模层。它不改变 PDES 内核，只把复杂测试场景变成一等程序。

核心对象：

```moonbit
pub struct SimEnv

pub fn run(self : SimEnv) -> Unit
pub fn run_until_time(self : SimEnv, t : VTime) -> Unit
pub fn run_until_event[T](self : SimEnv, ev : Event[T]) -> T
pub fn run_until_pred(self : SimEnv, pred : () -> Bool) -> Unit
pub fn step(self : SimEnv) -> StepResult
pub fn peek(self : SimEnv) -> Option[VTime]
pub fn checkpoint(self : SimEnv) -> Digest
```

事件对象：

```moonbit
pub enum EventState {
  Pending
  Scheduled(VTime)
  Processed
  Cancelled
  Failed
}

pub struct Event[T] {
  id : EventId
  state : EventState
  cause : CauseId
}

pub fn timeout(env : SimEnv, d : Duration) -> Event[Unit]
pub fn event[T](env : SimEnv) -> Event[T]
pub fn succeed[T](ev : Event[T], value : T) -> Unit
pub fn fail[T](ev : Event[T], err : Error) -> Unit
pub fn cancel[T](ev : Event[T], reason : CancelReason) -> Unit
```

事件组合：

```moonbit
pub fn any_of[T](events : Array[Event[T]]) -> Event[AnyResult[T]]
pub fn all_of[T](events : Array[Event[T]]) -> Event[Array[T]]
```

Process 也是 Event：

```moonbit
pub struct ProcessHandle[T] : Event[T]

pub fn spawn[T](
  env : SimEnv,
  name : String,
  f : (SimContext) -> Process[T]
) -> ProcessHandle[T]
```

语义要求：

1. `Event` 进入 PDES 队列后必须有 stable `event_id`、`cause_id`、`rng_step`。
2. `ProcessHandle[T]` 结束时触发自身事件，返回值进入事件 value。
3. `AnyOf` 必须保留哪个事件先触发、哪个事件仍 pending 的结构化信息。
4. `AllOf` 的结果顺序必须稳定，不依赖 Map/hash 迭代。
5. `cancel` 必须进入 trace，不能静默吞掉。

### 7.3 Scenario builder DSL

复杂测试建议写成场景，而不是零散脚本：

```moonbit
let scenario = Scenario::new(seed = 42)
  .actor(ecat_like_master(cycle = 1.ms))
  .actor(segment_node("drive_1"))
  .actor(segment_node("drive_2"))
  .actor(zenoh_storm(rate = 10_000))
  .resource(rt_cpu(capacity = 1, preemptive = true))
  .resource(frame_pool(capacity = 256))
  .medium(segment_topology("line-3"))
  .fault(delay(at = 20.ms, mean = 50.us))
  .fault(partition(at = 50.ms, heal = 80.ms))
  .probe(trace_digest())
  .assert(no_cycle_miss())
  .assert(replayable())

let env = scenario.build(SimBackend)
env.run_until_time(100.ms)
assert(env.digest() == expected)
```

场景的组成：

```text
actors:     master / slave / gateway / router / logger / monitor
resources:  rt_cpu / dma / frame_pool / tx_queue / rx_queue / token_bucket
media:      p2p / segment / fabric-min / arbitrated
faults:     delay / drop / corrupt / partition / heal / clock-skew / buggify
stops:      until time / until event / until predicate / until invariant violation
probes:     trace / metric / resource / event / frame / digest
```

### 7.4 `lockwire/resource`

Resource 层用于表达**节点内部或调度资源竞争**，不表达帧如何经过介质传播。它补足 FaultNic 和 κ 无法自然表达的拥塞点：

```text
RT CPU 被北向任务抢占
DMA channel 被占用
FramePool 耗尽
Tx queue 满
Rx queue 背压
日志 buffer 阻塞
网关 UI dump 挤占低优先级任务
```

建议对象：

```moonbit
pub struct Resource
pub struct PriorityResource
pub struct PreemptiveResource
pub struct Container
pub struct Store[T]
pub struct PriorityStore[T]
pub struct FilterStore[T]
```

示例：

```moonbit
let rt_cpu = PreemptiveResource::new("rt-cpu", capacity = 1)
let rx_pool = Container::new("rx-frame-pool", capacity = 256, init = 256)
let txq = PriorityStore[FrameRef]::new("txq", capacity = 128)

env.spawn("ecat-cycle", fn(ctx) {
  loop {
    with rt_cpu.request(priority = -10, preempt = true) {
      run_cycle()
      ctx.charge(kappa.ecat_cycle)
    }
    yield ctx.timeout(1.ms)
  }
})

env.spawn("northbound-storm", fn(ctx) {
  loop {
    with rt_cpu.request(priority = 5, preempt = false) {
      publish_burst()
      ctx.charge(kappa.northbound_publish)
    }
    yield ctx.timeout(100.us)
  }
})
```

资源层验收：

1. capacity、queue length、preemption count 必须可观测。
2. resource event 必须进入 trace。
3. 等待资源时可以与 timeout / fault / cancellation 做 `AnyOf`。
4. `PreemptiveResource` 的抢占必须显式产生 interrupt/cancel 事件。
5. Resource 不得调用真实时间或 OS 调度器。

### 7.5 `lockwire/observe`

观测层提供结构化 hook，而不是 monkey patch：

```moonbit
pub trait Probe {
  on_schedule(ev : EventMeta) -> Unit
  on_process_begin(ev : EventMeta) -> Unit
  on_process_end(ev : EventMeta, result : EventResult) -> Unit
  on_resource_change(res : ResourceMeta) -> Unit
  on_frame_submit(tx : TxEvent) -> Unit
  on_frame_deliver(rx : RxEvent) -> Unit
  on_fault(f : FaultEvent) -> Unit
  on_charge(c : ChargeEvent) -> Unit
}

pub trait TraceSink {
  write(event : TraceEvent) -> Unit
}

pub trait MetricSink {
  emit(metric : MetricPoint) -> Unit
}
```

分层纪律：

```text
lockwire/observe:
  记录事件、帧、资源、调度、故障、κ charge
  不解释协议语义

协议包 / fieldbus-core / spec:
  消费 trace
  给出 WKC verdict、ESM verdict、CiA402 verdict、zenoh liveness verdict
```

### 7.6 场景层验收

S1 场景层最小验收：

1. `run_until_time`、`run_until_event`、`step`、`peek` 行为稳定。
2. `Timeout`、手动 `Event[T]`、`ProcessHandle[T]` 都可被 `AnyOf/AllOf` 等待。
3. 一个 scenario 在 native-sim 与 wasm-sim 下产生相同 digest。
4. 一个 resource contention 场景可复现 queue length、utilization、preemption count。
5. 一个 probe 既能写 trace，也能给 wasm timeline viewer 提供事件流。
6. 所有 scenario API 均不依赖协议包、OS 能力或环境随机数。

### 7.7 对底层内核的约束

场景层不得改变以下底层纪律：

1. `VTime` 与 clock domain 类型化，不暴露裸数字时间作为公共 API。
2. 同刻事件仍由 Channel/FIFO/causal/program-order 约束后，再由 seed 抽合法线性扩展。
3. Medium 家族不被 Resource 替代；Resource 只表达节点内部资源。
4. trace 仍是 truth point，Probe 不得产生“只在 UI 里存在”的事实。
5. real/embedded profile 默认不引入 scenario/resource/observe，除非作为可裁剪调试构型显式启用。

---

## 8. Trace / Recording / Replay

### 8.1 trace 的角色

Trace 不是 debug log。它是：

```text
仿真 truth
回放 input
真机取证 artifact
差分 oracle input
CI golden output
浏览器可视化数据源
复杂场景调试与单步执行依据
```

### 8.2 记录点法则

规范栈命名如下：

| 栈名 | 组合 | 记录的真值 |
|---|---|---|
| 取证栈 | `Fault(外) ∘ Recording(内贴 Medium)` | 线上真值，适合 E2/forensics |
| 压测栈 | `Recording(外) ∘ Fault(内)` | 应用视角，适合调试 |
| 回放栈 | `Replay(trace)` | 轨迹驱动的确定性输入 |
| 网关栈 | `Recording(SouthMedium) + Recording(NorthMedium) + κ-interference` | 南北双介质加干扰记账 |
| 浏览器栈 | `Recording(SimMedium) → wasm event stream` | 可视化、教学、复现实验 |

### 8.3 trace schema

最小事件字段：

```yaml
event_id: u64
parent_id: u64 | null
vtime_ns: i128
clock_domain: string
raw_ns: i128
node_id: string
medium_id: string
channel_id: string
direction: tx | rx | fault | tick | charge | process | resource | probe | meta
frame_ref: optional
payload_digest: optional
rng_step: u64
seed: u64
backend: native-sim | wasm-sim | native-real | replay
```

建议格式：

- 主格式：pcapng，便于 Wireshark/tshark 生态。
- sidecar：VTime、clock domain、RNG step、κ charge、scenario metadata。
- CI digest：稳定文本或二进制摘要，用于 native/wasm/replay 逐字节或规范化比较。

---

## 9. Fault 与场景层

### 9.1 Fault 原语

```text
drop
reorder
dup
corrupt
latency
clock-skew
partition
heal
session-drop
late-join
buggify
background-load
```

Fault 原语的语义由 Medium 解释：

| 原语 | Ethernet/Fabric | CAN/ArbitratedBus | P2P/Serial |
|---|---|---|---|
| corrupt | FCS 失败或 payload 损坏 | 错误帧、重传、TEC/REC 变化 | 字符错误、帧错、超时 |
| drop | 帧消失 | 仲裁扰动或错误注入，不等价静默丢包 | 字节/帧丢失 |
| reorder | 交换网可能 | 非法，介质应拒绝 | 通常非法或仅在上层 buffer 表达 |
| dup | 交换网可能 | 受控重传 | 受控重发 |
| partition/heal | 分组隔离/恢复 | 通常不适用 | 点对点断链/重连 |

### 9.2 能力向量触发故障词汇

```text
partitionable = true
  -> Partition / Heal / RouterCrash / SessionDrop / LateJoin 可用

bounded_delay = false
  -> 只给随机包络 + liveness，不给 worst-case bound

total_order = false
  -> trace conformance 不能要求全序强相等
```

Lockwire 不判断协议语义，只由 scenario/fault layer 根据能力声明解锁对应故障脚本。

### 9.3 swarm

Swarm campaign 输入：

```yaml
seed_space: [0..N]
scenario: boot_3_nodes | segment_cycle | partition_heal | replay_trace
fault_profile: none | light | aggressive | liveness
cost_model: zero | wcet | sampled
backend: native-sim | wasm-sim
medium: p2p | segment | fabric-min | arbitrated
```

输出：

```text
trace digest
rng step digest
coverage
fault hit map
liveness/safety verdict
shrunk seed, if failed
scenario checkpoint, if enabled
```

### 9.4 场景式故障测试

v1.2 后，fault campaign 不再只是“对 Medium 注入故障”，而是可以与 Actor、Resource、Event 组合：

```text
race(command_ack, fault_detected, timeout)
resource_exhaustion(rx_pool, until=50.ms)
preempt(rt_cpu, by=northbound_storm)
partition(fabric, groups=[A,B], heal=80.ms)
```

推荐写法：

```moonbit
let ack_or_timeout = env.any_of([
  gateway.applied(seq),
  gateway.rejected(seq),
  env.timeout(10.ms),
  fault_bus.detected(),
])

match env.run_until_event(ack_or_timeout) {
  Applied(cycle_id) => assert(cycle_id <= expected)
  Rejected(reason) => assert(reason == ExpiredCommand)
  Timeout => fail("command not resolved")
  FaultDetected(f) => assert(f.severity <= Expected)
}
```


---

## 10. 介质家族

### 10.1 PointToPoint

用途：UART、serial、Modbus RTU、点对点 TCP、zenoh-over-serial 的传输底座。

语义：

```text
字节/帧流
延迟 / 丢损 / 损坏
framing discipline 下沉
t3.5 静默定界 = 时间即帧界
```

MVP 首选 P2P，因为它最薄，适合先证明 PDES 内核。

### 10.2 SegmentInterpreter

用途：EtherCAT-like segment、on-the-fly processing、线序遍历。

语义：

```text
按拓扑线序遍历
每站点在途读写 FrameWindow
累加端口延迟
不解释寄存器语义
DC latch 由设备模型或 clock 层表达
```

VirtualBus 迁移为 SegmentInterpreter 前，应作为回归网冻结。

### 10.3 SwitchedFabric

用途：Modbus TCP、PROFINET RT 后续、普通 TCP/UDP、zenoh TCP/UDP 传输绑定。

MVP 可先做 minimal fabric：

```text
延迟
丢失
乱序
分组隔离 / heal
```

完整版本再加：

```text
每端口优先级队列
背景流量发生器
netload 丢帧
IRT 红绿相位离线表
```

### 10.4 ArbitratedBus

用途：CAN/CANopen、CAN-FD 后续。

语义：

```text
非抢占优先级仲裁
帧级时长计算，而非逐位仿真
位填充以公式估计或保守界表达
错误帧 + 自动重传
TEC/REC 错误禁闭状态机
bus-off / recovery 场景
```

保真边界必须写进 experimental frame 声明。

---

## 11. 多后端执行矩阵

### 11.1 backend profile

| Profile | 包含 | 禁止 | 典型命令/用途 |
|---|---|---|---|
| `sim-native` | core/clock/trace/fault/sim | os/hal/ffi | CI、swarm、oracle、大规模仿真 |
| `sim-wasm` | core/clock/trace/fault/sim/wasm | os/hal/ffi/raw nic/zenoh-pico | 浏览器 demo、文档、教学 |
| `real-linux` | core/clock/trace/os | sim 可选、heavy UI | raw socket、TAP、SocketCAN、pcapng 工具 |
| `real-embedded` | core/clock/hal | sim/wasm/heavy trace parser | ThreadX/HPM/bare-metal 真机运行 |
| `replay` | core/clock/trace/sim | real I/O | 轨迹回放、回归 |
| `fault-campaign` | core/clock/trace/fault/sim | real hot path | 故障注入与 swarm |

### 11.2 native/wasm 差分

常驻 CI：

```text
moon test --target native,wasm --seed-pool seeds.txt
```

同 seed 要求：

```text
trace digest 一致
rng step digest 一致
event count 一致
state digest 一致
```

允许差异：

- wall-clock 耗时不同。
- 浏览器 UI 展示帧率不同。
- pcapng 外层容器 timestamp 可规范化。

不允许差异：

- VTime 序列不同。
- RNG 步数不同。
- event ordering 不同。
- payload digest 不同。

### 11.3 embedded native 直跑

嵌入式 profile 的规则：

1. 默认只带 `core + clock + hal`。
2. Recording 可作为可裁剪轻量设施；Fault 默认不进生产热路径。
3. 不带 PDES 内核、浏览器 UI、pcapng heavy parser。
4. κ 标定可从 PMU/mcycle/硬件计时器采样，再导出给 sim。
5. 北向非实时任务低优先级；干扰通过 κ 记账，不能隐形影响控制环。

---

## 12. 迁移轨

### 12.1 strangler 策略

唯一直接碰 moonecat 主干的动作：

```text
旧 Nic 调用面 → NicMedium 适配器 → 新 Medium
```

目标：

1. moonecat 主干零改动跑通全部现有测试。
2. ETG.1500 Class B 基线零回归。
3. `ETH_P_ETHERCAT` 等硬编码过滤从通用层移除。
4. VirtualBus 冻结，只修 bug，不增新功能。
5. SegmentInterpreter 与 VirtualBus 对同一轨迹做逐事件差分。

### 12.2 差分纪律

```text
trace_real → ReplayNic → VirtualBus          → logical_trace_A
trace_real → ReplayNic → SegmentInterpreter  → logical_trace_B
compare(logical_trace_A, logical_trace_B)
```

分歧归类：

- 旧 VirtualBus 模型缺陷。
- 新 SegmentInterpreter 模型缺陷。
- trace schema 缺字段。
- 协议侧解释差异。
- 真实采集噪声或时间归一化问题。

不得用“模拟差异”笼统吞掉分歧。

---

## 13. 验证与 CI

### 13.1 S0：内核级验收

每个 Medium 都要跑：

1. 同 seed 双跑 digest 逐点一致。
2. RNG 步数对齐。
3. 因果/FIFO/程序序 property test 通过。
4. FrameState 生命周期测试通过。
5. alloc/event、events/s、copy/frame 基准入库。

### 13.2 S1：场景层验收

场景层必须证明自己不是普通测试 DSL，而是确定性仿真程序：

1. `run_until_time / run_until_event / step / peek / checkpoint` 输出稳定。
2. `Event[T] / Timeout / ProcessHandle[T] / AnyOf / AllOf` 可组合。
3. 一个资源竞争场景能稳定复现 queue length、utilization、preemption count。
4. 一个 probe 同时能驱动 trace digest 与 wasm timeline。
5. native-sim 与 wasm-sim 对同一场景 digest 一致。

### 13.3 S2：后端差分

```text
native-sim × wasm-sim × seed pool × medium matrix
```

最低矩阵：

| Medium | native-sim | wasm-sim | replay |
|---|---:|---:|---:|
| P2P | 必须 | 必须 | 必须 |
| Segment toy | 必须 | 必须 | 建议 |
| Fabric minimal | 建议 | 建议 | 建议 |
| Arbitrated skeleton | 后续 | 后续 | 后续 |

### 13.4 S3：记录/回放

验收：

1. `Recording(SimMedium)` 产出 trace。
2. `Replay(trace)` 再跑，digest 一致。
3. `Recording(RealMedium)` 可被 replay ingest。
4. pcapng 能被 Wireshark/tshark 解析，sidecar 能恢复 VTime/domain 信息。

### 13.5 S4：迁移回归

验收：

1. moonecat 现有测试经 NicMedium 适配器通过。
2. ETG.1500 Class B 相关基线不回退。
3. VirtualBus 与 SegmentInterpreter 至少一条真实录制轨迹差分归零或分歧归类完成。

### 13.6 S5：演示验收

OSC/README demo：

```text
seed = 42
topology = master + 3 nodes
backend = native-sim / wasm-sim / replay
fault = delay + drop + corrupt
output = same digest + browser timeline
```

展示内容：

- 拓扑图。
- 时间轴。
- send / medium delay / receive / fault / replay marker。
- seed 输入复现。
- native/wasm digest 对比。

---

## 14. OSC/MVP 切片

### 14.1 申报标题

```text
Lockwire: A Deterministic Run-Test Substrate for MoonBit
```

中文：

```text
Lockwire：面向 MoonBit 的确定性测跑一体运行底座
```

### 14.2 MVP 不承诺完整 Isochronon

MVP 做：

1. `lockwire/core`：Frame/FramePool/FrameRef/Endpoint/Medium/Reactor/TransportError。
2. `lockwire/sim`：确定性事件队列、seeded tiebreak、P2P medium。
3. `lockwire/scenario`：SimEnv、Event、Timeout、ProcessHandle、AnyOf/AllOf、run/step/peek/checkpoint。
4. `lockwire/trace`：Recording/Replay/digest，至少自有 trace；pcapng adapter 作为亮点。
5. `lockwire/fault`：drop/delay/corrupt/dup/reorder 基础故障。
6. `lockwire/resource`：Resource/Container/Store 最小实现；PreemptiveResource 可作为 stretch。
7. `lockwire/observe`：Probe/TraceSink/MetricSink 最小 hook。
8. native/wasm 同 seed 差分。
9. 一个 toy segment demo 或 p2p network demo。
10. 浏览器 wasm timeline viewer。
11. CI、README、API 文档、mooncakes 发布。

MVP 不做：

1. 完整 EtherCAT/CANopen/zenoh 协议栈。
2. 真机 ThreadX 完整 port。
3. Object Contract / MPST / Concord 静态协议工件。
4. PROFINET、CAN 完整错误模型。
5. CTT-via-TAP 完整认证桥。

### 14.3 MVP 阶段

| 阶段 | 内容 | 完成判据 |
|---|---|---|
| M0 Skeleton | 包拆分、README、示例骨架、CI skeleton | `moon test` 可跑；文档能解释测跑一体 |
| M1 Core+P2P | Medium/Reactor/Channel/PDES MVP/P2P | 同 seed 双跑一致；events/s 基准入库 |
| M2 Scenario/Event | SimEnv、Event、Timeout、ProcessHandle、AnyOf/AllOf、step/peek | 一个复杂场景能 run_until_event、单步、checkpoint |
| M3 Trace+Replay | Recording/Replay/digest/golden trace + Probe 最小 hook | 录制→回放 digest 一致；probe 可写 timeline event |
| M4 Fault+Resource | delay/drop/corrupt/dup/reorder + Resource/Container/Store | fault campaign 与 resource contention 可复现；失败 seed 可报告 |
| M5 Native/Wasm Diff | native-sim 与 wasm-sim 同场景 | trace digest 一致；浏览器 demo 可打开 |
| M6 Segment Toy | EtherCAT-like segment demo，不含协议语义 | 线序遍历、在途窗口、端口延迟可视化 |
| M7 Packaging | mooncakes、README、API docs、examples | 可被第三方安装、运行、复现实验 |

---

## 15. 长线路线图 L0–L5

| 阶段 | 内容 | 完成判据 |
|---|---|---|
| **L0 内核立骨** | core traits、Endpoint、Channel、FrameState、PDES MVP、P2P | S0 在 P2P 全绿；native/wasm digest 一致；events/s 基准入库 |
| **L1 场景闭环** | scenario/event/resource/observe 最小闭环、trace/replay、native/wasm CI、浏览器 demo | 复杂场景可 run/step/replay；Recording→Replay 一致；wasm timeline 可展示 |
| **L2 迁移轨** | NicMedium 适配器、PI 资产迁移、VirtualBus 冻结 | moonecat 测试零改动通过；ETG.1500 基线不回退 |
| **L3 厚介质** | SegmentInterpreter、moonecat-esc Endpoint、端口延迟接 clock | 一条真实录制轨迹回放；VirtualBus 差分归零或归类 |
| **L4 故障与资源完整化** | clock-skew、buggify、swarm、safety/liveness、PreemptiveResource、minimal Fabric partition/heal | 分区/愈合、本地周期干扰、资源耗尽、抢占均可复现；buggify 命中边界故障打不到的路径 |
| **L5 介质扩展与真机** | SwitchedFabric 完整、ArbitratedBus、serial/SocketCAN/TAP、ThreadX/HPM | 介质 × S0 矩阵全绿；至少一个真实 I/O 后端跑通；CTT/TAP 进入后续计划 |

---

## 16. 风险与决策

### 16.1 抽象风险

| 风险 | 表现 | 防线 |
|---|---|---|
| 单 trait 化 | SegmentInterpreter 被削成普通队列 | Medium 家族特化，core 只吃最小义务 |
| 家族碎片化 | 每个介质都像独立框架 | S0 统一验收 + trace schema 统一 + Medium 最小义务 |
| 协议语义泄漏 | Lockwire 知道 WKC/ESM/SDO | litmus 守门；协议语义只在 moonecat/fieldbus-core/spec |
| wasm 误用 | 被宣传为硬实时替身 | 文档明确：wasm 只做纯模拟显示与复现 |
| real hot path 过重 | Recording/Fault/trace parser 拖慢周期 | profile 裁剪；FramePool 零拷贝；默认不带重型设施 |
| simulator 自嗨 | 模型 bug 掩盖真实问题 | Recording(real) + Replay + oracle/tap/diff |
| buggify 不可裁剪 | 真机路径残留测试逻辑 | profile/package 替换或常量折叠，L3 前定案 |
| trace 格式膨胀 | pcapng + sidecar 复杂 | MVP 先稳定 digest schema，pcapng adapter 后续增强 |
| 场景层侵入内核 | Scenario API 反向污染 PDES/Medium | scenario 只做用户层；内核只见 Event/Tx/Rx 基元 |
| Resource 替代 Medium | 用队列表达 CAN/EtherCAT 等介质语义 | Resource 只表达节点内部拥塞点；介质语义留在 Medium 家族 |
| 观测层变协议判官 | Probe 直接解释 WKC/ESM/CiA402 | observe 只采集事实；verdict 留协议/spec |

### 16.2 待裁决问题

1. `verdict/analysis` 是否完全留在协议框架侧？v1.2 建议：不进入 Lockwire，只消费 trace。
2. `buggify` 编译消除机制采用哪种？候选：profile 包替换 / provider 注入 / 依赖常量折叠。
3. trace 主格式是否首期即 pcapng？建议：MVP 先自有稳定 schema + digest，pcapng adapter 做 M4/M5 亮点。
4. wasm viewer 是否放在 `lockwire/wasm` 包内，还是单独 `lockwire-viewer`？建议：核心包只给 event stream，UI 单独仓库/包。
5. Segment toy demo 是否命名为 EtherCAT-like？建议：演示“segment medium”，避免承诺完整 EtherCAT。
6. MoonBit 下 `Process[T]` 采用哪种表达方式？候选：显式状态机、async-style process、scenario builder DSL；M2 前定案。
7. `Resource` 的 context-manager 风格如何映射到 MoonBit？候选：显式 acquire/release、with-like helper、RAII-style guard；M4 前定案。
8. `Probe` 是否允许动态注册？建议：sim/wasm 允许动态注册，embedded profile 静态编译/裁剪。

---

## 17. README/申报摘要

### 17.1 英文版

> Lockwire is a deterministic run-test substrate for MoonBit. It provides a small runtime abstraction layer where simulation, replay, fault injection, tracing, scenario execution, resource contention modeling, and real I/O are interchangeable backend configurations. The same protocol code can run against a deterministic simulator, a replay trace, a fault campaign, a native Linux I/O backend, an embedded native backend, or a browser-based wasm visualization, while preserving seed reproducibility, scenario reproducibility, and trace compatibility.

### 17.2 中文版

> Lockwire 是 MoonBit 的确定性测跑一体运行底座。它把通信介质、时间、调度、故障、trace、场景执行、资源竞争和结构化观测抽象为统一基础库，使同一份协议代码能够在仿真、回放、故障注入、真实 I/O 和浏览器 wasm 可视化后端之间切换，同时保持 seed 可复现、场景可复放与 trace 可比对。

### 17.3 一句话项目名

```text
Lockwire：用 native 获得真机执行效率，用 wasm 获得可视化与分发效率，用 scenario/replay/fault 获得复杂系统验证效率。
```

---

## 18. 依据与参照

内部依据：

- Lockwire plan v1：现状梳理与“提取·泛化·补内核”计划。
- Isochronon v3.4/v3.5：能力向量、多协议接入清单、MoonBit 落地、native/wasm 后端矩阵。
- clock-layer-v1：时钟域、VirtualClock、trace timestamp schema。
- MoonECAT → MoonFieldbus 耦合度评估：PI/PA/PD 资产分拣、零回归约束、fieldbus-core 边界。

外部先例：

- SimPy：process-based discrete-event simulation；Environment/Event/Resource/Monitoring 是 v1.2 场景层 API 的直接参照，见 <https://simpy.readthedocs.io/>。
- madsim / turmoil：运行接缝与仿真后端切换。
- FoundationDB：deterministic simulation、buggify、RNG 步数自检。
- TigerBeetle VOPR：swarm、safety/liveness、同代码测跑纪律。
- Chandy–Misra–Bryant：lookahead 与保守推进。
- Jefferson/Fujimoto：虚拟时间与 PDES。
- pcapng / Wireshark / tshark：trace 解码与外部 oracle。
