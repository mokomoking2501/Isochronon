# AR4 IsoProject 检查与激活重置研究

## 范围

- 任务：`AR4-ISOPROJECT-ACTIVATION`。
- 目标：把工程持久真相、revision、检查、激活、可运行提升、运行计划和三个持久端口收敛到 headless IsoProject 深模块。
- 运行阶段：纯工程编译与进程内生命周期；不连接 provider、不打开 NIC、不执行 runner、不读取工程给出的任意路径。
- 证据类别：2026-07-30 规范架构、AR1–AR3 终态接口、当前 IsoProject/Workbench 实现、workspace 外公共接口 fixture 与 MoonBit all-target 测试。
- 非目标：本任务不完成 provider/profile release split，不删除 `fieldbus_core`，不重置 Workbench release units，不提升任何 live/device evidence。它只先建立 AR5/AR6 可消费的唯一工程编译真相。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 规范工程链 | `docs/architecture/domain-model.md`、`project-activation.md` | 固定 `ProjectDocument → ProjectInspection → ActivatedProjectRevision → RunnableRevision → ExecutionSession`，一次 revision 只编译一次。 | 采纳 | 这是 AR4 的唯一状态链；preview、activation、runner 和 read model 不得各自解释工程。 |
| 规范 composition | `docs/architecture/composition.md` | project 只声明依赖与要求；implementation、manifest、assignment 是三个不同 subcatalog；selection 只允许运行前发生。 | 采纳 | IsoProject compiler 只消费不可变 composition snapshot/pin，不拥有 provider implementation 或 composition root。 |
| 当前根模型 | `isoproject/IsoProject.mbt` | `IsoProject`、`RuntimeProfile`、`LibraryRegistry`、`ProjectAssetRef/Kind`、`ProviderSlot` 和 `ProtocolAdapterBinding` 全部是可直接构造的公开记录；task 直接持有 runtime profile，profile 直接持有 `lockwire_backend` 字符串。 | 拒绝并 breaking replacement | 它混合工程意图、实现选择、source path/symbol 和 runtime placeholder；无法保证 validated object、defensive copy、identity/revision/pin 分离。 |
| 当前 ingest | `isoproject/ingest/ingest.mbt` | JSON/YAML-like parser 生成同一公开记录；canonical JSON 和 content digest 不由该 package 拥有。 | 替换 | canonical persistent codec 必须只有一个 owner；YAML 只保留显式 import，不能成为 canonical storage。 |
| 当前 document lifecycle | `isoproject/workbench_project_document/document.mbt` | Workbench package 自己 canonicalize project、计算 digest、组合 lint/manifest assessment、维护 revision 并执行 preview/activate。 | 拒绝 owner，保留 adapter 角色 | 这是最明显的重复 compiler；AR4 后它只能调用 headless document/activation use case 并投影结果。 |
| 当前 plan | `isoproject/plan/plan.mbt` | `RunTestPlan` 对所有 `RuntimeProfile` 生成 `RunProfilePlan` 和本地 `RunPlanFingerprint`；plan 仍携带 backend 字符串和 Workbench artifact route。 | 替换 | selected `RunPreset` 只应对一个 active revision 编译出一个 immutable `RunProfilePlan`；UI artifact route 不是核心计划真相。 |
| 当前 binding compiler | `isoproject/object_contract_binding/`、`protocol_session_binding/`、`workbench_protocol_monitor/` | object、protocol、manifest、mapping 分别编译并由多个 endpoint 再组合。 | 吸收到 inspection，provider normalization 暂留 | AR4 统一解析结果和 rejection；AR5 再迁走 typed manifest/provider owner，不能让 AR4 重新引入 `fieldbus_core` 到纯 compiler。 |
| 当前 read models | `workbench_library_registry`、`workbench_run_plan`、`workbench_project_validation`、`workbench_protocol_sessions` | Libraries、Profiles、Validation、Protocols 分别遍历原始 project 并产生自己的 issue/status。 | 改为同一 inspection projection | 同一 revision 的 endpoint 不得因调用顺序、默认 catalog 或独立 lint 得到不同计划。 |
| 当前 storage | 多个 `Workbench*Store` | 进程内 runner/report/artifact/document store 并存；没有规范三个 headless persistent ports。 | 增加仅三个持久 port；Workbench store 保持暂态 | `ProjectRevisionStore`、`RunJournalStore`、`ArtifactStore` 是持久 seam；UI/session cache 不是第四种领域持久真相。 |
| AR1–AR3 | `isocontent/`、`lockwire/`、`isocontract/`、`concord/`、`isoconformance/` | 已有 typed content digest、终态 runtime/trace、纯 ContractSet、唯一 GlobalProtocol 和统一 conformance verdict。 | 直接消费 | AR4 不复制 digest、runtime、contract、protocol 或 verdict 语义。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 持久工程 | `ProjectDocument` + `isoproject/document` strict codec | `decode_canonical_json`、`import_yaml`、`canonical_json`、typed digest | 一个 versioned owner；decode 后重新 canonicalize，拒绝未知、重复、非法、非 canonical identity。 |
| 工程意图 | `Application`、`ApplicationDeployment`、`TaskConfig`、`TimingRequirement`、`TaskBinding`、`ProtocolRoleBinding` | validated builders；数组 defensive copy | Application 保持逻辑；deployment/task/timing/role 分离，允许一个工程组合多个协议。 |
| 工程依赖 | typed `ProjectDependencies` | object contract、protocol、profile、provider/manifest requirements | 删除 `LibraryRegistry`、`ProjectAssetRef/Kind`、package/path/symbol；工程只声明稳定 requirement 和 pin。 |
| 运行选择 | `RunPreset` | mode、target、selected deployment/task binding、link requirement、预算/evidence 要求 | 替代 `RuntimeProfile`；不再写死 backend implementation，selected preset 才编译为 plan。 |
| composition 输入 | immutable `ProjectCompilationCatalog` + `BackendCompositionPin` | pure registrations/offers，不含 construct function、文件路径或动态加载 | AR4 可验证 exact provider/manifest/backend/runner/link offer；AR5 可在相同 seam 上提供真正 provider-owned typed registrations。 |
| 唯一编译结果 | `ProjectInspection` | `inspect(document, revision, composition, preset)` | 一次返回 dependency/object/protocol/link/runner requirement、`RunProfilePlan`、typed rejections 和 stable provenance/digest。 |
| 激活 | `ActivatedProjectRevision` | `activate(inspection)` | 只接受无 rejection inspection；固定 document/revision/composition/inspection/plan 和全部 resolved pin。 |
| 可运行提升 | `RunnableRevision` | `promote(activated, runtime availability, permit)` | 再检查 catalog pin、预算、evidence 和外部副作用 permit；session 后续只钉 `RunnableRevisionPin`。 |
| 持久 seam | `ProjectRevisionStore`、`RunJournalStore`、`ArtifactStore` | open traits + in-memory test adapters | 正好三个真实 port；生产 adapter 留给 server，contract tests 使用内存 adapter。 |
| Workbench 适配 | project/libraries/protocols/profiles/validation endpoint 只投影 `ProjectInspection` | preview/activate use case | 删除 endpoint-local compiler，集中 locality；AR6 再做 wire/server/frontend release split。 |

