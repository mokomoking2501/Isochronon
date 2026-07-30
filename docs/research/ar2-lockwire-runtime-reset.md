# AR2 Lockwire Runtime Reset 研究

## Scope

本研究为 `AR2-LOCKWIRE-RUNTIME-RESET` 的 implementation intake。目标不是给现有
`link_session` 再增加一层 adapter，而是把 Lockwire 的运行真相收敛为一条终态链：

```text
RunConfiguration
  -> LinkSession
  -> Recording
  -> Fault
  -> LinkBackend(sim | replay | native)
  -> RunTrace
```

本阶段只处理协议无关的帧/字节传输、时间、确定性排序、故障、场景、资源、记录与
backend 替换。PDO/SDO/WKC、CiA 402、PROFINET、工程文档、provider manifest 和
runner assignment 不进入 Lockwire。真实 NIC、设备、ThreadX board、pcap/tshark 与
现场 timing evidence 继续保持独立 Blocked。

## Existing Implementation Survey

### 当前 owner 与规模

| Package | 当前职责 | MoonBit source 规模 | 裁决 |
| --- | --- | ---: | --- |
| `lockwire/core` | Duration、VTime、Frame、事件、Medium/Reactor trait、backend profile、digest | 422 行 | 缩为无运行 owner 的窄 primitive；删除 VTime、Frame 状态机、Medium/Reactor、MVP/profile 自述 |
| `lockwire/clock` | typed Instant、VirtualClock、cross stamp | 454 行 | 保留 typed clock/measurement；VirtualClock 移交 SimulationKernel |
| `lockwire/link_session` | capability negotiation、RunEpoch、lease、recording authority、live fault grant | 5,249 行 | breaking replacement 为 LinkBackend/LinkSession 终态 |
| `lockwire/link_session/adapters` | sim/record/fault/replay 的不同 concrete adapter | 2,080 行 | 替换为显式 immutable backend registrations 和固定组合 |
| `lockwire/trace` | TraceLog、Recording/Replay、Session transcript、provider fault fact、两种 pcapng | 5,647 行 | 收敛为唯一 RunTrace；其余均为 projection |
| `lockwire/fault` | FaultPlan、BoundedFaultPlan、family capability/executor | 2,492 行 | 收敛为 FaultPlan -> FaultProgram -> FaultEngine -> FaultOutcome |
| `lockwire/sim` | P2P/Segment/Fabric/Bus 离线模型和各自 event/digest | 3,525 行 | 由一个 SimulationKernel 驱动 MediumModel |
| `lockwire/scenario` | SimEnv、event、timeout、spawn | 395 行 | 替换为可恢复 ScenarioProcess.poll |
| `lockwire/resource` | Resource/Container/Store、priority/preemptive report | 1,113 行 | 只保留 CapacityPool、TokenBucket、BoundedQueue |
| `lockwire/live_transport` | extenum + `init` 注册的全局 closure arrays、Bytes send/recv、relative timeout | 305 行 | 删除 |
| `lockwire/observe` | Probe、TimelineProbe、TraceSink、MetricSink | 118 行 | 删除 |
| `lockwire/os` / `hal` / `reactor` | capability/profile/source descriptor 与报告 | 1,635 行 | 删除生产 package；target facility 由 registration 持有 |
| `lockwire/driver` | 聚合 os/hal/reactor/source descriptor | 1,155 行 | 删除聚合自述 owner；保留 target-specific driver registration |
| `lockwire/driver/native` | FramePool、Npcap/raw/UDP、FFI、source/policy/smoke report | 12,947 行 | 迁移入口为 native registration；真实 evidence 不提升 |
| `plugin_*` | virtual package/extenum/plugin smoke | 多 package | 删除旧运行选择实验 |

### 已确认的重复真相

1. `core.VTime`、`clock.VirtualClock` 与 `scenario.SimEnv` 分别推进模拟时间。
2. `trace.TraceLog`、`SessionTraceArtifact`/`SessionRecorder` 与
   `ProviderFaultFact` 分别记录运行事实。
3. `fault.FaultPlan`、`BoundedFaultPlan`、provider fault executor 与
   `FaultAdapter` 分别执行故障。
