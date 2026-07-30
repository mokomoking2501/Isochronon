# 当前能力基线

本页记录 2026-07-30 `AR3-CONTRACT-CONCORD-CONFORMANCE` 完成后的代码事实。规范目标仍以
`docs/architecture/` 为准；历史任务和早期计划不能覆盖当前代码、公开 `.mbti` 与
`TASKS.md` 的证据。

## 总览

| 区域 | 当前已有 | 仍未闭合 / 不得声称 |
| --- | --- | --- |
| workspace | `isocontent`、终态 Lockwire runtime、纯 `isocontract`、封闭 Concord AST、新 `isoconformance`、`fieldbus_core`、`isoproject`、Workbench、两个本地 provider worktree | provider release split、AR4–AR7 目标 module DAG 全部完成 |
| Lockwire | lease-oriented `LinkBackend`/`LinkSession`、显式不可变 backend catalog、固定 decorator、单一 `RunTrace`、`SimulationKernel`/`MediumModel`、单链 Fault、poll scenario、有界资源、native/embedded registration | 真实 NIC/device/timing/pcap/tshark/ThreadX board；DMA/AF_XDP/完整 hot-path zero-copy |
| backend matrix | 同一协议无关 fixture 通过 simulation、replay、fault、native-contract；外部 workspace 只消费根 façade | 同一真实协议栈跨四后端的 provider 端到端闭环；真实 native backend |
| object/protocol | `ContractSet` 只含逻辑对象语义；Concord 持有唯一 closed `GlobalProtocol` 并派生 local view；`isoconformance` 对 exact trace-backed normalized facts 给出 typed verdict；旧 monitor/observer/choreography truth 已删除 | moonchor 执行 adapter、provider-owned normalization/release split、真实运行事实 |
| project/workbench | 工程文档、validation、library/manifest catalog、run plan、runner/stream、report/artifact、server/frontend | AR4 工程模型归一、AR5 provider/profile 拆分、最终 runner assignment/composition |
| live evidence | native C/FFI 资产与显式 registration、no-live readiness/plan/checker/handoff | provider connected、runtime verified、真实 NIC/device timing、pcap/tshark、板级/互操作/认证 |
| TSN/time sync | typed clock relation/cross stamp；`SimulationKernel` 可承载链路时序模型 | IEEE 802.1AS/gPTP protocol engine、BMCA、port state、hardware timestamp、servo、真实同步测量 |

## Lockwire 当前事实

终态公开运行链为：

```text
RunConfiguration
  -> LinkSession
  -> Recording
  -> Fault
  -> LinkBackend(simulation | replay | native-contract | target registration)
  -> RunTraceArtifact
```

- `lockwire/runtime` 独占 backend identity/capability/catalog、运行配置、lease ownership、
  lifecycle 和一次 session 的 backend 绑定。catalog defensive copy、拒绝重复 identity，
  digest 与声明顺序无关；registration 是 mode/clock domain 的唯一来源，
  configuration 只按 exact backend identity 选择；session prepare 后不再解析或切换
  backend。catalog/configuration identity 使用长度前缀 canonical 字段。lease 以物理
  owner token 隔离同 generation 的不同 session；abort revoke 未释放 lease，并逐项
  记录显式 loss。
- `[Recording, Fault, Backend]` 固定顺序同时进入 `RunConfiguration` canonical digest
  和 `RunTraceHeader`，composition root 不能重排。
- `lockwire/trace` 的 `RunTrace` 是唯一 mutable runtime journal；artifact、journal、
  metrics、conformance input 均是只读投影。持久 identity 使用 `isocontent` 的
  domain-separated SHA-256，不再使用 simulation fingerprint。
- `lockwire/sim` 的 `SimulationKernel` 独占 virtual time、稳定同刻排序、event id、
  seeded choice 和 `SimulationFingerprint`；Segment/Fabric/ArbitratedBus 是
  `MediumModel` concrete factory。
- fault 只有 `FaultPlan -> FaultProgram -> FaultEngine -> FaultOutcome`；compiled
  program digest 覆盖 seed、参数与 schedule，live permit 精确绑定一次 run 并只消费
  一次；Delay 通过 backend time primitive 执行，Reorder 按 TX/RX lane 隔离。
  未绑定 provider operator 的编译期扩展 fault kind 在规则构造时 fail closed。
  scenario 只有 `ScenarioProcess::poll`；resource 只保留 `CapacityPool`、
  `TokenBucket`、`BoundedQueue`。