## 深模块检查

- **Interface**：caller 只需要一个 canonical codec、一个 `inspect`、一个 `activate` 和一个 `promote`；排序、lint、resolution、digest、plan 与 rejection 细节都隐藏在 implementation。
- **Leverage**：Workbench project/libraries/protocols/profiles/validation、runner preparation、report/artifact provenance 共用同一结果。
- **Locality**：dependency、binding、link、budget 或 canonicalization 规则只在 document/activation package 修改。
- **删除测试**：删除 activation module 后，compiler 复杂度会重新散回多个 endpoint，说明该 module 不是 pass-through。
- **测试 seam**：contract tests 只通过 codec/inspect/activate/promote；storage 通过两个 adapter（内存测试 adapter与后续 server adapter）证明是真实 port。

## 风险与开放问题

- AR5 尚未提供最终 typed provider/profile/runner manifest，因此 AR4 catalog 只表达
  provider-neutral、immutable registration 和 exact pre-run assignment；不得把
  assignment resolution 声称为 provider runtime implementation。
- `fieldbus_core` 仍有现行 normalization 和 Workbench runner consumer。本任务必须让纯 document/activation package 零 `fieldbus_core`/concrete Lockwire backend 依赖，但不能提前把 AR5 全部 provider 迁移混入同一提交。
- 当前 Workbench 有大量 endpoint-local issue/resource 类型。AR4 应先把所有激活决定改为 inspection projection；AR6 才删除 wire schema、generic decode 和重复 read aggregate。不得为降低迁移量保留第二份 compiler。
- `RunProfilePlan` 只描述 selected preset 对 active revision 的编译结果，不包含 runner
  identity；`RunnerOffer` 只注册能力，`RunnerAssignmentOffer` 才显式选择 exact
  revision/preset/deployment/task/role 对应的 runner/backend。AR5 负责实现
  provider-owned adapter，不得把 registration 或 assignment 当成已执行。
