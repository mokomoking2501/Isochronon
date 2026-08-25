# 当前能力基线

本页记录截至 2026-08-26 的代码事实，以及截至 2026-08-05 AR7M7V 的现场证据事实。规范目标仍以
`docs/architecture/` 为准；历史任务和早期计划不能覆盖当前代码、公开 `.mbti` 与
`TASKS.md` 的证据。

## 总览

| 区域 | 当前已有 | 仍未闭合 / 不得声称 |
| --- | --- | --- |
| workspace | `isocontent`、纯 `isoassurance` contract/trust core、终态 Lockwire runtime、纯 `isocontract`、封闭 Concord AST、新 `isoconformance`、headless `isoproject`、独立 profile/provider release、`workbench_api`、`workbench_server` 与 typed frontend；AR7V identity 与 AR7M7V SafeOp read-only PDO/WKC accepted scoped claims；AR7C exact ProductionRun claim/grant/permit gate；E5V fixed accepted graph 的只读 Workbench projection | 其他 target 与实际 production operation 现场证据 |
| Lockwire | lease-oriented `LinkBackend`/`LinkSession`、显式不可变 backend catalog、固定 decorator、单一 `RunTrace`、`SimulationKernel`/`MediumModel`、单链 Fault、poll scenario、有界资源、hardened Windows Npcap transport、bounded pcapng/correlation、固定 identity 的 Windows no-shell host process adapter；AR7V 已实跑 Npcap/dumpcap/tshark | cyclic/timing/ThreadX board；DMA/AF_XDP/完整 hot-path zero-copy；跨 NIC/多从站结论 |
| backend matrix | workspace 外 consumer 让同一 MoonECAT protocol runner registration 通过 simulation、strict replay、Fault→simulation decorator、no-live native-contract；AR7V 让 stack-owned identity operation 通过 fixed Windows/Npcap real target；AR7M7V 又让 exact SafeOp read-only PDO operation 通过同一运行入口、fixed `native.npcap`、独立 verifier 与 claim signer；ECAT2-R2 让同一 full-run ProjectRevision/template/network-plan 产生 Simulation/Replay/Fault-over-Simulation/Native 四个互斥的运行前 operation-only Runnable，但尚未执行；同一 multi-protocol project 另执行 PROFINET offline runner | 通用 cyclic/timing、断线恢复、多从站与设备互操作 |
| object/protocol | `ContractSet` 只含逻辑对象语义；Concord 持有唯一 closed `GlobalProtocol`；`isoconformance` 给出 typed verdict；`CiA402SafeOpReadonlyObservation` 固定八个只读 drive→controller contract，具体 address/codec binding 由 MoonECAT 拥有 | PDO sample 到 Object Contract 的运行时 semantic bridge 与 object-level verdict |
| project/workbench | validated `ProjectDocument`、单一 `ProjectInspection`、Activated/Runnable revision、exact assignment、三个 persistent storage ports；SafeOp operation-only project 固定 timing/link/backend/budget 且零 runner assignment，并已有 exact fresh permit/request/environment/operation/verifier/claim-issuer CLI composition；full-run project另固定exact profile/provider/manifest、四个运行前preset、run-cyclic r4与project-bound network plan，继续为零runner assignment且未执行；`VerificationRunApplication` 和 CLI/Workbench 共用 entry；一次 frozen bundle 显式固定 1..16 个 exact atomic scopes、完整 assessment set 与 per-Passed-scope claims；durable session replay preflight、file-backed bundle/assessment/claim/grant graph；AR7M7V 已提交一个 complete SafeOp live graph；AR7C production admission receipt；E5V 以启动前闭集 selector 重开 fixed accepted graph 并投影 interface/capture/assessment/claim/historical grant；Project/Run/Artifact/Host/Verification/Production Admission 六个独立 read model，无 global verified/override | full-run Workbench producer/permit/effect oracle、实际 production provider execution、现场 reconnect/timing，以及 AR7M7V graph 的 Workbench deployment selector |
| live evidence | fixed “以太网 2”/Npcap/MoonECAT identity run：24 packets、12 transactions、trace/pcap/tshark exact mapping、两个 Passed assessment、两个 Ed25519 claims；同一 fixed target 的 SafeOp run：4188 packets、1000/1000 read-only LRD payload 和 WKC exact、三个 Passed assessment、三个 Ed25519 claims | OP/RxPDO/output、DC、4 ms timing 精度、multi-slave、Linux/embedded/PROFINET、重连、互操作/认证 |
| TSN/time sync | typed clock relation/cross stamp；`SimulationKernel` 可承载链路时序模型 | IEEE 802.1AS/gPTP protocol engine、BMCA、port state、hardware timestamp、servo、真实同步测量 |

