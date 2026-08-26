# Isochronon 架构裁决台账

本台账记录 2026-07-30 全局架构审查的 D01–D62、2026-08-01 AR7 深入审查和
2026-08-05 EtherCAT 产品闭环审查的补充裁决。状态均为 `Accepted`。它们描述目标架构；
实现状态见 [当前能力基线](../status/current-capabilities.md)，执行顺序见
[迁移计划](../migration/architecture-reset.md)。AR7 补充的完整约束以
[真实 Backend、验证运行与 Assurance](real-backend-and-assurance.md) 为规范落点，
EtherCAT Q1–Q63 的完整约束以
[EtherCAT 与 MoonECAT 产品闭环](ethercat-and-moonecat.md) 为规范落点。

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
| D26 | Accepted, partially superseded | fault 只有 `FaultPlan`→`FaultProgram`→`FaultEngine`；旧 `FaultPermit` 由 exact `RunPermit.InjectPhysicalFault` effect 取代；provider 可提供 bounded family operator。 | [runtime](runtime-and-link.md)、[ADR-0009](../adr/0009-scoped-assurance-and-live-authorization.md) |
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
| D46 | Accepted, superseded in name | 外部副作用只由短期 exact permit 授权；canonical 名称现为 one-time `RunPermit`，配置/UI/claim/grant 不能授权。 | [artifacts](artifacts-and-evidence.md)、[ADR-0009](../adr/0009-scoped-assurance-and-live-authorization.md) |
| D47 | Accepted | Workbench 使用 typed shared client，不使用 runtime endpoint manifest/schema string/generic decode switch。 | [workbench](workbench.md) |
| D48 | Accepted | Workbench 顶层 read model 只有 Project、Run、Artifact、Host，并携带一致 pin。 | [workbench](workbench.md) |
| D49 | Accepted | `Rejection`、`ExecutionFailure`、`ConformanceVerdict`、`FaultOutcome` 分离。 | [domain model](domain-model.md) |
| D50 | Accepted | composition root 移出 isoproject；release units 拆为 isoproject、providers、workbench_api/server/frontend。 | [composition](composition.md) |
| D51 | Accepted, partially superseded | 同一 RunnerAdapter 覆盖 sim/replay/fault/native matrix；旧全局证据等级由 ADR-0009 的 scoped assurance 取代。 | [runtime](runtime-and-link.md)、[ADR-0009](../adr/0009-scoped-assurance-and-live-authorization.md) |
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

## 2026-08-01 AR7 补充裁决

下表按不变量合并记录 interview 问题；不是删减范围。每项的字段、顺序、边界和首个目标详见规范正文。

