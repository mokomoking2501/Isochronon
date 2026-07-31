# AR6 Workbench Application Reset 研究

## 研究目标

AR6 在 AR4 的 `ProjectDocument -> ProjectInspection -> ActivatedProjectRevision
-> RunnableRevision` 真相链和 AR5 的 selected provider runner lifecycle 之上，
重建可用但不声称 live evidence 的 Workbench application。研究重点是确认哪些
现有类型已经拥有工程、运行、trace、conformance 与持久化真相，以及新发布单元
应只承担哪些编排和投影。

## 现有实现证据

### 工程与运行前固定选择

- `isoproject/activation` 已拥有 `ProjectInspection`、
  `ActivatedProjectRevision`、`RunnableRevision`、`RunnerAssignment` 和
  `ProjectActivationSlot`。
- `RunnerAssignment` 同时固定 activated pin、deployment、task binding、
  protocol role binding、provider、runner、backend 和
  `RunProfilePlan.digest_hex()`，因此 Workbench 不需要第二套 assignment 或
  run plan。
- `RuntimeAvailability` 与 `promote_runnable_revision` 是唯一从 activated
  提升到 runnable 的入口。active session 必须保存获得的
  `RunnableRevision`，project replacement 不得修改该值。

### provider execution

- `provider_contracts.ProviderBundleCatalog::select_runner_for_activated` 只按
  activated revision 中 exact provider/manifest identity 选择 runner。
- `SelectedRunnerAdapter::prepare` 再校验 exact `RunnableRevision`、
  `RunnerAssignment`、`RunConfiguration` 和 `BackendCatalog`。
- `PreparedRunnerAdapter` 已固定 `prepare -> start -> poll -> stop ->
  cleanup` lifecycle；`stop` 产生 `RunnerArtifactContribution`，其中包含
  provider/manifest/bundle/runner/backend/configuration/runnable/plan/trace
  provenance。
- `compat/provider_composition_consumer/consumer.mbt` 已证明 MoonECAT 与
  PROFINET 可由同一个 multi-protocol project 和 bounded provider catalog
  选择，但它是外部兼容性 fixture，不是 application/session 实现。

### trace 与 conformance

- `lockwire/trace.RunTraceArtifact` 是运行事件、blob、terminal、loss 和 digest
  的 owner；timeline 和 metrics 已是 projection。
- `provider_contracts.check_trace` 将 provider binding、Object Contract 和
  Concord protocol AST 组合为 `isoconformance.ConformanceVerdict`。
- application 需要 composition root 提供 provider-specific conformance
  evaluator；application 自身不得 import `profile_cia402`、
  `provider_moonecat` 或 `provider_profinet`。

### 持久端口

`isoproject/storage` 已固定且只固定三个端口：

1. `ProjectRevisionStore`
2. `RunJournalStore`
3. `ArtifactStore`

AR6 应复用它们。新增 Workbench report store、timeline store、evidence store
或 observation store 都会制造重复真相。in-memory adapter 已存在，适合 AR6
无外部副作用的 application 验收。

### 旧 Workbench 的问题

AR4 已删除旧 `workbench_shared` endpoint manifest、schema-name/generic
response decode、大量 feature-owned state store、独立 report/artifact aggregate
和 self-proof boolean。它们不得恢复。旧 native HTTP/JS build 代码只可作为
传输与 bundle 构建机制参考，不可作为语义模型参考。

## 目标发布边界

### `workbench_api`

- 只拥有四个顶层 read model：`ProjectReadModel`、`RunReadModel`、
  `ArtifactReadModel`、`HostReadModel`。
- 每个 route 使用具体 request/response type 和独立 strict canonical codec。
- 不发布 runtime endpoint manifest，不通过 schema name 选择 generic decoder。
- `ReportProjection`、`TimelineProjection`、`EvidenceProjection` 只存在于
  `ArtifactReadModel` 内，不能独立持久化。

### `workbench_server/application`

- 提供无 HTTP、无 UI 的 headless use case。
- composition 以函数和 catalog 注入：project compilation catalog factory、
  provider bundle catalog、runtime availability factory、run configuration
  factory、provider conformance registration。
- project replacement 先完整 decode/inspect/activate，再原子替换 active
  revision；失败不得改变旧 revision。
- start 只从当前 activated revision 提升 runnable，并为其中每条 exact
  assignment 选择、prepare、start provider adapter。
- session 保存 runnable 和 prepared adapters；active 期间 project replacement
  或 composition 变化都不能热切换它们。
- journal 使用单调 sequence；stream 是 journal 的 bounded cursor projection，
  disconnect/reconnect 不创建新的运行真相。
- terminal 或 cancel 都只生成一个 `RunArtifactBundle`。正常完成执行
  `stop -> cleanup`；cancel 产生 incomplete bundle 并执行 `cancel -> cleanup`。

