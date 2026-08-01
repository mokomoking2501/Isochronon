# 运行与链路

## RunnerAdapter

`RunnerAdapter` 是 provider-owned、协议无关 session core 可调用的执行边界。一个 adapter registration 声明：

- runner identity、interface version 和 provider identity；
- 支持的 base backend mode：simulation、replay、native，以及可用的 fault/recording decorator requirements；
- 可提供的 link/time/fault/trace capabilities；
- protocol-neutral `ExecutionRequirements`；
- `prepare/start/poll/stop/cleanup` 行为；
- observation normalization 和 artifact contribution。

同一协议核心必须通过同一 adapter seam 跨 backend matrix 运行。sim/replay/fault 通过不代表 native 或设备已验证。

registration 不携带全局 evidence rank。独立 scoped claim 可以证明 exact adapter/operation/environment，但不能由 registration 或 capability boolean 自我提升。

## ExecutionSession

`ExecutionSession` 是一次运行唯一的可变 aggregate 和 journal owner。生命周期不可逆：

```text
Prepared -> Starting -> Running -> Draining -> Terminal
```

terminal 必须是封闭结果，例如 completed、cancelled、failed、rejected-before-start、interrupted-incomplete。取消是幂等的；stop/cleanup 必须有界。进程重启后不得自动恢复 live session，未正常终止的 journal 只能固化为 incomplete artifact。

## LinkBackend

Lockwire 的生产 seam 是 lease-oriented `LinkBackend`：

```text
capabilities
open
acquire_tx
submit_tx
poll_rx
release_rx
drain
close
```

TX/RX buffer ownership、lease lifetime、copy/zero-copy 能力和错误必须显式。TX lease 分开记录 capacity、logical length、wire length 和 tailroom；RX 使用含 length/timestamp domain/optional direction/backend sequence 的 `RxObservation`。没有 DMA/AF_XDP 或等价证据时不得声称 end-to-end zero-copy。

所有 receive 使用调用者的 absolute deadline，backend 不得隐藏相对 timeout 或扩大预算。TX 分开记录 `TxSubmitted` 和 `TxAcceptedByBackend`；后者不等于 wire-completed。per-handle metadata/error 不得落在 process-global last-value 中。

固定组合顺序显式进入运行配置和 trace：

```text
LinkSession
  -> RecordingBackend
  -> FaultBackend
  -> SimBackend | ReplayBackend | NativeBackend
```

顺序是运行语义的一部分，不允许 composition root 静默重排。backend 选择只允许运行前发生。

## MediumModel 与 SimulationKernel

`MediumModel` 只服务离线模拟：

```text
capabilities
submit
advance
next_outcome
lookahead
```

`Segment`、`Fabric`、`ArbitratedBus` 是具体模型或受验证配置，不需要对外暴露浅层 family trait。`SimBackend` 把 `LinkBackend` 调用桥接到一个 MediumModel。

`SimulationKernel` 单独拥有：

- `VirtualClock`；
- deterministic event queue；
- monotonic `event_id`；
- 对同一 logical time 的稳定全序；
- seeded choices 和 `SimulationFingerprint`。

删除平行的 `VTime`、core Reactor 和 descriptor reactor 生产抽象。目标设施由 target-specific backend registration 直接持有。

## 场景与资源

场景是可恢复 process：

```text
ScenarioProcess.poll -> Ready | Waiting | Failed
```

等待由 process 与 kernel 显式表达，不提供假 async spawn。

资源模型只保留有明确运行语义的：

- `CapacityPool`
- `TokenBucket`
- `BoundedQueue`

超限必须等待、拒绝或产生显式 loss/failure，不得静默 clamp。

## Fault

故障只有一条真相链：

```text
FaultPlan -> FaultProgram -> FaultEngine -> FaultOutcome
```

live fault 还必须由 exact `RunPermit` 的 `InjectPhysicalFault` effect 授权。provider 可提供 bounded family operator。`FaultKind` 可用 `extenum` 做编译期开放词汇，但不得配合全局 handler registry；构建闭包和 Moon SemVer 负责上下游兼容。

## Trace 与 replay

运行只写一个 canonical `RunTrace` journal。记录、fault decision、backend order、buffer lineage、clock measurement、scenario transition、loss 和 terminal 都是 typed event。Replay、pcap、timeline、metrics 和 conformance input 是 projection，不是平行真相。

外部 capture pcapng 是独立 content-addressed evidence blob，不是 replay authority。由 capture 生成 `ReplayArtifact` 必须同时提供 trace、pcap 和显式 mapping。

`RunTraceArtifact` 至少含：

- header 和所有 identity/revision/composition/session pins；
- ordered events；
- content-addressed blob table；
- commit 或 abort terminal；
- completeness 和 loss summary；
- canonical digest。

`lockwire/observe` 和 `Observer` 概念被删除。按用途使用 `TraceRecorder`、`TraceChecker`、`JournalProjection`、`MetricProjection`。

Windows/Npcap、capture 和 assurance 的固定语义见 [真实 Backend、验证运行与 Assurance](real-backend-and-assurance.md)。
