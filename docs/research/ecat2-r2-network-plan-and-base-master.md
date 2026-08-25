# ECAT2-R2：Network Plan And Base MainDevice Root Composition

## Scope

- Task：root只组合MoonECAT provider-owned full-run template、exact ProjectRevision、provider
  manifest、RunProfilePlan/RunnableRevision和project-bound immutable `EtherCatNetworkPlan`。
- Runtime stage：运行前project inspection/activation/runnable promotion；不创建`LinkSession`，不消费
  `RunPermit`/output authority，不执行MainDevice。
- Evidence class：current architecture/code/public `.mbti`、deterministic all-target tests、workspace外
  consumer和nested P2-008A/P2-008 evidence。
- Non-goals：root不解析ESI/SCI/SII/ENI/PDO/SDO/WKC/DC/AL/CopyInfo；不重签历史SafeOp r2
  evidence；不新增Workbench route、live runner、NIC/device/capture或Class B/conformance claim。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| Project truth chain | `isoproject/{model,document,activation,storage}` | ProjectDocument→Inspection→Activated→Runnable；RunProfilePlan不含runner identity；operation-only task允许零assignment | Adopt | 保持工程/plan/assignment去重裁决 |
| Historical SafeOp composition | `workbench_server/composition/moonecat_safeop_{asset,project}.mbt` | exact SafeOp r2、operation-only native runnable和历史assurance graph | Preserve | 不可静默解释成full r4或重签 |
| Final provider operation | `MoonECAT/isochronon_provider` | `moonecat.run-cyclic` r4/result v4/ReturnToInit/DrivePhysicalOutput，唯一final MainDevice adapter | Adopt | root只做typed effect projection和exact selection |
| Provider full-run plan template | nested commit `03ca113` | provider-owned VT EX CA20 ESI/ENI/profile/binding/policy/link closure；按ProjectRevision digest编译plan | Adopt | root无需复制协议recipe |
| Root current gap | `TASKS.md` R2、composition package | 只有SafeOp project；没有full-run project/manifest/runnable/network-plan closure | Gap | P2-009/R4/R3仍被阻塞 |
| Continuous runner seam | `provider_contracts/runner`、E5C3B2 | generic RunnerAdapter lifecycle存在，真实MoonECAT live producer未绑定 | Defer | bounded provider operation不是持续runner；本任务不得伪造adapter |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Boundary |
| --- | --- | --- | --- |
| provider asset closure | `MoonEcatFullRunAssetBundle`持有`ProviderMainDevicePlanTemplate`和exact operation | factory + typed accessors/digest | 不公开raw ENI，不做I/O |
| project intent | 一个ProjectDocument固定device/profile/provider、4 ms task/link和native/sim/replay/fault四个运行前preset | canonical revision 1 | 无Concord application protocol占位，不把EtherCAT变成GlobalProtocol |
| manifest | full-run manifest pin覆盖provider package、operation/template/ENI/profile/binding/policy/link digest | exact provider dependency | compiled plan不进入manifest，避免ProjectDocument digest循环 |
| plan compile | 用immutable `ProjectRevisionRecord.digest`调用template `compile` | `EtherCatNetworkPlan` + provenance | digest同时固定revision/document/composition/selected assets；root只核对identity，不检查协议字段 |
| backend matrix | 四个互斥preset/backend offer共用同一revision/template/plan | `exact_vt_ex_ca20_full_run_project_composition(mode)` | 只在运行前选择；不声明backend已连接/verified |
| execution shape | operation-only TaskBinding、零runner requirement/assignment；composition显式持有run-cyclic contract | operation effects + runnable pin | live/stream runner继续归R3/E5C3B2 |
| assurance | 新full-run policy精确要求五个atomic scope和future verifier identity，但不生成claim/grant | policy ref/digest | V1/V2仍Blocked |

## Risks And Open Questions

- `RunMode::Fault`当前Project model只表达decorated mode，不保存base backend；R2只登记exact
  `lockwire.fault-over-simulation` pre-run identity，不声称已建立runtime decorator chain。后续真实执行必须
  由RunConfiguration/trace固定显式decorator order。
- provider template当前是single VT EX CA20/FreeRun/“以太网 2”exact target；A/B/A recovery只保留
  nested deterministic evidence，真实第二profile仍由V3阻塞。
- full-run operation含`DrivePhysicalOutput`；Runnable并不授权执行。任何首次外部effect前仍需要exact
  one-time permit、output authority、安全窗口和相应Production assurance grant。
- operation-only closure适用于当前bounded 1000-cycle provider operation；R3若引入长期诊断/stream，
  必须增加真实RunnerOffer/Assignment/Adapter而不是复用本任务的零assignment结论。

## Implementation Targets

- `workbench_server/composition/moonecat_full_run_asset.mbt`及tests；
- `workbench_server/composition/moonecat_full_run_project.mbt`及tests；
- `workbench_server/composition/moonecat_operation_contract.mbt`：full r4 exact validator；
- `compat/isoproject_consumer`或现有workspace外consumer：公开composition/plan provenance；
- root architecture/status/migration/Class B matrix/TASKS和public `.mbti`回填。