- `OperationPermit` 在 AR4 只验证 exact immutable grant；真实授权颁发、设备副作用与 live action 仍需 AR5/AR7。
- 三个 storage trait 只定义持久 seam；live session 不自动恢复，异常 journal 到 incomplete artifact 的执行实现不在 AR4 内伪造。

## 实现目标

- `isoproject/model/`：validated project intent、identity/revision/pin、deployment/task/timing/role/dependency/preset/link/budget 类型。
- `isoproject/document/`：strict canonical JSON、YAML import、project content digest、canonical fixture。
- `isoproject/activation/`：immutable compilation catalog、`ProjectInspection`、`RunProfilePlan`、resolved plans、typed rejection、activate/promote。
- `isoproject/storage/`：三个且仅三个 persistent ports 与内存 contract adapter。
- `isoproject/` 根 facade：只暴露少量 headless use-case interface；内部 consumer 迁移到 public owner package，不保留旧 alias。
- Workbench project lifecycle/read model：消费同一 inspection/activated revision，删除本地 canonicalizer、lint/plan/compiler truth。
- `compat/isoproject_activation_consumer/`：workspace 外 `.mbti` consumer，覆盖 codec、inspection、activation、runnable pin。
- 删除 `LibraryRegistry`、`ProjectAssetRef/Kind`、`RuntimeProfile`、`RunTestPlan`、backend placeholder、source path/symbol 和 endpoint-local activation compiler。
- 更新 README、current capabilities、migration status、package-boundary oracle 与 `TASKS.md`。

## 实现结果

- `isoproject/model` 现在只保存 validated 工程意图：typed identity、application、
  deployment、task/timing/link、dependency requirement 和 run preset。构造阶段拒绝
  duplicate、悬空引用、device parent cycle、跨 application protocol role 和工程级
  duplicate task binding；所有 collection 都 defensive copy。
- `isoproject/document` 独占 version 1 canonical JSON、显式 YAML import、
  `ProjectRevisionPin` 和 project content digest。decoder 对 wire decode 后语义再次
  canonicalize，拒绝未知/重复/非 canonical 字段；JSON 和 YAML import 都受
  `65,536` byte project payload 边界保护。
- `isoproject/activation` 以 immutable `ProjectCompilationCatalog` 和
  `BackendCompositionPin` 产生唯一 `ProjectInspection`。object contract、protocol、
  profile、provider manifest、link、budget、evidence、backend 和 runner assignment
  均在同一结果中解析；合法 identity 中即使包含 `:` 也通过逐字段长度前缀保持
  collision-free、声明顺序无关的 composition/inspection identity。
- runner registration、pre-run selection 和 terminal assignment 已拆成
  `RunnerOffer`、`RunnerAssignmentOffer`、`RunnerAssignment` 三层。
  `RunProfilePlan` 不含 runner identity；terminal assignment 固定
  `ActivatedRevisionPin`、plan digest、exact resolved link、provider、runner 和
  backend。missing、ambiguous、registration mismatch、unconsumed selected entry
  全部 fail closed。
- `ProjectActivationSlot` 只在候选完整激活成功后原子替换 active value；它不是
  persistent port。持久边界恰好是 `ProjectRevisionStore`、`RunJournalStore` 和
  `ArtifactStore`；journal 强制同 session 固定 runnable pin、sequence 连续、
  terminal 位幂等一致且 terminal 后禁止追加。
- 旧 `IsoProject` record、ingest/plan/binding compiler、LibraryRegistry、
  asset/source model、backend placeholder、Workbench server/frontend UI、
  runner/stream/report/artifact 与 endpoint-local compiler 已删除。现存
  `workbench_project_document` 只投影已编译 inspection/activation，独立 frontend
  module 只作为 AR6 前的 JS facade consumer，不代表可用 Workbench application。
- 无 owner 且未被 compiler 消费的 `observation_source_id` 已从 canonical project
  schema 删除；provider observation normalization 继续由 AR5 provider binding
  拥有，不能恢复 `ObserverBackend`。

## 审计结果

fresh-eyes 审计首先发现并修复：