2026-08-05 接受的 [EtherCAT 产品闭环架构](../architecture/ethercat-and-moonecat.md)
定义目标而非新增当前能力。它没有把现有 SafeOp claim 扩大为 OP、output、通用 CoE、DC、
multi-slave、recovery、Workbench live control、Linux/embedded、互操作、认证或发布证据。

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
- `BackendRegistration` 只声明 mechanism/capability，不再携带全局 evidence rank；
  `HardwareZeroCopy` 也不能靠 registration 自证，后续必须用 exact scoped artifact/claim
  单独验收。

已删除旧 `lockwire/link_session`、`live_transport`、`observe`、生产
`os/hal/reactor`、聚合 `driver`、plugin registry/smoke、平行 trace/transcript、
fault executor、virtual-time owner 和旧 sim/scenario/resource 模型。没有 deprecated、
Legacy、V2 或 compatibility alias。包边界 oracle 会拒绝重新 import 这些退休入口。

## AR7 Npcap intake 事实

`lockwire/driver/native` 当前不是纯 descriptor：`NativeNpcapLiveAdapter`、
`NativeNpcapLinkSession`、`native.npcap` registration 和 Windows C stubs 已经实际调用
Npcap open/send/capture/close。该事实只证明实现路径存在，不证明本机 NIC、从站或 wire
behavior 已被本轮运行验证。

AR7B1/B2 已闭合的实现包括：

- `pcap_create -> configure -> activate`、完整 applied facts 和 `DLT_EN10MB` gate；
- restricted fixed-path Npcap DLL loader、loaded path/post-load digest；
- `MIB_IF_ROW2/GetIfEntry2` exact interface identity/MAC/media/speed gate；
- caller absolute deadline、per-handle RX metadata/original length 与 own-TX echo seam；
- bounded pcapng/correlation contract、fixed host-tool identity 和 AR7B3 native process adapter。

AR7V 已闭合一个 concrete MoonECAT identity operation/backend/capture/verifier/signing
composition 与真实运行证据；当前 Npcap 路径仍正确声明为 `Copied`，不能称
DMA/AF_XDP/end-to-end zero-copy，也不能从单次 identity run 推导 cyclic/timing 能力。

AR7M7 先完成 SafeOp executable composition：fresh request/permit 精确固定 runnable、
operation、backend binding/config、target/effects 与 link/PDO/WKC 三 scope；operation port
复用 already-open Lockwire session 调用 MoonECAT，独立 verifier 从 CAS 重开
environment/result/trace/pcap 并调用 stack-owned external join。SafeOp result `.v2` 内嵌
identity artifact，MoonECAT 先关联同次 native trace 的 identity TX/SII raw evidence，再给出
PDO/WKC disposition。

AR7M7V 随后在 verifier SHA-256
`21c0cdc667f940bc4f74117c60764c73815a6096ce1a8bc60ca1972d48d45467`
部署后执行 fresh session `ar7m7-136182921000000`，得到 complete bundle
`e3f9ab137770f8de97ea0522668a83a0b0c848e6506d8d1af314b1050876f680`。
独立 verifier/tshark 对 4188 packets、1000 个 LRD response payload 和 1000 个 WKC 做了
exact join；link/PDO/WKC 三个 scope 均为 Passed 并各有一个 Ed25519 claim。该 scoped graph
只证明 fixed “以太网 2”/VT EX CA20、SafeOp、read-only TxPDO 和本次 WKC；不证明 OP、
output、DC、4 ms timing 精度、多从站、重连、object-level CiA 402 语义或 production run。