### `workbench_server` composition root 与 executable

- 只有这里 import concrete profile/provider/backend package。
- 初始 fixture 同时包含 MoonECAT 与 PROFINET assignment，并允许 catalog 中
  存在未选 provider bundle。
- AR6 只注册 deterministic simulation backend，evidence 上限为
  `ContractTested`；不枚举或打开 NIC，不连接设备，不读取或生成 pcap/tshark，
  不声称 802.1AS 或真实 timing evidence。

### frontend

- JS frontend 只 import `workbench_api`。
- typed client 对每个 response 调用对应 strict decoder 后才更新 state。
- UI 只展示四个 read model，不拥有 compiler、runner、report 或 evidence
  aggregate。

## 验收纵切

1. 初始 multi-protocol project 激活为 runnable。
2. 一个 session 同时 prepare/start/poll/stop MoonECAT 与 PROFINET runner。
3. 两份 provider contribution、两份 conformance verdict 与 journal 合成一个
   terminal `RunArtifactBundle`。
4. Artifact read model 从该 bundle 投影 report/timeline/evidence。
5. cursor 早于 retained window 时返回明确 dropped count；多个 reader 不改变
   session。
6. cancel 总是 cleanup 并产生唯一 incomplete bundle。
7. invalid replacement 不改变 active revision；valid replacement 原子递增
   revision；已启动 session 的 runnable pin 不变。
8. workspace 外 typed client 只依赖 `workbench_api` 并通过具体 codec。
9. Hurl、lifecycle 和 deterministic frontend bundle gate 验证 transport；
   browser 不可用时必须记录 residual，不能伪称 browser PASS。

## 实现与审计结论

AR6 按上述边界实现为 `workbench_api`、`workbench_server/{application,
composition,cmd/main}`、只依赖 shared API 的 frontend，以及 workspace 外 typed
consumer。fresh-eyes audit 发现并修正了：active replacement 暴露旧 runnable、
candidate 在 storage 失败前替换 active slot、prepare 中途失败未清理、cancel 被 stop
语义阻塞、cancelled completed count 错报、terminal session id 可复用、artifact 缺
activated pin/完整 trace 与 verdict detail、typed boundary 只验 shape 不验关联、
application 内 `events` 与 `RunJournalStore` 双真相、terminal journal 早于 artifact
落盘、重试会重复 provider lifecycle、同 provider 多 assignment 仅按 provider id
关联、configuration factory 可改写 assignment session、trace header/terminal/reason
未验证、未引用 blob 丢失，以及 canonical codec 接受非 canonical 文本。最终已持久的
non-terminal event 只从 journal 读取；唯一 terminal event 作为 unit-of-work staged
record 参与 bundle 构造，再与 artifact 原子提交，提交后 journal 仍是 durable
sequence/event truth。Lockwire owner 公开 canonical trace bytes 和完整 blob table；
application-level 测试覆盖共享 store 重建、terminal/artifact 成对、conformance
fail-once retry 与同 provider 双 exact assignment。

验证覆盖全 workspace wasm/wasm-gc 各 `2945/2945`、JS `2946/2946`、native
`3088/3088`，workspace 外 typed consumer 四 target 各 `11/11` 且 native CLI PASS、
package boundary oracle（79 packages、185 source/interface facts）、public `.mbti`、
Hurl `20/20` requests
（含 valid replacement 200、stale revision 409、invalid project 422、invalid codec 400
与 replacement 后新 revision/digest 的 Start/Poll/Cancel）、deterministic gzip、Node
typed client、server lifecycle/port cleanup 和实际浏览器 Start/Poll/Cancel。Hurl request
body 与 route-specific encoder 的 compact canonical text 一致；deterministic gzip
为 `56146` bytes、SHA-256
`8a9a60a3cda23c1e0da139beb1ca157a6b72b496ac0e3f31878f3dee05a027b8`。fresh
lifecycle `_build/ar6-final-20260731`（port 8994）从真实 `/api/host` 响应校验并保存
no-live evidence 与非空 summary，`opens_nic`、`device_connected`、`pcap_verified`、
`tshark_verified`、`ieee_802_1as_verified`、`live_evidence_claim` 六项均为 false，且
`server_stopped=true`；它不再依赖进程被强制停止时可能尚未 flush 的 stdout。浏览器观察到四个 read model、
双 provider terminal artifact、cancel incomplete artifact、0 console warning/error、
无横向溢出；所有 live evidence 字段保持 false。

## 非目标

- 真实 NIC、device、pcap、tshark、802.1AS、现场 timing 或 live evidence。
- 动态 provider 加载、任意路径读取、上传即执行。
- active session 热切换 composition/provider/backend。
- 在 `isoproject` 内增加 Workbench-specific compiler 或 composition root。
