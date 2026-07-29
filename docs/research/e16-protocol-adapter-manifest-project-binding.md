# E16 协议适配器清单工程绑定研究

> 2026-07-29 E17 schema cleanup 回填：`ProviderSlot` 现只保留 `id + provider_id`；`ProtocolAdapterBinding` 不再重复 `provider_id`，`source_adapter_id` breaking rename 为 `trace_source_id`，不提供旧字段兼容。provider identity 由 slot exact 解析，manifest asset 来源由 composition catalog 持有。

## 范围

- 任务：把 E15 的进程级默认 manifest registry 提升为工程文档显式绑定；每个 Protocol Contract session 必须选择 exact provider slot、manifest/provider/source adapter 与 manifest digest，active revision 只编译已绑定 mapping。
- 运行阶段：工程声明摄取、preview/activate 与离线 protocol runtime plan；位于 provider manifest declaration 和未来 E5C3B2 live provider runner 之间。
- 证据类别：本地 MoonBit project model、JSON/YAML-like ingest、canonical document、manifest registry/compiler、typed backend/frontend、Hurl/lifecycle；不包含动态 provider load、NIC、device、capture、真实 timing 或 live evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E1 project/library model | `isoproject/IsoProject.mbt` | `LibraryRegistry` 持有 project-owned assets 与 provider slots；application 通过 `protocol_session_assets` 选择 Protocol Contract，但没有 runtime adapter 声明。 | 采纳为 binding owner | manifest binding 与 provider slot 同属工程声明，放在 library registry 可保持 provider/package/descriptor identity 可审计。 |
| E2 ingest/canonical document | `isoproject/ingest/ingest.mbt`、`isoproject/workbench_project_document/document.mbt` | JSON/YAML-like 解析到 typed project；canonical JSON 对 device/application/task/asset/provider/profile 排序，preview 通过后 activation 增加 revision 并重建 dependent stores。 | 扩展 | binding 必须进入文本摄取、canonical digest 与 preview verdict，不能只在 backend 内隐式补默认值。 |
| E6 Libraries inspection | `isoproject/workbench_library_registry/registry.mbt` | revision-bound read model 展示 package/asset/provider/application usage，provider runtime 与 filesystem verification 固定 false。 | 扩展 declaration inspection | Libraries 适合显示 binding 原始声明及 provider-slot/session 引用状态，但不解析 manifest 内容或验证 provider runtime。 |
| E12 Protocol session assessment | `isoproject/protocol_session_binding/assessment.mbt` | application+protocol asset 唯一确定 session target，并生成 global edge/local projection；missing/ambiguous/wrong-kind fail closed。 | 复用 target identity | adapter binding 的 session key 必须与 E12 application/asset target 一致，不能另造弱字符串 namespace。 |
| E15 manifest registry/compiler | `isoproject/workbench_protocol_monitor/{manifest.mbt,manifest_types.mbt,catalog.mbt}` | strict manifest text ingest、order-independent digest、registry conflict gate 与 E14 catalog compiler 已完成；当前默认把 registry 内全部 mapping 直接交给 compiler。 | 增加 project selection 层 | E16 在 registry validation 后、E14 catalog 前按 exact binding 选择 mapping；invalid binding 不创建 epoch。 |
| E5C6 project lifecycle | `isoproject/workbench_project_document/document.mbt`、`isoproject/workbench_backend/server.mbt` | preview candidate digest-bound；activate 时 runtime/contract/protocol/runner/report/artifact store 原子替换。 | 复用 | binding assessment 必须参与 preview readiness，activation 后 protocol monitor 用同一 project revision 重算。 |
| 架构 runtime 配置与 provider 选择 | `docs/Isochronon-architecture.md` §4⑥、§5.3、§5.5 | Π 实现映射是可 diff 的运行时数据表；provider implementation 由最终入口显式选择，核心不反向加载外部实现。 | 采纳数据声明，拒绝动态加载 | E16 只声明和选择 embedded manifest，不读取任意路径、不执行 provider。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 工程声明 | `ProtocolAdapterBinding` 置于 `LibraryRegistry.protocol_adapter_bindings` | id、application/protocol asset、provider slot、manifest/provider/source adapter、manifest digest | 一条声明完整绑定 project session、provider declaration 与 E15 immutable content identity。 |
| 文本迁移 | JSON `libraries.protocol_adapter_bindings` 必填；YAML-like `protocol_adapter_binding:` 可重复 | 旧 JSON 缺字段 parse failure；旧 YAML 有 protocol session 但无 binding 时 lint-invalid | 不允许 backend 静默回填默认 manifest；迁移边界明确 fail closed。 |
| Canonical project | binding 按完整 length-prefixed identity key 排序后写入 canonical JSON | preview digest、artifact embedded project、revision replacement | 声明顺序不改变 project digest，任一 provider/manifest/digest/target 改动都会改变 digest。 |
| Declaration lint | project/library 层检查空字段、duplicate id/target、application/session/provider slot 引用与 provider identity | `IsoProject::lint`、Libraries resource | 不依赖 manifest package即可拒绝结构错误，并在 Libraries UI 保留原始声明。 |
| Manifest binding assessment | `WorkbenchProtocolAdapterBindingResource/Issue` 与 order-independent binding digest | E15 registry assessment、Protocols resource | 检查 manifest/provider/digest/source adapter/mapping exact match，区分 manifest 本体错误与 project binding 错误。 |
| Compiler selection | validated binding 选择唯一 manifest mapping，再构造 E14 catalog | `compile_workbench_protocol_adapter_manifest_registry` | registry 中 unbound mapping、project 中 missing/orphan/ambiguous/stale binding 都 fail closed；E14 继续唯一负责 edge/role/device 编译。 |
| Preview gate | project document store 持有同一 manifest registry并组合 lint+binding issues | preview/activate/artifact import | stale digest 和 unknown manifest 在 activation 前返回 422，不产生 revision/reset 空窗。 |
| Typed inspection | Libraries 展示声明；Protocols 展示 resolved binding、digest、mapping 与 issue | shared response、response boundary、frontend、Hurl/lifecycle | 操作者可同时看到 project intent 与 compiler resolution，仍不把 declaration 提升为 runtime/live evidence。 |