2026-08-01 只做了 read-only intake；2026-08-03 的 AR7B1F 又以 fixed-path/digest
校验后的 Npcap loader 完成 resolved discovery，精确找到目标 NPF interface，但仍未调用
`pcap_create`。目标接口为 GUID
`{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`、permanent MAC
`C8-FF-BF-03-53-AF`；目标 ESI SHA-256 为
`B43DB4729C60F4DE54B4C769D4D0E308B0884FAE66D85BF45ECCAE4A3A417FC2`。
上述 discovery 本身未打开 NIC、未发送/捕获 frame，接口和 ESI 事实不构成 claim 或
`RunPermit`。后续 AR7V 在 fresh permit 下重新观察到 ifIndex `14`、相同 GUID/LUID/MAC、
link up 与 100 Mbps，实际执行 12 个 MoonECAT identity transaction，保存 24-packet
pcapng，并由独立 verifier/tshark 产生两个 exact claims。AR7M7V 又在 fresh environment 中
观察到漂移后的 ifIndex `11`，但 GUID/LUID/MAC、link up、100 Mbps 和 fixed tool/DLL identity
仍 exact 匹配；接口索引不是跨运行不变 identity。identity 结果见
[`ar7v-windows-moonecat-device-evidence.md`](../research/ar7v-windows-moonecat-device-evidence.md)。
SafeOp 结果见
[`ar7m7v-moonecat-safeop-hardware-evidence.md`](../research/ar7m7v-moonecat-safeop-hardware-evidence.md)。

## Consumer 与 provider 边界

- 新 `mokomoking2501/isoassurance` 只拥有 exact policy/ref、四态 assessment、
  Ed25519-v1 scoped claim verification、accepted/test-only trust、signed
  revocation/supersession、deterministic short-lived grant 和
  Verification/Production assurance admission。它不依赖 project/protocol/capture/fs/
  Workbench/NIC，也不公开 signer/private-key API。policy canonical schema v2 将
  runnable-independent claim requirements 与 admission scope 分离，derive grant 才绑定
  exact runnable，并拒绝未消费 claim/disposition。AR7VF 已在固定“以太网 2”target
  的 concrete policy 下产生 link/identity 两个 accepted claims；AR7C 已从 file CAS
  重开该 exact graph，派生 60 秒 grant、消费独立 5 秒 ProductionRun permit 并产生
  immutable receipt。这只闭合 identity admission seam，仍不等于实际 production
  provider operation、cyclic/timing 或其他 target evidence。
- 全局 backend/project evidence rank 已从 Lockwire/IsoProject 删除。`RunPermit` 使用六成员
  closed effect set，固定 purpose、activated/runnable、subject、backend/binding/config、
  target、expiry 和 nonce，并在 provider/runner admission 前 exact one-time consume；
  `RunnableRevision` 不携带 permit，`AssuranceGrant` 也不授权 external effect。
  AR7B3 将 session identity 固定为 permit nonce，并在 lease 前后查询持久 journal；重启后
  重建同 nonce permit 也在消费前拒绝。消费前只写 authorization audit，消费后的 execution/
  cleanup/pre-freeze persistence failure 固定一个 Incomplete terminal bundle。signed disposition
  只能处置同一 verifier 的 claim，supersession 必须点名同 scope/policy/verifier 的 exact
  newer replacement，不能退化为 latest-wins。

- `isocontract` 不再依赖 Lockwire、wire/provider/binding/trace；`ContractSet`
  拥有 strict canonical JSON codec 和 typed content digest。
- Concord 不再读取 trace；唯一 `GlobalProtocol` 是
  `Send/Choice/Rec/Continue/Timeout/Fault/Parallel` 封闭 AST，local protocol
  只能由 projection 派生，并拥有独立 canonical codec/digest。
- `isoconformance` 是唯一动态判定 owner：normalized
  object/interaction/timeout-action fact 必须绑定 exact trace provenance；
  timeout action 的 matched/missing/mismatch/orphan 也由同一 verdict 输出，
  最终给出 `Pass`/`Fail`/`Incomplete`、typed violations 和 evidence refs。
- AR6 已删除 AR4 临时 `isoproject/workbench_project_document` projection，并以
  `workbench_api`、`workbench_server/{application,composition,cmd/main}` 和只依赖
  shared API 的 frontend 重建 Workbench。API 只有 route-specific typed codec，
  不发布 endpoint manifest、schema-name dispatch 或 generic decode。