1. protocol-neutral project 被迫注册 dummy runner；
2. project graph cycle、工程级 task-binding duplicate 和 application-local protocol
   ownership 未完整校验；
3. runner capability registration 被误当成 assignment，且 `RunProfilePlan` 重复
   保存 runner identity；
4. protocol lint 错把不相关 application 的 contract set 合并；
5. activation replacement、journal terminal/sequence 与 session runnable pin
   provenance 不完整；
6. terminal assignment 未固定 activated revision、plan 和 resolved link；
7. catalog/inspection 内相邻 identity 仍用 `:` 拼接，可由合法 delimiter-bearing
   identity 制造 digest collision；
8. provider/manifest resolved identity 被压成可歧义字符串，generic
   `Identity::new(kind, value)` 和私有 digest marker 也被不必要导出；
9. YAML wrapper 缺少 import 前的资源上限，旧 `observation_source_id` 成为无 owner
   persistent field；
10. package-boundary oracle 尚未覆盖退休 IsoProject vocabulary、根 facade 和恰好三个
    persistent traits。

上述项均已在本提交修复并增加回归测试或 structural oracle。最终复审
Critical/High/Medium/Low 均为 0。

## 验证结果

- `moon check --target all`：PASS，52 个任务外既有
  `MoonECAT`/`profinet_master` deprecated warnings，0 errors。
- 全 workspace `moon test --target all`：wasm `3125/3125`、wasm-gc
  `3125/3125`、JS `3125/3125`、native `3267/3267`。
- `isoproject/model`、`document`、`activation`、`storage`、
  `workbench_project_document` targeted all-target：每目标 `18/18`。
- workspace 外 `compat/isoproject_activation_consumer`：wasm、wasm-gc、JS、
  native 每目标 `45/45`，覆盖 canonical → inspection → activation → runnable
  和 public storage port lifecycle。
- package-boundary policy tests all-target 每目标 `36/36`；
  `scripts/check-package-boundaries.ps1` PASS：81 packages、188 source/interface
  facts、IsoProject dependency/retired surface 违规 0、root facade required surface
  missing 0、persistent trait `3` 且 shape 违规 0。
- `moon info` 已重生成并审查 model/document/activation/storage/projection/root
  `.mbti`：generic identity constructor、旧 observer/source 字段、私有 digest marker
  均未作为 public constructor 暴露；root facade 暴露 terminal `RunnerAssignment`。
- targeted `moon fmt --check`、workspace 外 fixture format、PowerShell AST、退休
  vocabulary scan、changed Markdown relative-link check、`git diff --check` 均 PASS。
- AR4 删除了旧 Workbench server/Hurl/lifecycle/browser application，因此不运行已删除
  的门禁，也不把 facade consumer 当成 Workbench evidence。本轮未打开 NIC、未连接
  provider/device、未执行 runner/live fault、未生成真实 timing/pcap/tshark/board
  evidence；相关 Deferred/Blocked 行未提升。

## 来源

- `docs/architecture/domain-model.md`，访问日期 2026-07-31：单一真相链、identity/revision/pin、project/plan/assignment 与链路模型。
- `docs/architecture/project-activation.md`，访问日期 2026-07-31：ProjectInspection、Activated/Runnable revision、strict codec 与 activation 规则。
- `docs/architecture/composition.md`，访问日期 2026-07-31：三个 composition surface、typed manifest、pre-run selection 与 assignment。
- `docs/architecture/artifacts-and-evidence.md`，访问日期 2026-07-31：三个 storage ports、permit、budget 与 evidence level。
- `docs/migration/architecture-reset.md` Phase 4，访问日期 2026-07-31：AR4 目标、删除项和完成信号。
- `isoproject/IsoProject.mbt`、`isoproject/ingest/ingest.mbt`、`isoproject/plan/plan.mbt`，访问日期 2026-07-31：当前根模型、ingest 与 plan truth。
- `isoproject/workbench_project_document/document.mbt`、`workbench_library_registry/`、`workbench_run_plan/`、`workbench_project_validation/`，访问日期 2026-07-31：当前重复 compiler/read model。
- `docs/research/e1-engineering-framework-design.md`、`e3-run-profile-plan-artifact.md`、`e6-workbench-library-registry-inspection.md`、`e7-workbench-run-profile-plan-inspection.md`、`e8-workbench-project-validation-inspection.md`、`e17-protocol-adapter-manifest-bundle-catalog.md`，访问日期 2026-07-31：旧模型演进和已接受 composition 裁决。