4. `core.Reactor`、`reactor` descriptor、`os`/`hal` descriptor 与
   `driver` profile 分别表达 target capability，却不拥有一次 backend lifecycle。
5. `live_transport` 以开放 ADT 配合全局 mutable handler arrays；backend 选择可被
   `init` 和链接闭包隐式改变，不满足显式、不可变、运行前冻结。

### Consumer 与删除图

| 旧 seam | 直接 production consumer | 迁移方向 |
| --- | --- | --- |
| `live_transport` | `driver/native`、`hal/embedded`、两个 fieldbus live adapter | target registration + LinkSession；删除全局 handler |
| `link_session`/RunEpoch | trace、fault provider、adapters、native、MoonECAT session adapter | RunConfiguration + BackendRegistration + LinkSession |
| Session transcript | recording/fault/replay adapters、MoonECAT session vertical slice | RunTrace + projection |
| `observe` | 仅 root facade | 删除；trace projection 取代 |
| `os`/`hal`/`reactor` | driver、embedded、provider handoff/test | registration-held facility 或 assurance fixture |
| `TraceLog`/VTime/SimDigest | Lockwire 离线模型和现有 fieldbus transitional consumers | RunTrace/typed Instant/SimulationFingerprint；不保留 alias |
| `plugin_*` | plugin smoke/cmd | 整组删除 |

`fieldbus_core` 仍是 AR5 才删除的过渡 module，因此 AR2 只迁移其 Lockwire seam
consumer，不在本阶段重新归属协议/profile 语义。

## Abstraction And Interface Proposal

### Package DAG

```text
core -> clock
core + clock + isocontent -> trace
core -> fault
core + clock + trace + fault + isocontent -> runtime
core + clock -> sim
clock -> scenario
clock -> resource
runtime + sim -> backends
runtime -> driver/native | driver/embedded
```

不得形成 `trace -> runtime -> trace` 或 `fault -> runtime -> fault` 环。

### LinkBackend 与 ownership

`LinkBackend` 是 package 内部 type-erased 的 deep module，不公开全局 registry 或
raw `send(Bytes)`/`recv() -> Bytes` compatibility surface。公共生命周期固定为：

```text
capabilities
open
acquire_tx -> TxLease
submit_tx(TxLease)
poll_rx -> RxLease?
release_rx(RxLease)
drain
close
```

lease 带 backend generation、物理 owner token、lease id、capacity、used octets、
copy path 与状态；同 generation 的跨 session lease、跨 generation、重复
submit/release、close 后操作均 fail closed。TX 进入 fault stage 前先消费外层 lease；
RX duplicate/reorder 的输出继续以 lease 形式由 session 持有，drain 必须确认 TX/RX
lease 和 fault-held frame 均已清空。abort 会 revoke 未释放 lease，并把每个 revoked
lease 与 pending fault output 记为显式 Loss 后再形成 terminal。能力只能声明
`Copied`、`PoolBacked` 或有独立 evidence 支持的 zero-copy 等级。

### 显式 registration

`BackendRegistration` 由 composition root 显式构造，持有 typed identity、interface
version、mode、clock domain、capabilities、evidence level 和 constructor。
`RunConfiguration` 只能从 catalog 中按 `backend_id` exact resolve registration，
并从 registration 派生 mode/clock domain，调用者不能另传可冲突的副本。
`BackendCatalog`：

- defensive copy；
- duplicate identity 拒绝；
- exact typed selection；
- order-independent、长度前缀 canonical digest；
- 不使用 `init`、source symbol、动态扫描、任意路径或 unsupported fallback；
- active LinkSession 创建后禁止 re-resolution/switch。

### 固定 decorator

只允许：

```text
[Recording, Fault, Backend]
```

顺序作为 `RunConfiguration` 的 canonical 字段并进入 `RunTraceHeader`。catalog 与
compiled fault program 都使用 domain-separated content digest；Fault 未启用时仍
保留固定 stage identity，只使用空 FaultProgram；composition root 无权交换阶段。

### RunTrace

唯一 journal 包含：