- application 只投影 `isoproject`、provider、Lockwire 和 `isoconformance` owner
  truth；composition root 才导入具体 provider。默认工程仍声明 MoonECAT/CiA 402
  与 PROFINET 组合，但当前 selected offline preset 只有 PROFINET runner assignment；
  MoonECAT 只形成 revision-bound typed identity operation selection，未混入周期 runner。
  catalog 中额外未选 Modbus bundle 不影响执行。
  独立 SafeOp project composition 进一步固定 exact VT EX CA20 asset、只读 CiA 402
  semantic profile、provider manifest、`ProjectRevisionRecord` 与 Native/NativeHost
  `RunnableRevision`；selected task binding 不含 protocol role，因此 runner assignment 为零，
  operation 由 AR7M7 的 exact verification request/permit 单独选择。AR7M7 还复用统一
  application lifecycle、fixed host/CAS/capture/独立 verifier 和三 atomic scope CLI；
  AR7M7V 已用该 exact composition 完成一次 fresh live evidence graph，但没有把
  operation-only project 变成持续 `RunnerAssignment`，也没有解除其他 target/scope 的 blocker。
  MoonECAT identity r1 与 SafeOp r2 现由同一 closed `ProductionOperationCatalog` 宣告；root
  composition/manifest/runnable 固定 exact contract digest，并从 contract 取得 schema、filter、
  scope、budget、cleanup 与 exhaustive typed generic effects。active session 持有原
  Runnable/composition，工程或 catalog replacement 不热切换已运行 adapter。
- `fieldbus_core` 已整体删除且没有 re-export、deprecated alias 或旧 CLI。CiA 402
  语义位于 `profile_cia402`；CANopen、Modbus、Zenoh、MoonECAT、PROFINET 的具体
  binding/fixture 的 ownership 正在迁入各自 stack。MoonECAT 已切换到
  `MoonECAT/isochronon_provider` 并删除根 `provider_moonecat`；PROFINET 根 integration
  仍等待 AR7P1/P2。
  `provider_contracts` 只提供共享
  normalization 与 composition contract，不拥有具体 wire 地址。
- `ProviderManifest` 从 typed value 派生 lowercase SHA-256；`ProviderBundle` digest
  还覆盖 binding、runner route 和 commissioning action shape。catalog 和 bundle
  均 defensive copy、声明顺序无关，拒绝 duplicate/missing/unconsumed entry。
  raw registration 只可查看 metadata；执行必须经过
  `ProviderBundleCatalog::select_*_for_activated`，核对 activated provider
  manifest/profile revision/digest 后生成不可热切换的 selected runner/action。
- `RunnerAdapter` 生命周期固定为 `prepare → start → poll-until-complete → stop →
  cleanup`，或在运行中 `cancel → cleanup`；运行工件携带 activated/runnable、run profile、provider manifest、
  provider bundle、project backend、Lockwire configuration/backend provenance。
  Fault 显式记录为 project `Fault` 到 Lockwire base simulation + fault decorator，
  不是第四种 Lockwire backend mode。
- MoonECAT stack owner 已提供 typed ordered `inspect-bus-identity`：显式 Ethernet
  context/absolute deadline、有界 transaction/retry/poll、own-TX echo relation、typed
  result/effect witness、provider-owned capture filter 和独立 assurance decoder；同一 catalog
  还固定现有 SafeOp read-only PDO contract。根组合不再复制 raw ID/schema/filter/scope 或手写
  permit effects，而是从 exact contract 投影并在运行前核对 policy budget。根组合
  从 exact `ProjectRevisionRecord` profile pin 构造 ordered instance binding/topology，
  缺失、错配或未消费的 selected MoonECAT profile fail closed；该 operation 不进入
  `RunProfilePlan` 或 runner assignment。PROFINET provider 当前只运行 `profinet_master/simulation` fixture，
  不代表 live AR/RT session。
- IsoProject 的 document/model/compiler 不依赖 `fieldbus_core`、Lockwire 或
  `isoconformance`；module 内独立 application package `verification_run` 只依赖 Lockwire
  的 protocol-neutral capture/clock seam。validated `ProjectDocument` 不保存
  backend/path/symbol；单一 compiler 在不可变
  `BackendCompositionPin` 下解析 dependency、link、plan 和 exact runner
  assignment。`RunnerOffer` 是注册能力，`RunnerAssignmentOffer` 是 exact
  per-revision 选择，terminal `RunnerAssignment` 固定 activated pin、plan digest
  与 resolved link；`RunProfilePlan` 不复制 runner identity。旧
  `observation_source_id` 未被 compiler 消费，已随 observer 设计一并从 persistent
  project schema 删除。