| ID | Status | 决定 | 规范落点 |
| --- | --- | --- | --- |
| A01 | Accepted | Lockwire 继续只拥有 transport/time/order/fault/scenario/trace/backend；802.1AS 可作为协议中立 Ethernet/time-sync 子系统，工业 profile 留在外层。 | [AR7 boundary](real-backend-and-assurance.md#边界与原则)、[time](time-and-tsn.md) |
| A02 | Accepted | `VerificationRun` 与 `ProductionRun` 是 application purpose；前者可 bootstrap，后者需 exact grant；两者都不改变 Lockwire mode。 | [run purpose](real-backend-and-assurance.md#运行目的与准入) |
| A03 | Accepted | 删除全局 evidence ladder/`DeviceVerified`；使用 scoped signed claim、policy、assessment、grant 和 revocation/supersession。 | [assurance](real-backend-and-assurance.md#scoped-assurance)、[ADR-0009](../adr/0009-scoped-assurance-and-live-authorization.md) |
| A04 | Accepted | 所有 live run 另需 one-time exact `RunPermit`；effect 是六成员封闭集合，首次 identity action 只允许 open/transmit/volatile mutation。 | [permit](real-backend-and-assurance.md#外部副作用与-runpermit) |
| A05 | Accepted | 独立 verifier 无 NIC、持有独立签名入口；runtime/provider/Workbench 不得签 claim 或 self-verify。 | [verifier](real-backend-and-assurance.md#独立-verifier) |
| A06 | Accepted | 保持三个 storage port，用 immutable project record、framed journal、CAS、staging/commit、recovery/GC 深化基本文件系统；SQLite 只可作索引。 | [file storage](real-backend-and-assurance.md#文件存储) |
| A07 | Accepted | 分离 static `BackendRegistration` 与 pre-run `ResolvedBackendBinding`；provider 声明 `ExecutionRequirements`，删除 concrete route duplication，active session 禁止切换。 | [composition](real-backend-and-assurance.md#backend-composition-与冻结绑定) |
| A08 | Accepted; V1B host preflight implemented | 深化现有 `native.npcap`，不复制 backend；Npcap 保持 `Copied`，lease 显式 capacity/logical/wire/tailroom，Ethernet 可原地 pad。V1B又分离offline observation与bindable facts，抽出identity/full-run共享fixed host target；no-open preflight只observe/hash/resolve，link Down typed拒绝且不授权open。 | [link I/O](real-backend-and-assurance.md#link-io-语义) |
| A09 | Accepted | RX 使用 `RxObservation` 和 absolute deadline；TX 区分 submitted/accepted/capture，方向可 Unknown；handle single-owner、cleanup 幂等且失败固化 Incomplete。 | [link I/O](real-backend-and-assurance.md#link-io-语义) |
| A10 | Accepted | Npcap 使用 secure fixed DLL identity、`pcap_create` activation、DLT_EN10MB gate、官方 `MIB_IF_ROW2` interface/MAC observation；删除固定/可覆盖 source MAC。 | [Npcap](real-backend-and-assurance.md#windowsnpcap-backend) |
| A11 | Accepted | 首个 target 固定为 `以太网 2` 对应 GUID/permanent MAC 的 Windows/Npcap/MoonECAT 专用链路；read-only intake 不构成 live authorization/evidence。 | [target](real-backend-and-assurance.md#首个验证目标) |
| A12 | Accepted | MoonECAT 支持多 `DeviceProfile` 的 closed-world catalog；ESI typed converter candidate→preview→activate，ProjectDocument 保持 provider-neutral。 | [MoonECAT profile](real-backend-and-assurance.md#moonecat-profile-与-operation) |
| A13 | Accepted | `ProviderDeviceInstanceBinding` 固定 DeviceNode/role/profile/placement/config；首个 action 改为 bounded typed `inspect-bus-identity`，完整匹配有序 topology。 | [MoonECAT operation](real-backend-and-assurance.md#moonecat-profile-与-operation) |
| A14 | Accepted | serial 可选但 observed serial 必须保存；claim 区分 UnitIdentity 与 ModelAndTopology；ESI 不是 live/vendor-authenticated evidence。 | [MoonECAT identity](real-backend-and-assurance.md#moonecat-profile-与-operation) |
| A15 | Accepted | MoonECAT integration 负责 own-TX echo 分类和 EtherCAT result/assurance；Lockwire 记录全部 frame 且不含 EtherCAT 语义。 | [MoonECAT operation](real-backend-and-assurance.md#moonecat-profile-与-operation) |
| A16 | Accepted | VerificationRun 同时持有 backend/capture cooperative lease；dumpcap stdout pcapng、固定界限/filter/tool identity，零 drop/无 truncation/全部消费。 | [capture](real-backend-and-assurance.md#capture-与-packet-correlation) |
| A17 | Accepted | pcap direction 可 Unknown，关联靠 canonical frame/ordinal/trace relation；跨 clock 不相减；tshark 与 provider raw decoder 交叉不一致即失败。 | [correlation](real-backend-and-assurance.md#capture-与-packet-correlation) |
| A18 | Accepted | RunTrace/RunArtifact 是 run truth；pcapng 是独立 CAS evidence blob，不能单独成为 replay authority。 | [capture truth](real-backend-and-assurance.md#capture-与-packet-correlation) |
| A19 | Accepted | 固定 live lifecycle 为 permit/lease→capture→environment→backend/provider→terminal→capture→bundle→verifier→assessment/claim；permit 消费后所有失败都提交 Incomplete。 | [lifecycle](real-backend-and-assurance.md#生命周期与失败工件) |
| A20 | Accepted | Workbench 使用同一 headless application，分别显示 configured/permit/capture/run/assessment/claim/grant/artifact，无全局绿灯或 override。 | [Workbench](real-backend-and-assurance.md#headless-application-与-workbench) |
| A21 | Accepted | provider integration 迁入各协议栈 `isochronon_provider`；实验阶段无根 re-export，PROFINET/其他 stack 同规则。 | [module ownership](real-backend-and-assurance.md#embeddedprofinet-与-8021as) |
| A22 | Accepted | embedded 使用同一 canonical artifacts 和基本文件系统，预留空间、运行中不 GC、不恢复 live；独立 wire evidence 由 AR7EV 验收。 | [embedded](real-backend-and-assurance.md#embeddedprofinet-与-8021as) |
| A23 | Accepted | 802.1AS 真实 measurement/timestamp/servo/port assurance 独立为 AR7T，不能由 Npcap/MoonECAT identity claim 推导。 | [802.1AS](real-backend-and-assurance.md#embeddedprofinet-与-8021as) |
| A24 | Accepted | AR7 拆为 no-live architecture/implementation、独立 hardware evidence、Production gate、embedded、PROFINET、802.1AS；一任务一提交且 breaking migration 无兼容层。 | [migration](../migration/architecture-reset.md) |
| A25 | Accepted | MoonECAT SafeOp/PDO 语义全部留在 stack-owned integration；root 只组合 public asset identity/digest，不解析 ESI/PDO/SDO/WKC。 | [SafeOp/PDO](real-backend-and-assurance.md#moonecat-safeoppdo-扩展) |
| A26 | Accepted | 首次 PDO target 固定 exact 用户 ESI、position 0、station 0x1001、SafeOp、4 ms/1000 cycles，只读 TxPDO；不进入 OP/DC/reconnect/output/CiA 402 写路径。 | [SafeOp/PDO](real-backend-and-assurance.md#moonecat-safeoppdo-扩展) |
| A27 | Accepted | WKC 单次 mismatch 必须记录并使 WKC scope 失败，但允许 PDO 观测继续；连续 3 次 mismatch 才中止 operation。 | [SafeOp/PDO](real-backend-and-assurance.md#moonecat-safeoppdo-扩展) |
| A28 | Accepted | link I/O、SafeOp PDO、WKC、DC、CiA 402 使用独立 atomic scopes；任一 scope 不得推导其他 scope 已验证。 | [SafeOp/PDO](real-backend-and-assurance.md#moonecat-safeoppdo-扩展) |
| A29 | Accepted | SafeOp asset/config 只允许运行前切换；embedded bundle 本身是 no-live composition fact，不构成 permit、assessment、claim 或硬件证据。 | [SafeOp/PDO](real-backend-and-assurance.md#moonecat-safeoppdo-扩展) |
| A30 | Accepted | 一次性 SafeOp provider operation 使用 operation-only deployment：`TaskBinding` 保留 timing/link/backend 但不绑定 protocol role，因此 `RunProfilePlan` 有零 `RunnerAssignment`；工程仍保留 exact protocol role 供 provider/device binding 所有权校验，operation 由 composition/verification request/permit 单独选择，不能伪造成持续 runner。 | [SafeOp/PDO](real-backend-and-assurance.md#moonecat-safeoppdo-扩展) |

## 2026-08-05 EtherCAT 产品闭环裁决

下表按主题把 Q1–Q63 全量归并为 E01–E10。问题编号是访谈追溯范围，不表示可以省略
其中任一约束。

| ID | Questions | Status | 决定 | 规范落点 |
| --- | --- | --- | --- | --- |
| E01 | Q1 | Accepted, partially superseded by EA01 | 完成度拆为 Base Master Closed、optional feature pack 和 scoped evidence；implementation、现场证据与认证互不替代。 | [完成定义](ethercat-and-moonecat.md#完成定义)、[ADR-0010](../adr/0010-ethercat-master-product-closure.md) |
| E02 | Q2–Q6 | Accepted | 唯一 production path 是 IsoProject application→Lockwire LinkSession→MoonECAT provider operation；删除 MoonECAT 重复 host-native production backend、lease、capture、clock 和 evidence owner。 | [所有权与唯一生产路径](ethercat-and-moonecat.md#所有权与唯一生产路径) |
| E03 | Q7–Q14 | Accepted, first root composition implemented by ECAT2-R2 | ProjectRevision 可组合多条 EtherCAT bus；ESI/ENI/project/scan 分工明确，最终只消费 activated immutable `EtherCatNetworkPlan`；配置 command bounded 且 readback exact。首个VT EX CA20 full-run revision只消费provider template并按document digest编译project-bound plan。 | [工程输入](ethercat-and-moonecat.md#工程输入与-ethercatnetworkplan)、[ESI command](ethercat-and-moonecat.md#esi-command-与配置下载) |
| E04 | Q15–Q22 | Accepted | 完整 ESM、safe output image、exact output effect、显式 arm、故障安全回退、fresh reconnect 和单一 physical-bus owner 为 Base Master 不变量。 | [ESM 与输出安全](ethercat-and-moonecat.md#esm输出安全与-cleanup) |
| E05 | Q23–Q30 | Accepted | 双向 process image、编译期 bounded datagram schedule、per-datagram WKC、cycle-boundary publish、显式 trace loss 与分层 zero-copy 声明。 | [Cyclic PDO 与 WKC](ethercat-and-moonecat.md#cyclic-pdo-与-wkc) |
| E06 | Q31–Q37 | Accepted | Base CoE 包含 upload/download/segmented/complete access/SDO Info/Emergency/RMSM；mailbox 与 cyclic 共用 bounded scheduler，FoE/EoE/SoE 独立交付。 | [Mailbox 与 object access](ethercat-and-moonecat.md#mailbox-与-object-access) |
| E07 | Q38–Q43 | Accepted, deterministic implementation by nested `af9051f` | DC 是 capability-gated standard mode；DC、host、capture clock 分离，跨域计算需要 conversion proof，unlock 不透明降级。007只闭合register/config/readback/lock与host-link observation；hardware/wire/external timing和conversion仍由V2。 | [Distributed Clocks](ethercat-and-moonecat.md#distributed-clocks-与时间证据) |
| E08 | Q44–Q49 | Accepted, deterministic implementation by nested `c8a5294` | 同一 final MainDevice 已覆盖 A/B/A multi-model/multi-instance、full/degraded pre-run plan、per-datagram WKC、fault/cleanup/fresh-restart matrix和CopyInfo；live 多从站仍需 exact two-profile chain，active Hot Connect 未选择，output effect/soak 有独立 oracle。 | [多从站与恢复](ethercat-and-moonecat.md#多从站hot-connect-与恢复) |
| E09 | Q50–Q55 | Accepted; typed adapter by ECAT2-R3, headless operation by R3B1, server launch by R3B2, owner plan by V1A2 | MoonECAT 输出 protocol observation，profile/Object Contract 解释对象意义；Workbench仅typed adapter，共用application和bounded journal。R3B1建立exact program/config/permit-pinned no-live producer；R3B2以pre-listen exact revision、server-owned authority和独立`EtherCatVerifyRun`闭合HTTP/UI/browser，不复用Production `StartRun`。V1A2又固定Lockwire/MoonECAT/CiA 402九项owner/track expected set；no-live bundle仍为9个Incomplete、0 claim，不构成live evidence。 | [Object semantics 与 Workbench](ethercat-and-moonecat.md#object-semantics-与-workbench) |
| E10 | Q56–Q63 | Accepted | assurance atomic scope 分离；先 Windows/Npcap，再 Linux/embedded；自有从站、第三方互操作、ETG certification 和 package release 各自验收，breaking migration 无兼容层。 | [Assurance、平台和发布](ethercat-and-moonecat.md#assurance平台和发布) |

## 2026-08-24 EtherCAT Base CoE 规范复审修正

以下条目不扩张 E03/E05/E06 的产品范围，而是依据新增 ETG.1000.4/.5/.6、ETG.1500、
ETG.2100 和参考主站源码修正 owner、状态机与验收单位。详细证据见
[`ecat2-r2b-base-coe-reference-architecture-reset.md`](../research/ecat2-r2b-base-coe-reference-architecture-reset.md)。

| ID | Status | 修正 | 规范落点 |
| --- | --- | --- | --- |
| ER01 | Accepted, implemented by nested `11ec974` | `RMSM` 固定指 SubDevice 侧每个 read-mailbox SM channel 的 resilient state machine；MainDevice 正式抽象为 per-device `MailboxClientChannel`，public `Rmsm`/`MailboxSession`/`MailboxCounter`已breaking删除。 | [Mailbox 与 object access](ethercat-and-moonecat.md#mailbox-与-object-access) |
| ER02 | Accepted, implemented by nested `11ec974` | 新 mailbox message 才推进 MainDevice TX `Cnt`；同一 mailbox service message retry 复用 canonical mailbox header/payload 和相同 `Cnt`。外层 EtherCAT PDU index由scheduler/index source提供给channel并成为pending wire-step identity，transport executor不得二次分配；last observed SubDevice TX `Cnt`（MainDevice RX sequence）独立，response timeout不得盲目生成新`Cnt`重做download。 | [Mailbox 与 object access](ethercat-and-moonecat.md#mailbox-与-object-access) |
| ER03 | Accepted, implemented by nested `be2a7d2` + `cef0aab` | `EtherCatNetworkPlan` 必须固定 `PollTime` 或 `StatusBitAddr` inbox policy；`PollTime` 保存 validated positive milliseconds 与 checked canonical interval ns，runtime 从 session clock 生成 absolute deadline且不 catch-up；status-bit 模式固定 ENI `Master:MailboxStates:StartAddr` logical base、per-device bit offset、FMMU bit mapping、internal mailbox-state bitset/datagram/WKC，但不进入 application PDO input。 | [工程输入](ethercat-and-moonecat.md#工程输入与-ethercatnetworkplan)、[Mailbox](ethercat-and-moonecat.md#mailbox-与-object-access) |
| ER04 | Accepted, implemented by nested `691768f` + `cef0aab` | cyclic mailbox 的调度单位改为恰好一个 EtherCAT datagram request-response；SM status read、mailbox write/read、Repeat control read/write/ack read 分别计 action/WKC/attempted-wire，internal status-bit check 是纯状态转换。logical CoE state 可跨周期，EtherCAT datagram 不得跨周期 outstanding。 | [Mailbox 与 object access](ethercat-and-moonecat.md#mailbox-与-object-access) |
| ER05 | Accepted, channel implemented by `11ec974` and Base CoE machine by `691768f` | 每设备唯一 `MailboxClientChannel` 独占 SM/Cnt/Repeat/pending-message/wire-step truth；`MailboxDispatcher` 只路由 channel 已验证的 frame，“Mailbox Handler”只是 channel 集合+dispatcher 的 subsystem 名，不是第三个状态 owner。Base CoE machine 持有 SDO/Info/Abort 状态；Emergency 由 dispatcher 持续接收，不能依附活动 SDO callback。 | [Mailbox 与 object access](ethercat-and-moonecat.md#mailbox-与-object-access) |
| ER06 | Accepted, codec implemented by 006A and resumable consumption by `691768f` | normal/segmented/Complete Access 按实际 mailbox capacity 编码，短段保持规范最小长度；SDO Info exact 验证 opcode、`Incomplete`/`FragmentsLeft` 一致性、后续 `FragmentsLeft` 的预期递减和累计 payload plan bound。 | [Mailbox 与 object access](ethercat-and-moonecat.md#mailbox-与-object-access) |
| ER07 | Accepted, implemented by nested `cef0aab` | startup PDO download 与 cyclic/periodic SDO 共用一个 resumable Base CoE machine，但分别由 PreOp coordinator 和 cyclic scheduler 持有 lifecycle；不创建第二 transport、sleep loop 或平行协议 API。 | [ESI command](ethercat-and-moonecat.md#esi-command-与配置下载)、[Mailbox](ethercat-and-moonecat.md#mailbox-与-object-access) |
| ER08 | Accepted, 006A–008 completed; root R2 consumed final interface | P2-006 已按 codec、client channel、immutable mailbox service plan、resumable Base CoE machine、cyclic/startup integration闭合；P2-007/008已完成DC与multi-device recovery，P2-008A提供provider full-run template。P2-009现在只清residual，不延后replacement seam的危险API删除。 | [迁移计划](../migration/architecture-reset.md)、[研究](../research/ecat2-r2b-base-coe-reference-architecture-reset.md) |

## 2026-08-24 EtherCAT 全量参考架构复审修正

以下条目依据新增 ETG.1000/1020/1500/1510/1700/2000/2010/2100/2200/7010/8200
资料，对 E01–E10/ER01–ER08 的产品 target、模块 seam 和交付顺序继续收紧。详细证据见
[`ecat2-r2c-etg1500-main-device-architecture-reset.md`](../research/ecat2-r2c-etg1500-main-device-architecture-reset.md)
与 [ADR-0011](../adr/0011-etg1500-main-device-module-ownership.md)。

| ID | Status | 修正 | 规范落点 |
| --- | --- | --- | --- |
| EA01 | Accepted | `Base Master Closed` 正式替换为 `Base MainDevice Closure`，最低外部 target 固定为 ETG.1500 D(R) 1.0.2 所定义 Master Class B v1.0.0；versioned feature-ID matrix 只证明 internally traced target implementation，任何 conformance 用词另需 fresh applicable CTT pass，ETC certificate/interoperability 再独立。 | [完成定义](ethercat-and-moonecat.md#完成定义)、[ETG.1500 target](ethercat-and-moonecat.md#etg1500-target-与规范版本)、[feature matrix](ethercat-main-device-class-b-matrix.md) |
| EA02 | Accepted | MoonECAT 分为 `EtherCAT Configuration Function`、`EtherCAT MainDevice Core` 和 `Isochronon Provider Integration`；同进程部署不允许把三角色重新合成 public `runtime` truth。 | [深模块](ethercat-and-moonecat.md#moonecat-深模块与依赖方向)、[module DAG](module-dag.md) |
| EA03 | Accepted | ETG.1000 DLL/AL package dependency 固定 `coe -> mailbox -> datalink`；SII/FMMU 不属于 mailbox，CoE/FoE/EoE/SoE/AoE/VoE 不属于 protocol-neutral mailbox。006A 迁入 `coe/` 后再提交。 | [深模块](ethercat-and-moonecat.md#moonecat-深模块与依赖方向) |
| EA04 | Accepted | MainDevice 的 I/O interface 只消费 caller-owned already-running link port，不含 backend open/close、Clock/sleep、FileAccess、interface selector、buffer-pool lifecycle；删除 MoonECAT generic HAL ownership。 | [所有权](ethercat-and-moonecat.md#所有权与唯一生产路径)、[module DAG](module-dag.md) |
| EA05 | Accepted | ETG.2100 full ENI 是 bounded candidate→preview→activate 输入；当前 identity/count `ConfigurationModel` 只能称 validation summary，不能证明 full ENI import、boot/run 或 plan completeness。host compiler 可解析 XML，embedded 只消费 canonical precompiled plan。 | [工程输入](ethercat-and-moonecat.md#工程输入与-ethercatnetworkplan) |
| EA06 | Accepted | 在 006B 前插入 engineering、datalink/mailbox、link-port、MainDevice-core、legacy-runtime/optional-pack owner cutover；`runtime.Runtime`/`EtherCatEsmSession` 双 executor 和 provider 内 core implementation 不延后到 hardware evidence 后。 | [迁移计划](../migration/architecture-reset.md) |
| EA07 | Accepted | breaking owner/API cleanup 必须先于 final Workbench binding 和 V1–V3 hardware evidence；后续改变 exact executor/plan/operation/provider adapter 的提交必须重跑相关 evidence。 | [Assurance](ethercat-and-moonecat.md#assurance平台和发布)、[迁移计划](../migration/architecture-reset.md) |
| EA08 | Accepted | ETG.1510 diagnosis、ETG.1700 TSN、Motion/CiA 402、FoE/EoE/SoE、FSoE、EtherCAT P、EAP、redundancy/Hot Connect/device replacement 是独立 optional track；资料存在和代码存在都不等于 advertised support。 | [完成定义](ethercat-and-moonecat.md#完成定义)、[TSN](time-and-tsn.md#ethercat-etg1700) |

## 2026-08-24 EtherCAT 资料全集二次结构修正

以下条目依据新增 ETG.2000 SCI、完整 ENI schema/sample、ETG.1500 clause 和六个本地
MainDevice reference source，对 EA01/EA02/EA05 的 baseline/configuration pipeline 继续细化。
详细证据见
[`ecat2-r2d-complete-reference-second-architecture-review.md`](../research/ecat2-r2d-complete-reference-second-architecture-review.md)
与 [ADR-0012](../adr/0012-ethercat-configuration-pipeline-and-class-baseline.md)。

| ID | Status | 修正 | 规范落点 |
| --- | --- | --- | --- |
| EB01 | Accepted | Master Class B v1.0.0 只作 `Base MainDevice Closure` 的 versioned implementation baseline；framework 和具体 host/embedded release 不预先获得 Class B classification。 | [baseline](ethercat-and-moonecat.md#etg1500-baseline-与规范版本)、[matrix](ethercat-main-device-class-b-matrix.md) |
| EB02 | Accepted | feature 301 选择 ENI reading，online configuration 不选择；302/303/305 的现场读取正式命名为 `EtherCatNetworkObservation`，只产生 facts/diff，不产生第二份配置。 | [工程输入](ethercat-and-moonecat.md#工程输入与-ethercatnetworkplan) |
| EB03 | Accepted | Configuration Function 的 ESI/SCI/SII→ENI generation 与 Network Plan Compiler 的 activated ENI→runtime plan lowering 分成两个模块；Base 从 ENI 开始，MainDevice 不解析 engineering document。 | [深模块](ethercat-and-moonecat.md#moonecat-深模块与依赖方向)、[ADR-0012](../adr/0012-ethercat-configuration-pipeline-and-class-baseline.md) |
| EB04 | Accepted | `DeviceDescriptionBundle` 区分 ESI capability 与 SCI fixed configuration；ESI companion closure exact/digest-pinned/all-consumed；SCI self-contained、必须带 exact matching ESI pin且自身不引用 companion；禁止 arbitrary path/fallback。 | [工程输入](ethercat-and-moonecat.md#工程输入与-ethercatnetworkplan) |
| EB05 | Accepted | `network_plan` 聚合 datalink/mailbox/CoE owner 的 plan fragments，并固定 ENI Ethernet envelope、InitCmd/Cyclic/ProcessImage order/shape/WKC/retry/validation/deadline 与 optional capability gate；不复制 lower DTO。 | [深模块](ethercat-and-moonecat.md#moonecat-深模块与依赖方向)、[plan](ethercat-and-moonecat.md#工程输入与-ethercatnetworkplan) |
| EB06 | Accepted | full SII decoder 支持 optional online Configuration Function，但不成为 ENI-driven Base runtime dependency；feature 305 EEPROM read transport state machine仍是 Base Required。 | [matrix 305](ethercat-main-device-class-b-matrix.md#base-maindevice-v1) |
| EB07 | Accepted | legacy Device Emulation path 当前会设置规范禁止的 Error Indication Ack，feature 103 capability/maturity claim 降级；final MainDevice plan/normal/error/cleanup path 全部 no-ack 后才闭合。 | [matrix 103](ethercat-main-device-class-b-matrix.md#base-maindevice-v1)、[当前非声明](ethercat-and-moonecat.md#当前非声明) |
| EB08 | Accepted | 006B–006E 是 final `mailbox`/`coe`/`network_plan`/`main_device` 内部实现 slice，不形成四个 public executor/module truth；Network Plan Compiler 与 MainDevice extraction 分成独立任务。 | [module DAG](module-dag.md)、[迁移计划](../migration/architecture-reset.md) |
| EB09 | Accepted | 原始 ETG.1500 PDF 补出 OCR table 漏掉的 mandatory feature 1201；ENI CopyInfo 编译为 exact directed bit-slice graph，MainDevice 在完整有效 input 后写入下一 output image，最长两 cycle，并复用普通 output safety/effect/permit gate。 | [matrix 1201](ethercat-main-device-class-b-matrix.md#base-maindevice-v1)、[Cyclic PDO](ethercat-and-moonecat.md#cyclic-pdo-与-wkc) |
| EB10 | Accepted, completed by `cef0aab`, `934c7ef` and root R4 | `006P7`以breaking deletion完成legacy runtime owner retirement；006E先把临时SafeOp closure迁到唯一Base CoE owner，P2-009/R4再删除整个历史SafeOp provider API/project/runner/verifier/CLI与专用profile。历史CAS/claim只读保留但不再是current capability，不得恢复alias或第二executor。 | [当前owner cutover](ethercat-and-moonecat.md#moonecat-深模块与依赖方向)、[能力状态](../status/current-capabilities.md) |