## 风险与开放问题

- project 根包不能依赖具体 provider 实现；fixture 中 manifest digest 应作为持久化声明字面量保存，由 E16 cross-package test 与 provider 当前 canonical digest 对照，变化时显式迁移 project 文档。
- provider slot 的 `provider_id` 必须与 manifest `provider_id` 完全一致；现有 `sim-provider`/`moonecat-provider` 不能冒充 CIA402 deterministic scenario provider，需要新增独立 slot。
- manifest registry 可以包含多 provider，但本轮采用 closed-world activation：每个 project session 恰有一个 binding、每个 registry mapping 恰被一个 binding 选择；未绑定 mapping 被拒绝，避免全局 registry 内容静默影响 active revision。
- Libraries 层只验证 declaration shape 与 project/provider-slot 引用；manifest content/digest/source adapter 由 protocol monitor assessment 验证，不能在两处复制 canonicalizer。
- browser plugin 若仍不可用，保留 desktop/mobile visual residual；MoonBit typed boundary、served JS 与 HTTP lifecycle 不能替代视觉 PASS。
- E5C3B2/E5V/D57V/D1V/D2V/R1V 继续 Deferred/Blocked；E16 不动态加载 provider、不打开 NIC、不生成 pcap/tshark 或真实 timing/板级证据。

## 实现目标

- `isoproject/IsoProject.mbt`、`isoproject/ingest/ingest.mbt`：binding model、fixture/provider slot、JSON/YAML-like ingest、基础 declaration lint。
- `isoproject/workbench_project_document/{moon.pkg,document.mbt,types.mbt,document_wbtest.mbt}`：canonical binding、manifest-aware preview/active verdict、old-document/stale-digest rejection。
- `isoproject/workbench_library_registry/registry.mbt`：binding declaration resource/count/status/issue 与 Libraries inspection。
- `isoproject/workbench_protocol_monitor/{manifest_types.mbt,manifest.mbt,types.mbt,monitor.mbt}`：binding assessment/digest、exact mapping selection、fail-closed epoch 与 typed provenance。
- ingest/library/document/protocol monitor/runner/report/response tests：默认 CIA402、双 session/双 provider、duplicate/missing/orphan/stale/mismatch、revision replacement 与 defensive copy。
- shared/backend/frontend/Hurl/lifecycle/README/TASKS：Libraries/Protocols inspection、preview rejection、activation reset、no-live 边界、audit/validation/backfill。

## 来源

- `TASKS.md`，访问日期 2026-07-12：E16 范围、验收与 live blocker。
- `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.3、§5.5，访问日期 2026-07-12：Protocol Contract、Π runtime table、provider implementation 选择与运行时解析边界。
- `docs/research/e15-protocol-runtime-adapter-manifest.md`，访问日期 2026-07-12：manifest schema/digest/registry/compiler 与 embedded-only 开放边界。
- `docs/research/e6-workbench-library-registry-inspection.md`，访问日期 2026-07-12：LibraryRegistry declaration inspection 与 unverified/no-live 语义。
- `isoproject/IsoProject.mbt`、`isoproject/ingest/ingest.mbt`、`isoproject/workbench_project_document/document.mbt`，访问日期 2026-07-12：当前 project model、文本摄取、canonical digest 与 activation lifecycle。
- `isoproject/protocol_session_binding/assessment.mbt`、`isoproject/workbench_protocol_monitor/{manifest.mbt,catalog.mbt,monitor.mbt}`，访问日期 2026-07-12：session target identity、manifest registry 与 E14 compiler 边界。
