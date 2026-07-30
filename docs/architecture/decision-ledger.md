# 2026-07-30 架构裁决台账

本台账记录全局架构审查中用户逐项接受的 62 项裁决。状态均为 `Accepted`。它们描述目标架构；实现状态见 [当前能力基线](../status/current-capabilities.md)，执行顺序见 [迁移计划](../migration/architecture-reset.md)。

| No. | Status | 决定 | 规范落点 |
| ---: | --- | --- | --- |
| D01 | Accepted | 每个 project revision 只编译为一个不可变 `ActivatedProjectRevision`，固定工程、计划、manifest、composition 和 protocol plans。 | [project activation](project-activation.md) |
| D02 | Accepted | headless `isoproject/activation` 拥有 compiler；Workbench 只 preview/activate，consumer 只使用 plan。 | [project activation](project-activation.md) |
| D03 | Accepted | 一次编译产生一个 `ProjectInspection`，所有 endpoint read model 从它投影。 | [project activation](project-activation.md) |
| D04 | Accepted | 使用 `ProjectRevisionPin`、`BackendCompositionPin`、`ActivatedRevisionPin`、`RunnableRevisionPin`，禁止 sentinel。 | [domain model](domain-model.md) |
| D05 | Accepted | `OperationEffect` 与 `EvidenceEntry` typed 化，证据、权限和 gate 相互独立。 | [artifacts](artifacts-and-evidence.md) |
| D06 | Accepted | 一次运行只有一个 mutable `ExecutionSession` aggregate/journal，terminal 后产出 immutable artifact。 | [runtime](runtime-and-link.md) |
| D07 | Accepted | 持久和跨边界状态使用封闭 enum/newtype。 | [domain model](domain-model.md) |
| D08 | Accepted | provider-owned generic `RunnerAdapter` 驱动 protocol-neutral session core。 | [runtime](runtime-and-link.md) |
| D09 | Accepted | 删除 `fieldbus_core`，profile/provider 内容迁回 owner，不保留 re-export。 | [module DAG](module-dag.md) |
| D10 | Accepted | object semantics 与 provider/protocol binding 分离，用 provider-owned `ResolvedProviderBinding` 连接。 | [conformance](conformance.md) |
| D11 | Accepted | `isocontract` 管单对象语义；Concord 管多角色 conversation/control flow。 | [conformance](conformance.md) |
| D12 | Accepted | `GlobalProtocol` 是持久真相，moonchor 只是执行实现，删除重复 choreography contract steps。 | [conformance](conformance.md) |
| D13 | Accepted | `isocontract`/Concord 保持纯；新 `isoconformance` 消费二者和 Lockwire trace；删除 `ObserverBackend`。 | [conformance](conformance.md) |
| D14 | Accepted | profile 是独立领域模块，不建立 `profile_core`。 | [conformance](conformance.md) |
| D15 | Accepted | `GlobalProtocol` 重建为含 Send/Choice/Rec/Continue/Timeout/Fault/Parallel 的封闭 AST，LocalProtocol 由 projection 派生。 | [conformance](conformance.md) |
| D16 | Accepted | IsoProject 只存 asset requirement，不存路径/符号；删除 ProviderHarness/LockwireBackend asset kind 和 `RuntimeProfile.lockwire_backend`。 | [composition](composition.md) |
| D17 | Accepted | `TaskConfig` 与 timing 分离；`RunPreset` 选择 mode/target；selected preset 编译为 `RunProfilePlan`。 | [domain model](domain-model.md) |
| D18 | Accepted | `LinkRequirement` 与 `DeviceNode` 分离，`ResolvedLinkPlan` 显式比较 requirement/offer。 | [domain model](domain-model.md) |
| D19 | Accepted | 引入 `ApplicationDeployment`、`TaskBinding`、`ProtocolRoleBinding`；Application 只表示逻辑应用。 | [domain model](domain-model.md) |
| D20 | Accepted | Workbench 只是 adapter；activation/execution/conformance/reporting/artifacts/project lifecycle 都有 headless package。 | [workbench](workbench.md) |
| D21 | Accepted | Lockwire production 与 assurance 拆分，smoke/policy/evidence tooling 不进入生产 API。 | [boundaries](boundaries.md) |
| D22 | Accepted | 生产 seam 是 lease-oriented `LinkBackend`，装饰器顺序固定为 LinkSession→Recording→Fault→Sim/Replay/Native 并进入配置和 trace。 | [runtime](runtime-and-link.md) |
| D23 | Accepted | `MediumModel` 只用于离线 simulation；`SimBackend` 桥接；不公开 family child trait。 | [runtime](runtime-and-link.md) |
| D24 | Accepted | `SimulationKernel` 独占 VirtualClock 和 deterministic event queue，删除 VTime/core Reactor/descriptor reactor。 | [runtime](runtime-and-link.md) |
| D25 | Accepted | 运行只有一个 canonical `RunTrace` journal；replay/pcap/timeline 都是 projection。 | [runtime](runtime-and-link.md) |
| D26 | Accepted | fault 只有 `FaultPlan`→`FaultProgram`→`FaultEngine`；live 使用 `FaultPermit`；provider 可提供 bounded family operator。 | [runtime](runtime-and-link.md) |
| D27 | Accepted | scenario 是 resumable `ScenarioProcess.poll -> Ready\|Waiting\|Failed`，删除 fake spawn。 | [runtime](runtime-and-link.md) |
| D28 | Accepted | 删除 `lockwire/observe`/Observer；使用 TraceRecorder/TraceChecker/JournalProjection/MetricProjection。 | [runtime](runtime-and-link.md) |
| D29 | Accepted | resource 只保留 CapacityPool/TokenBucket/BoundedQueue；等待交给 scenario/kernel，禁止静默 clamp。 | [runtime](runtime-and-link.md) |
| D30 | Accepted | 删除通用生产 os/hal/reactor；target backend registration 直接持有设施，host mock 仅测试。 | [runtime](runtime-and-link.md) |
| D31 | Accepted | 使用显式 immutable BackendRegistration/Catalog；无 global init/plugin/dynamic scan；FaultKind 可 extenum 但无全局 handler；SemVer 管兼容。 | [composition](composition.md) |
| D32 | Accepted | 固定模块 DAG：纯 contract/protocol/conformance、provider-independent isoproject、provider composition root；删除 fieldbus_core。 | [module DAG](module-dag.md) |
| D33 | Accepted | ObjectContract 是 typed logical ValueSchema/constraint/authority/timeout，不含 payload digest 或 TraceEvent matching。 | [conformance](conformance.md) |
| D34 | Accepted | Concord Interaction 引用 typed role/contract ID；provider binding 负责 observation normalization。 | [conformance](conformance.md) |
| D35 | Accepted | CIA402 只有一份状态机真相；profile 拥有 state/rule/contracts/protocol assets，不依赖 Lockwire/binding/scenario。 | [conformance](conformance.md) |
| D36 | Accepted | `SimulationFingerprint` 与 SHA-256 `ContentDigest` 分离，使用 purpose-specific digest newtype 和 domain separation。 | [domain model](domain-model.md) |
| D37 | Accepted | `ProjectDocument` 使用一个 versioned strict codec/canonical JSON；YAML 只作 import。 | [project activation](project-activation.md) |
| D38 | Accepted | terminal run 只有一个 `RunArtifactBundle`；report/read view 是 projection；operator assurance 在外部。 | [artifacts](artifacts-and-evidence.md) |
| D39 | Accepted | 保留三种语义 composition surface，但冻结为一个含 typed subcatalog 的 `BackendComposition`，共享 generation/digest。 | [composition](composition.md) |
| D40 | Accepted | root facade 只暴露少量 deep use-case API；删除 package inventory、浅 re-export 和 source scanning。 | [module DAG](module-dag.md) |
| D41 | Accepted | `HostDiscoveryAction`、`CommissioningAction`、`RunnerAdapter` 分离；Workbench 不导入 provider。 | [workbench](workbench.md) |
| D42 | Accepted | provider manifest typed-first；canonical bytes/digest 派生；删除 embedded text roundtrip/source package/symbol。 | [composition](composition.md) |
| D43 | Accepted | 删除 LibraryRegistry/ProjectAssetRef/Kind，改为 typed `ProjectDependencies`。 | [composition](composition.md) |
| D44 | Accepted | core 使用 opaque validated object，wire DTO 分离；删除 `passes_no_live_boundary` 等自证明。 | [artifacts](artifacts-and-evidence.md) |
| D45 | Accepted | 只保留 ProjectRevisionStore、RunJournalStore、ArtifactStore；live 不自动恢复，中断固化 incomplete。 | [artifacts](artifacts-and-evidence.md) |
| D46 | Accepted | 外部副作用只由短期 exact `OperationPermit` 授权；配置/UI/evidence 不能授权。 | [artifacts](artifacts-and-evidence.md) |
| D47 | Accepted | Workbench 使用 typed shared client，不使用 runtime endpoint manifest/schema string/generic decode switch。 | [workbench](workbench.md) |
| D48 | Accepted | Workbench 顶层 read model 只有 Project、Run、Artifact、Host，并携带一致 pin。 | [workbench](workbench.md) |
| D49 | Accepted | `Rejection`、`ExecutionFailure`、`ConformanceVerdict`、`FaultOutcome` 分离。 | [domain model](domain-model.md) |
| D50 | Accepted | composition root 移出 isoproject；release units 拆为 isoproject、providers、workbench_api/server/frontend。 | [composition](composition.md) |
| D51 | Accepted | 同一 RunnerAdapter 覆盖 sim/replay/fault/native matrix；证据等级为 Compiled/ContractTested/LoopbackVerified/DeviceVerified。 | [runtime](runtime-and-link.md) |
| D52 | Accepted | 分离 Logical/Monotonic/Device/Wall time；使用 RunClockPlan/event_id；在 Lockwire 中增加可选 `ethernet/gptp`，profile/config 留在外层。 | [time and TSN](time-and-tsn.md) |
| D53 | Accepted | 文档拆为 normative architecture、ADR、current status、migration、decision ledger；旧架构只作索引，旧 Lockwire plan 标记历史。 | [architecture index](README.md) |
| D54 | Accepted | persistent document 使用 strict typed codec/canonical JSON/domain digest，不建立 universal schema，YAML 仅 import。 | [project activation](project-activation.md) |
| D55 | Accepted | provider/backend/runner/manifest/asset 均严格区分 Identity、Revision、Pin。 | [domain model](domain-model.md) |
| D56 | Accepted | 区分 ProtocolLimit、ServiceLimit、ResolvedRunBudget；不 silent clamp；为 trace terminal/loss 预留容量。 | [artifacts](artifacts-and-evidence.md) |
| D57 | Accepted | ExecutionSession 生命周期为 Prepared→Starting→Running→Draining→Terminal；terminal 精确，cancel 幂等。 | [runtime](runtime-and-link.md) |
| D58 | Accepted | backend 是 target-specific composition；生产无 unsupported fallback/stub 冒充 capability，host mock 只测试。 | [composition](composition.md) |
| D59 | Accepted | 使用 workspace 外 compatibility fixture，以 `.mbti`、SemVer、显式 interface version 验证。 | [module DAG](module-dag.md) |
| D60 | Accepted | 测试分层；生产 API 删除 PolicyReport/SmokeReport/FileFact/source scanning。 | [artifacts](artifacts-and-evidence.md) |
| D61 | Accepted | 新建窄而深的 `mokomoking2501/isocontent`，只管 canonical bytes/content digest，不建 `isochronon_core` 杂物包。 | [module DAG](module-dag.md) |
| D62 | Accepted | 按 docs→isocontent→Lockwire→contracts/conformance→IsoProject→providers/profile→Workbench→real backends/assurance 迁移；每个 seam 一任务一提交且不保留 Legacy/V2/deprecated。 | [migration](../migration/architecture-reset.md) |