- header：session、configuration、backend registration、decorator order、clock domain；
- ordered typed event：backend lifecycle、lease lineage、TX/RX、fault decision、clock
  measurement、scenario transition、resource result、loss；event 必须匹配 header 的
  clock domain/backend mode，parent 必须已存在且时间不得逆行；
- content-addressed blob table；
- commit/abort terminal；
- completeness/loss summary；
- canonical content digest。

`ReplayProjection`、pcap、timeline、metrics、conformance input 只读 RunTrace，不拥有
第二份 event store。`TraceRecorder` 是 journal writer；`TraceChecker`、
`JournalProjection`、`MetricProjection` 是只读用途角色。

### SimulationKernel 与 MediumModel

`SimulationKernel` 独占 `VirtualClock`、event queue、monotonic event id、稳定排序和
seeded choice。排序键固定为：

```text
(logical_time_ns, priority, insertion_sequence, event_id)
```

`MediumModel` 对外只有 `capabilities/submit/advance/next_outcome/lookahead`。
Segment/Fabric/ArbitratedBus 为 concrete model/config，不再暴露浅 family trait。
`SimBackend` 只负责把 lease 生命周期桥接到 MediumModel。

### Fault、scenario 与 resource

- Fault：`FaultPlan` 是仅限运行前修改的 builder，compile 后冻结为含 seed、rule
  参数和 schedule 的 immutable `FaultProgram`；每次运行创建 `FaultEngine`。
  Delay 通过 backend clock/delay primitive 推进，Reorder 按 TX/RX lane 分离并交换
  相邻 frame，invalid/no-op corrupt 与未知扩展 kind fail closed。live 额外要求绑定
  backend/session/generation/program digest/max hits 的一次性 exact `FaultPermit`；
  没有 provider operator 绑定的编译期扩展 FaultKind 在 FaultRule 构造时 fail closed。
- Scenario：`ScenarioProcess.poll -> Ready | Waiting | Failed`，等待条件由 kernel
  显式恢复，不提供假 async spawn。
- Resource：只保留 `CapacityPool`、`TokenBucket`、`BoundedQueue`；超限必须返回
  Waiting/Rejected/Lost，不静默 clamp。

## Risks Resolved Or Deferred

1. 过渡 consumer 对 `TraceLog`/`VTime` 的使用已在同一提交完成语义迁移，没有
   compatibility alias。
2. native FFI 仍同时混有运行实现和 self-proof report。AR2 只保证 registration
   contract 与 no-live matrix；真实 backend/evidence 由 AR7 验收，不能因编译成功提升。
3. `BackendRegistration` 的 constructor closure 保持私有，公开面只暴露受控
   constructor 与 target package factory。
4. RunTrace canonical digest 已基于 AR1 `isocontent`，configuration、blob 与 artifact
   使用不同 content domain。
5. fieldbus 过渡 module 只消费协议无关 RunTrace/LinkSession；协议字段没有反向进入
   Lockwire，provider extraction 继续由 AR5 承接。

## Implementation Targets

1. 缩减 core/clock，建立 typed time 与 SimulationFingerprint。
2. breaking rewrite trace 为 canonical RunTrace 与 artifact/projection。
3. breaking rewrite fault 为单链 engine。
4. breaking rewrite link_session 为 lease-oriented LinkBackend、registration catalog、
   RunConfiguration、固定 decorator 和 LinkSession。
5. 建立 SimulationKernel/MediumModel 与 sim/replay/fault/native-contract registrations。
6. 改写 scenario/resource 为 poll/显式结果模型。
7. 迁移 native/embedded registration 与现有 seam consumers。
8. 删除 live_transport、observe、os、hal、reactor、旧 plugin packages、RunEpoch、
   transcript/provider-fault/平行 executor。
9. 同一 protocol-neutral fixture 覆盖 sim/replay/fault/native-contract；外部 workspace
   fixture 只依据公开 `.mbti` 消费。
10. all-target、package-boundary、fresh-eyes audit、README/TASKS 回填后单独提交 AR2。

## Implementation Outcome

AR2 按 breaking migration 完成，没有保留 deprecated、Legacy、V2 或 compatibility
alias：