## Implementation Results

- `MoonEcatFullRunAssetBundle`只持有provider-owned
  `ProviderMainDevicePlanTemplate`和exact run-cyclic r4 contract；root不暴露raw ENI，不复制
  ESI/profile activation或network-plan compiler recipe。
- canonical ProjectDocument固定VT EX CA20 device/profile/provider、4 ms period/3 ms deadline、
  single-initiator ordered link和Simulation/Replay/Fault-over-Simulation/Native四个preset。每个
  preset单独inspection/activation/promotion，只有selected backend进入RuntimeAvailability。
- run-cyclic是bounded one-time provider operation，因此task binding为operation-only且
  RunnerRequirement/ResolvedRunnerAssignment/terminal RunnerAssignment均为零；额外runner assignment
  以`UnconsumedRunnerAssignment`拒绝，不冒充R3/E5C3B2 continuous producer。
- provider manifest pin覆盖package、operation/result/cleanup、template/ENI/profile/binding/policy/link
  identity，但不包含compiled plan；随后template以`ProjectRevisionRecord.digest`编译plan，避免
  document→manifest→plan digest循环并确保相同文档的不同revision不可混用。
- 四种backend selection共享同一ProjectDocument、revision record、asset、manifest、assurance
  policy、operation与network-plan digest，只改变RunProfilePlan/Runnable/composition identity；
  active runnable不能用resolver替换mode。
- 新full-run assurance policy只固定五个atomic scope和future verifier identity；本任务不产生
  assessment、claim、grant、permit或output authority。历史SafeOp r2 composition/evidence保持原样。
- workspace外`provider_composition_consumer`只经public `.mbti`复核同一plan的四种pre-run selection；
  没有导入或解析EtherCAT payload/document owner。
- canonical asset/manifest/policy/revision-record/network-plan digest分别固定为
  `2401b502098be663ed8218fc45dd2fc15d4c10485b31f95089e29b2f398f15f4`、
  `ded7baf2181d346d75fc7d950a63703a8a2df372ab1abfc8701c0111bc0c17f4`、
  `583c40f175fe332e99b4fa394016f96d4246e06f164e0291a8e2bab1a223ab63`、
  `03d00920b496dc513643213bc5fd9e1005be5c0524000967a3d0af3d15653806`与
  `8ecf0bf0021863152dad8533135fa48ca7e34ea547830d99bd958e312157603e`；四种
  runnable/composition digest亦由direct tests exact pin。

## Audit And Validation

fresh-eyes audit按project/revision/manifest/operation/plan provenance、mode freeze、operation-only
assignment、SafeOp隔离、root protocol-import scan、public `.mbti`和no-live claim复审。首轮发现
`ProjectRevisionPin.document_digest`不能区分相同document的不同revision这一项Medium风险，已改用
immutable `ProjectRevisionRecord.digest`并补回归；最终`PASS`，Critical/High/Medium/Low未解决项均0。

- targeted formatter、`moon info`/public composition与external consumer `.mbti`、
  `git diff --check`通过；
- `moon check --target all`：67个既有warning、0 error；composition四目标各`25/25`；
- workspace wasm/wasm-gc/JS/native分别`1596/1596`、`1596/1596`、`1597/1597`、`1631/1631`；
- workspace外provider composition consumer四目标全量分别`1582/1582`、`1582/1582`、
  `1582/1582`、`1617/1617`，其中public full-run contract targeted各`4/4`；
- package-boundary oracle：92 packages、222 sources、0 violation；changed-source negative scan确认
  无ESI/SCI/SII/ENI XML、PDO/SDO/WKC/DC字段构造或旧MoonECAT runtime/CLI入口。
- Hurl/lifecycle/frontend bundle不适用：未改变HTTP/API/frontend route；未打开NIC/capture/device、
  未创建LinkSession或执行plan，不产生live/runtime/timing/physical-output/soak/Class B/CTT/
  certification evidence。

## Sources

- `docs/architecture/{domain-model,project-activation,ethercat-and-moonecat}.md`，访问日期
  2026-08-26：project/plan/assignment、operation-only和EtherCAT owner边界。
- `docs/adr/0011-etg1500-main-device-module-ownership.md`、`0012-*`，访问日期2026-08-26：
  provider integration与activated ENI→plan pipeline。
- `MoonECAT/docs/research/ecat-p2-008a-provider-full-run-plan-template.md`及commit `03ca113`，
  访问日期2026-08-26：final provider template seam。
- `workbench_server/composition/moonecat_safeop_{asset,project}.mbt`，访问日期2026-08-26：
  historical operation-only composition pattern和不可重签边界。
- `isoproject/activation/{inspection,activation,catalog}.mbt`，访问日期2026-08-26：
  RunProfilePlan、runner assignment和Runnable exact gates。