- `ProjectActivationSlot` 只负责进程内原子 replacement，不是 persistent port；
  persistent boundary 恰好是 `ProjectRevisionStore`、`RunJournalStore` 和
  `ArtifactStore`。`ProjectRevisionStore` 已保存 canonical document、exact selected
  dependency closure 和 composition pin 的 immutable `ProjectRevisionRecord`；runnable
  promotion 先经过 stored-record closure gate。provider composition 是运行前显式选择，不写回 project truth，
  active runner/action 期间没有 mutable catalog 或热切换入口。
- `WorkbenchApplication` 以 8-entry retained stream projection 表达 cursor、
  backpressure/drop 和 disconnect 后重读；完整 journal 进入 `RunJournalStore`。
  一个 session 只提交一个 content-addressed `RunArtifactBundle`，其中保留
  activated/runnable/session/composition pin、Lockwire-owned canonical trace bytes、
  完整 trace event/blob table、exact assignment provider contribution 和完整
  conformance detail。唯一 terminal event 与 artifact 作为一个 storage unit-of-work
  原子提交；文件 adapter 使用 staged/flush/checksum commit marker，不依赖 atomic
  rename，并支持 recovery/quarantine、claim graph resolution、claim-pin/run-artifact
  GC roots 和 active-run GC guard。all-target power-cut memory contract 与 native host
  directory/flush contract 已通过；recovery 不自动恢复 live。失败重试不重复 provider stop/cancel/cleanup。report、timeline 只从该
  bundle 投影。AR7B3 的独立 VerificationRun bundle/assessment/claim graph 已可经同三个
  store 持久化，Workbench Verification projection 默认 `not-observed`，只在同一 headless
  entry 实际执行后更新。AR7V headless entry 已持久化一个 completed bundle、两个
  Passed assessment 和两个 accepted signed `VerificationClaim`。AR7C 的
  `isoproject/production_admission` 只按显式 bounded digest 集 resolve/reconstruct/verify
  graph，新增 `AssuranceGrantNode` 和 canonical receipt；Workbench 只读展示 grant、
  selected claims、consumed permit 与 frozen binding/configuration/target，不得发起 admit、
  override 或显示 global verified badge。E5V 的 Verification v3 可按 deployment 固定
  `ar7vf-fixed` snapshot 只读重开同一 CAS graph，并展示 4 个 evidence artifact、固定
  interface、24-packet capture/125-event trace/36 mapped-I/O correlation、两个 assessment、
  两个 claim、8 个 frozen stage 和一个 historical grant；它不重跑 NIC/provider/verifier，
  不读取 signing seed，也不把该 grant 提升为当前 Production Admission。

## 证据口径

本阶段证明：

- 全 workspace、全 target 编译；
- `ContractSet`/`GlobalProtocol` 的 owner-owned canonical codec、domain-separated
  digest 与 workspace 外 `.mbti` consumer；
- global projection/lint、exact provenance、object/message coupling、parallel
  interleaving、terminal/incomplete typed conformance；
- 同一协议无关 fixture 的 simulation/replay/fault/native-contract contract matrix；
- 独立 nested workspace 通过根公开 façade 和 `.mbti` 使用 runtime；
- 独立 nested workspace 通过 IsoProject 根 façade 完成 canonical document →
  inspection → activation → persisted revision closure → runnable，并验证三个 storage
  port、power-cut recovery、artifact graph/claim pin/GC lifecycle；
- 独立 `compat/provider_composition_consumer` 从公开 `.mbti` 消费根组合，证明
  stack-owned MoonECAT identity/SafeOp contract、typed effect projection、budget/cleanup/
  result/filter/scope/policy/topology 与 exact persisted profile closure 一致，同时只执行 selected
  PROFINET offline runner；不再保留旧
  MoonECAT 四后端伪周期 runner 或 string `count_slaves` action；
- 独立 `compat/workbench_typed_client_consumer` 只从公开 `.mbti` 使用顶层 read model
  和 route-specific codec；frontend 同样只依赖 `workbench_api`，AR7B3 新增独立
  Verification codec/route，AR7C 新增只读 Production Admission codec/route，E5V
  消费 Verification v3 的 evidence/interface/capture/related-grant DTO；
- 只接受 `127.0.0.1`、拒绝 wildcard/remote bind 的 native localhost server；其
  Hurl/lifecycle gate 覆盖 project/run/artifact/host/verification/production-admission、
  replace/start/poll/cancel、确定性 gzip bundle、typed client、进程和端口清理；