- `lockwire/core` 已缩为 `Duration`、`BackendMode`、`SimulationFingerprint` 和
  `ChannelId`；不再拥有 Frame、Medium、Reactor、virtual clock 或 artifact digest。
- target-specific native/embedded 包只提供显式 `BackendRegistration`；根 façade
  不导出 Npcap/raw socket/STM32 具体入口。

已删除旧 `lockwire/link_session`、`live_transport`、`observe`、生产
`os/hal/reactor`、聚合 `driver`、plugin registry/smoke、平行 trace/transcript、
fault executor、virtual-time owner 和旧 sim/scenario/resource 模型。没有 deprecated、
Legacy、V2 或 compatibility alias。包边界 oracle 会拒绝重新 import 这些退休入口。

## Consumer 与过渡边界

- `isocontract` 不再依赖 Lockwire、wire/provider/binding/trace；`ContractSet`
  拥有 strict canonical JSON codec 和 typed content digest。
- Concord 不再读取 trace；唯一 `GlobalProtocol` 是
  `Send/Choice/Rec/Continue/Timeout/Fault/Parallel` 封闭 AST，local protocol
  只能由 projection 派生，并拥有独立 canonical codec/digest。
- `isoconformance` 是唯一动态判定 owner：normalized
  object/interaction/timeout-action fact 必须绑定 exact trace provenance；
  timeout action 的 matched/missing/mismatch/orphan 也由同一 verdict 输出，
  最终给出 `Pass`/`Fail`/`Incomplete`、typed violations 和 evidence refs。
- Workbench contract/protocol read model 和 runner 已迁移为消费或投影
  `ConformanceVerdict`；不再构造 ObjectMonitor/ProtocolMonitor。
- CANopen、Modbus、CIA402 scenario、MoonECAT adapter、PROFINET trace bridge 和 Zenoh
  mirror 已迁移到 `RunTrace`/typed time/`BackendMode`，通过
  `fieldbus_core/conformance_adapter` 临时完成 provider normalization。
- provider harness descriptor 已上移到 `fieldbus_core/provider_harness_contract`；
  `fieldbus_core` 仍是 AR5 才删除的协议/profile/provider 过渡 owner。
- `isoproject/plan` 暂有 project-local `RunPlanFingerprint`，仅表示 AR4 前的运行计划
  离线指纹；它不是 Lockwire runtime digest，也不是持久 artifact identity。
- manifest bundle 的既有本地 digest 仍是 AR5 的迁移对象，不能解释为 Lockwire
  backend catalog 或 `RunTrace` identity。

## 证据口径

本阶段证明：

- 全 workspace、全 target 编译；
- `ContractSet`/`GlobalProtocol` 的 owner-owned canonical codec、domain-separated
  digest 与 workspace 外 `.mbti` consumer；
- global projection/lint、exact provenance、object/message coupling、parallel
  interleaving、terminal/incomplete typed conformance；
- 同一协议无关 fixture 的 simulation/replay/fault/native-contract contract matrix；
- 独立 nested workspace 通过根公开 façade 和 `.mbti` 使用 runtime；
- target-specific registration、固定 decorator、lease lifecycle、稳定排序、故障、
  bounded resource 和退休 package 边界自动测试。

`native-contract` 不打开 NIC，`Compiled`/`ContractTested` 不等于
`LoopbackVerified`/`DeviceVerified`。所有真实 provider、NIC、设备、timing、
pcap/tshark、ThreadX board、802.1AS 和互操作 evidence row 继续保持原
`Blocked`/`Deferred` 状态。

## 状态来源

- `lockwire/runtime/`
- `lockwire/trace/run_trace.mbt`
- `lockwire/sim/kernel.mbt`
- `lockwire/fault/engine.mbt`
- `lockwire/scenario/process.mbt`
- `lockwire/resource/bounded.mbt`
- `lockwire/backends/`
- `lockwire/driver/native/backend_registration.mbt`
- `lockwire/driver/embedded/`
- `compat/lockwire_runtime_consumer/`
- `isocontract/`
- `concord/protocol_ast/`
- `isoconformance/`
- `compat/contract_conformance_consumer/`
- `docs/research/ar2-lockwire-runtime-reset.md`
- `docs/research/ar3-contract-concord-conformance.md`
- `TASKS.md`