1. 新 `lockwire/runtime` 建立 `BackendRegistration`、order-independent
   `BackendCatalog`、canonical `RunConfiguration`、lease-oriented `LinkBackend` 和
   run-scoped `LinkSession`。registration 是 clock domain 的唯一来源；
   configuration 只接受 `backend_id + catalog`，active session 只持有 prepare 时解析
   出的 backend。
2. `RunConfiguration` 与 `RunTraceHeader` 都记录固定
   `[Recording, Fault, Backend]`；调用者没有自定义或重排入口。
3. `lockwire/trace/run_trace.mbt` 成为唯一 runtime journal，使用不同
   `isocontent` domain 标识 configuration、blob 与 artifact。
4. `SimulationKernel` 独占 virtual time、稳定排序、event id、seeded choice 和
   `SimulationFingerprint`；Segment/Fabric/ArbitratedBus 只作为 `MediumModel`
   concrete factory。
5. fault、scenario、resource 分别收敛为单一 engine/poll/bounded vocabulary；
   Delay/Reorder 已有可观察运行语义，live permit 是 exact 且单次消费。
6. native/embedded 只暴露显式 registration；根 façade 不暴露 Npcap/raw
   socket/STM32 target-specific surface。
7. `isocontract`、Concord、Workbench 以及现有 CANopen/Modbus/CIA402/
   MoonECAT/PROFINET/Zenoh 过渡 consumer 已迁移到 `RunTraceArtifact`、typed time
   和 `BackendMode`。
8. 删除旧 `link_session`、`live_transport`、`observe`、生产 `os/hal/reactor`、
   聚合 driver、plugin registry/smoke、parallel transcript/fault/time/sim/scenario/
   resource owner；package-boundary oracle 显式拒绝这些退休 import。
9. 同一 protocol-neutral fixture 覆盖 simulation/replay/fault/native-contract；
   `compat/lockwire_runtime_consumer` 在独立 workspace 中只依赖根 façade。
10. TX/RX lease 使用物理 owner token 隔离 session；RunTrace 校验 header/event
    domain、mode、parent/时间单调性以及终态 loss count，abort 会把未消费 fault
    输出和 revoked lease 记为 loss。BackendCatalog/RunConfiguration 使用长度前缀
    canonical 字段，任意 session/clock-domain 文本不能改变 preimage 字段边界。

过渡边界没有隐藏：`fieldbus_core` 仍由 AR5 删除；`isoproject/plan` 的
`RunPlanFingerprint` 只在 AR4 前表示 project-local 离线计划；manifest catalog 的
既有本地 fingerprint 仍由 AR5 迁移。三者都不是 Lockwire persistent artifact
identity。

## Validation And Evidence Boundary

最终 closeout 记录在 `TASKS.md`。本阶段通过 all-target check、全 workspace
wasm-gc、VC x64 Lockwire/native targeted tests、外部 workspace、公开 `.mbti`、
package boundary、format、Markdown link、Hurl/lifecycle 和 diff whitespace。
`native-contract` 明确不打开 NIC。lifecycle 复用 Workbench 既有 host interface
inventory，只观察到 `enumeration_attempted=true`，同时验证
`server_opens_nic_now=false`、capture false；本任务没有连接 provider/device、收发
live frame、执行 live fault、采集 pcap/tshark、验证真实 timing/zero-copy 或运行
ThreadX board，因此所有相应 evidence row 保持原状态。

## Sources

- `docs/architecture/runtime-and-link.md`
- `docs/architecture/boundaries.md`
- `docs/architecture/module-dag.md`
- `docs/adr/0004-lockwire-runtime-backend-and-trace.md`
- `docs/adr/0005-explicit-backend-composition.md`
- `docs/migration/architecture-reset.md`
- `lockwire/core/core.mbt`
- `lockwire/clock/clock.mbt`
- `lockwire/link_session/`
- `lockwire/link_session/adapters/`
- `lockwire/live_transport/live_transport.mbt`
- `lockwire/trace/`
- `lockwire/fault/`
- `lockwire/sim/`
- `lockwire/scenario/scenario.mbt`
- `lockwire/resource/`
- `lockwire/os/`
- `lockwire/hal/`
- `lockwire/reactor/`
- `lockwire/driver/`