- 历史浏览器回归覆盖 Project/Run/Artifact/Host、Start/Poll terminal 与 Cancel
  incomplete 路径；AR7B3 实际浏览器检查另证明第五个 Verification panel 为
  `not-observed`、没有 global verified/override；typed frontend 同时包含只读
  Production Admission panel，页面源无 admission mutation/override；
- E5V fixed-selector localhost gate 重开 exact AR7VF/AR7C CAS graph，Hurl、typed client、
  deterministic frontend bundle 与 server/port cleanup 均通过；本轮浏览器控制后端不可用，
  因而不新增“实际浏览器视觉回归”声明，UI 可见性由 typed frontend panel、codec test 和
  localhost response gate 证明；
- Workbench tests 证明 fixed composition、bounded cursor、active
  replacement 不热切换、cancel 只生成一个 incomplete artifact，以及完整
  trace/conformance canonical bundle；
- project graph/identity、application-local contract/protocol、composition pin、
  assignment registration/selection、budget/evidence/permit 与原子 replacement 的
  fail-closed 测试；
- target-specific registration、固定 decorator、lease lifecycle、稳定排序、故障、
  bounded resource 和退休 package 边界自动测试。

`native-contract` 不打开 NIC。编译、contract test、loopback 和 descriptor 各自只是
具体测试 provenance，不能形成全局 verified 状态。AR7V 只对 exact
`windows-npcap.i226v-2`、exact runnable/profile/单从站 topology 和两个 identity-run scope
形成 scoped verifier assessment/claim；AR7M7V 只对同一 target 的 exact SafeOp runnable、
read-only PDO 与 WKC 三 scope 形成另一组 scoped assessment/claim。其他 NIC、OP/output、
DC、timing、多从站、ThreadX board、802.1AS、PROFINET、重连与互操作 evidence row 继续保持
对应 `Blocked`/`Deferred`，不得由这两个 graph 横向解除。

2026-08-25 的 P1–P7 owner cutover 已新增 bounded full ETG.2100/ENI v1.7 document、canonical
asset/exact activation，固定 final `datalink` frame/PDU/address/WKC/register/SM/FMMU owner，收窄
protocol-neutral `mailbox`，形成 `coe -> mailbox -> datalink` plan-fragment dependency，并把 full
SII/mapping 与 EoE/FoE/SoE 移入未选择的 engineering/optional packages。P2-004/005 的 no-live
ESM/PDO semantics 也已存在；P4 已建立 core-owned already-running
link port并删除generic HAL lifecycle/time/file/pool owner，P5 已把唯一四参数 compiler/types迁入
final `network_plan`，把 ENI envelope/InitCmd/Cyclic/ProcessImage/CopyInfo/103/104/302/303 和 lower
fragments编入immutable plan。P6 已新增 final `main_device`，闭合 typed 302/303/305 observation、
feature101 InitCmd/original multi-PDU cyclic execution、103 emulated all-path no-ack、104 compiled
timeout/OpOnly、1201 complete-input→next-generation CopyInfo 与 bounded safe cleanup；provider catalog
`moonecat.run-cyclic` 已由nested `af9051f`升为revision 4/result v4，core result v3，并由running Lockwire session/provenance/effect-authority
adapter接入 final core。P7 nested commit `f51963f` 已删除 public legacy `runtime.Runtime`、旧
`EtherCatEsmSession`/result v1双 executor、legacy `protocol/hal` facade、direct run CLI、重复
monitor/report/evidence/HIL和`legacy_runtime_compatible`；owner errors、fixture simulation、embedded
link-port skeleton和host-only ESI/full-ENI converter已迁到final package。feature 103现在只由final P6
no-ack path计为deterministic implementation闭合。006B nested commit `11ec974`已在final `mailbox`
实现唯一per-device channel、same-Cnt retry、独立SubDevice sequence、Repeat和central dispatcher，
并删除public `MailboxCounter`/`Rmsm`/`MailboxSession`。006C nested commit `be2a7d2`又将network plan
升为schema v3，固定per-device PollTime/StatusBitAddr、exact SM/FMMU/OP-LRD/WKC、application/full-
cyclic/internal input分离及全部executor bounds；MainDevice只发布application input，channel timeout/
retry只从plan取得，公开state fields均private。006D nested commit `691768f`已在final `coe`闭合
plan-bound per-device resumable SDO/Info/Abort/Emergency logical machine，实际消费pending/result/
octet/transition/deadline bounds，且logical state可跨cycle而EtherCAT datagram不可跨cycle outstanding；
CoE production API不暴露raw datalink PDU。006E又闭合PreOp stale-inbox drain、activated CoE
InitCmd、PDO Configuration/Assignment download+readback、完整PDO发布后的inbound-first/device
round-robin/cutoff scheduler、timeout/backpressure/result/Emergency history和统一cleanup。历史SafeOp
operation的private lifecycle也只驱动同一`BaseCoeMachine`，旧`SdoResponse`和独立
codec/segment/retry owner已删除。007又闭合per-device FreeRun/exact ESI DC selection、network-plan v4
resource bounds、32/64-bit capability、SYNC0 activation/readback、bounded lock、cycle monitor/FRMW、typed
unlock/drift-WKC failure和deactivation cleanup；只声明DC-register与host-link observations，所有live/runtime/
wire/external timing、physical-output和clock-conversion flags仍为false。008 nested commit `c8a5294`
又以两个不同ESI model组成A/B/A，在同一final MainDevice闭合full/degraded pre-run plan、
multi-datagram/per-datagram WKC、mixed emulation/OpOnly、mailbox/AL/DC/device/link/driver/cancel/
cleanup fault matrix、CopyInfo和caller-owned fresh restart deterministic tests；active Hot Connect仍拒绝。
ECAT2-R2现已用nested `03ca113`的provider-owned template建立独立root full-run
ProjectRevision/profile/provider manifest/operation-only Runnable与project-bound network-plan v4；
Simulation/Replay/Fault-over-Simulation/Native四个运行前preset保持同一project/template/plan truth、
零runner assignment且不创建LinkSession。历史SafeOp manifest仍只绑定
`moonecat.safeop-readonly-pdo` r2，未被静默解释为full MainDevice r4或重签。
breaking cleanup、Workbench full-run producer和fresh hardware evidence仍未闭合，因此仍不得声明
Base MainDevice Closure、Class B baseline closure/classification或最终发布interface。
Base feature 301 已选择 ENI reading；
full SII online configurator 是 optional engineering capability，boot observation 不得称为第二个
online configuration truth。原始 ETG.1500 PDF 另确认 OCR matrix 遗漏 mandatory feature 1201；
当前 plan 的 bounded ENI CopyInfo graph和destination ownership已由 final MainDevice在完整有效input
之后写入下一 generation，并复用 ordinary output authority/effect receipt；这与008多设备故障矩阵都只
是 deterministic software implementation evidence，不是live physical output、真实双profile链/
recovery soak或Class B conformance evidence。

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
- `isoproject/model/`
- `isoproject/document/`
- `isoproject/activation/`
- `isoproject/storage/`
- `compat/isoproject_activation_consumer/`
- `profile_cia402/`
- `provider_contracts/`
- `provider_canopen/`
- `provider_modbus/`
- `provider_zenoh/`
- `MoonECAT/{device_profile,datalink,mailbox,coe,engineering,network_plan,main_device}/`
- `MoonECAT/fixtures/simulation/`、`MoonECAT/main_device/link_port/embedded/`
- `MoonECAT/isochronon_provider/`
- `provider_profinet/`
- `compat/provider_composition_consumer/`
- `workbench_api/`
- `workbench_server/application/`
- `workbench_server/composition/`
- `workbench_server/cmd/main/`
- `isoproject_workbench_frontend/`
- `compat/workbench_typed_client_consumer/`
- `docs/research/ar2-lockwire-runtime-reset.md`
- `docs/research/ar3-contract-concord-conformance.md`
- `docs/research/ar4-isoproject-activation.md`
- `docs/research/ar5-provider-profile-extraction.md`
- `docs/research/ar6-workbench-application-reset.md`
- `docs/research/ar7-real-backend-assurance-decision-baseline.md`
- `docs/research/ar7-windows-npcap-moonecat-verification-target.md`
- `docs/research/ecat2-r2c-etg1500-main-device-architecture-reset.md`
- `docs/adr/0011-etg1500-main-device-module-ownership.md`
- `docs/architecture/ethercat-main-device-class-b-matrix.md`
- `docs/architecture/real-backend-and-assurance.md`
- `TASKS.md`
