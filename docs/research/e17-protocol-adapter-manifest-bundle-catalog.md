# E17 协议适配器清单 Bundle Catalog 研究

## 范围

- 任务：在 E15 manifest registry 与 E16 project binding 之前增加 composition-owned embedded manifest bundle catalog；按 project revision 的 exact `provider_id + manifest_id` binding 选择有界文本 asset，再构造只含已选 asset 的 per-revision registry。
- 运行阶段：最终 backend composition、工程 preview/activate 与离线 protocol runtime plan；位于 provider-owned companion asset 和 E15 typed manifest ingest 之间。
- 证据类别：本地 MoonBit descriptor/catalog/resolver、project lifecycle、typed backend/frontend、Hurl；不包含动态 provider load、任意文件路径、NIC、device、capture、真实 timing 或 live evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E15 provider manifest | `fieldbus_core/cia402_scenario_loop/runtime_adapter_manifest.mbt`、`isoproject/workbench_protocol_monitor/manifest.mbt` | CIA402 provider 导出 embedded JSON text；workbench typed parser 校验 schema/version/content digest，registry 检查 manifest/provider/mapping/rule/selector 冲突。 | 采纳 parser/compiler，替换默认注入点 | E17 不复制 manifest canonicalizer；只在其前面决定哪些 provider text 进入 registry。 |
| E16 project binding | `isoproject/IsoProject.mbt`、`isoproject/workbench_protocol_monitor/manifest.mbt` | 每个 project session binding 固定 provider slot、manifest、`trace_source_id` 与 digest；provider identity 由 slot 唯一解析，registry 中解析后的未绑定 mapping 会以 `unbound-provider-manifest-mapping` 拒绝。 | 保留 closed-world gate并去掉重复字段 | “额外未选 bundle asset 不影响 activation”应通过先选择 asset 达成，不应放宽 registry 对已解析 manifest 的完整消费要求。 |
| E16 project lifecycle | `isoproject/workbench_project_document/document.mbt` | document store 复制单一 registry，preview 与 active resource 对相同 registry 编译；backend activation 原子替换 protocol/runner/report stores。 | 改持 bundle catalog | 每个 candidate/active revision 应重新按 binding 选择 asset，避免进程级全量 registry 静默影响工程。 |
| 当前 production composition | `isoproject/workbench_backend/server.mbt` | backend state 直接调用 document/protocol store 默认构造器；默认 registry 由 protocol monitor 包反向取得 CIA402 provider text。 | 拒绝隐式默认作为 production 选择 | 架构 §5.2 的 implementation 选择应由最终入口显式组装；core resolver 不动态发现 provider。 |
| Provider implementation / companion asset 边界 | `docs/Isochronon-architecture.md` §4⑥、§5.2、§5.3、§5.5 | 最终入口显式选择 implementation；Π 映射是可 diff 的运行时表；协议/工程核心不反向加载外部实现。 | 采纳 typed companion descriptor + entry-owned catalog | descriptor 只携带 immutable bounded text 与来源 identity，不提供代码加载、文件读取或 provider execution。 |
| Libraries / Protocols / runner / report | `isoproject/workbench_library_registry/registry.mbt`、`workbench_protocol_monitor/types.mbt`、`workbench_runner/types.mbt`、`workbench_report/types.mbt` | 已展示 project binding、manifest/provider/digest/mapping provenance，但没有 bundle asset/source provenance。 | 扩展 | operator 需要区分 project 声明、bundle source、decoded registry 与 runtime observation，且所有 live flags 继续为 false。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Provider-owned companion descriptor | `ProtocolAdapterManifestAsset` 放在 provider-neutral `fieldbus_core/protocol_adapter_manifest_asset`；CIA402 provider 导出 `cia402_protocol_runtime_adapter_manifest_asset()` | `asset_id`、manifest/provider/digest、embedded text、source package/symbol | provider 包拥有文本和来源；workbench 只消费普通 typed value，不产生 fieldbus_core → isoproject 反向依赖。 |
| Composition catalog | `WorkbenchProtocolAdapterManifestBundleCatalog` | `new().with_asset(asset)`、defensive `assets()` | final backend 显式注册 companion assets；数组复制且 asset value 不暴露可变内部状态。 |
| Per-revision resolver | `resolve_workbench_protocol_adapter_manifest_bundle(project, revision, catalog)` | 先做 descriptor/duplicate/identity/source/bounds 检查，再按 exact binding 选择唯一 asset，最后构造 E15 registry | 未选合法 asset 不解析、不进入 registry；catalog/bounds 失败时 selected text 也不进 parser；选中 asset 继续服从 E15/E16 closed-world 规则。 |
| Bundle resource 与 digest | order-independent catalog digest、raw content digest、selected binding IDs、decoded/selected counts、stable issues | Project summary、Libraries、Protocols、Hurl/frontend | 能检查声明顺序无关、defensive copy、实际选择与未选择 entry，同时不把 raw text 暴露给 API。 |
| 选择失败 | stable bundle issues：missing、duplicate asset/source、ambiguous identity/binding source、oversize、descriptor/content identity 与 digest mismatch | preview 422、monitor not-ready、无 epoch | bundle 错误在 activation 前 fail closed；解析后的未消费 mapping 仍由 E16 `unbound-provider-manifest-mapping` 拒绝。 |
| Composition ownership | `workbench_backend_protocol_adapter_manifest_bundle_catalog()` 在 native backend 中显式组装 | backend state 将同一 catalog 传给 document store、Libraries resource 与 protocol store | production 路径不再依赖 store 内部的单一 registry 默认注入；revision replacement 使用同一 composition inventory。 |
| Provenance | mapping plan / epoch / runner / report 增加 bundle asset id、source package、source symbol | REST/WebSocket/report/artifact/UI | 证明运行计划来自哪个 embedded companion asset；provider connected/runtime verified、trace verified 与 live evidence 仍保持 false。 |

## 风险与开放问题

- 未选 asset 只检查 descriptor shape、重复 identity/source、UTF-8 byte bound 与 raw content digest，不做 manifest JSON decode；因此一个合法描述符但内容损坏的未选 asset 不阻断当前工程，只有被 binding 选择时才 fail closed。
- `SimDigest` 继续是仓库内确定性 identity，不替代发布签名、SHA-256、包来源认证或动态插件信任策略。
- 同一个 selected manifest 内可以服务多个 project bindings，但每个解析后 mapping 仍必须恰好被一个 binding 消费；同一 binding 解析到多个 bundle source 必须拒绝。
- E17 不提供 path/upload execution、filesystem read、dynamic library/provider load、provider connect、NIC/capture/timing/device evidence。
- E5C3B2/E5V/D57V/D1V/D2V/R1V 的真实 provider/runtime/live evidence 状态不变。

## 已接受裁决及落实位置

| 裁决 | 固定结论 | 文档/实现落点 |
| --- | --- | --- |
| Lockwire 边界 | Lockwire 只拥有 frame/byte、time、event order、fault、scenario、record/replay 和 backend replacement；不拥有协议语义、MPST、Object Contract 或工程模型。 | `docs/Isochronon-architecture.md` §1、§4⑥；`docs/lockwire-plan.md` §0.2。 |
| 三个组合面 | implementation selection、embedded manifest bundle catalog、runner assignments 分离，只以稳定 `provider_id` 连接；E17 只实现第二项。 | `docs/Isochronon-architecture.md` §4⑥、§5.2；E5C3B2 拆为 A1/A2。 |
| 工程模型去重 | `ProviderSlot = { id, provider_id }`；`ProtocolAdapterBinding` 不重复 `provider_id`，将 `source_adapter_id` 固定命名为 `trace_source_id`，不保留 package/path/live 状态。实验阶段直接 schema break，不提供兼容字段。 | `isoproject/IsoProject.mbt`、JSON/YAML ingest、canonical document、shared schemas。 |
| Project / Plan / Assignment | project document 是持久声明真源；`RunProfilePlan` 是由 active revision 编译的执行视图；runner assignments 是未来把 plan/session/task 交给 runtime producer 的 composition 数据。`count_slaves` 是 commissioning action。 | `docs/Isochronon-architecture.md` §4⑥；E5C3B2A1/A2。 |
| Catalog 所有权 | provider-neutral asset descriptor 放在 `fieldbus_core/protocol_adapter_manifest_asset`；provider 导出 immutable asset；final backend 显式登记。production 只登记 CIA402，双 provider 仅测试注入。 | `fieldbus_core/cia402_scenario_loop`、`isoproject/workbench_backend/server.mbt`。 |
| 有界与解析时机 | catalog 最多 64 asset，单项 64 KiB UTF-8，总量 1 MiB；所有 descriptor/duplicate/raw bound 先检查，未选 text 不 decode，selected text 必须 exact identity/digest/canonical 一致。 | `workbench_protocol_monitor/bundle*.mbt`。 |
| 唯一选择与消费 | exact key 为 `provider_id + manifest_id`；duplicate identity 即 ambiguous，无顺序回退。一个 asset 可服务多个 binding 且只解析一次；每个 binding 唯一 source、每个 decoded mapping 恰好消费。 | bundle resolver + E15 registry closed-world gate。 |
| 稳定资源与 digest | catalog digest 覆盖全部 asset，resolution digest 覆盖 selection + registry；二者与声明顺序无关、使用 `SimDigest`，generation 不进入内容 digest。资源不返回 raw text并 defensive copy。 | bundle resource、Libraries/Protocols REST、tests。 |
| Issue policy | 所有错误都计数并稳定排序，最多保留 128 条，公开 total/retained/dropped；不以第一错短路。 | bundle assessment 与负例 tests。 |
| Composition generation | 统一 positive `workbench_composition_generation`，production 为 1；只允许运行前替换，active session 不热切换。preview/activate 同时钉住 generation、catalog digest、resolution digest。 | project document store、backend composition、activation tests。 |
| Provenance | plan/monitor/runner/report/artifact 传播 asset id、source package/symbol、generation、catalog/resolution digest；`document_digest` 仍只覆盖 project。artifact import 必须用当前 composition 重新 preview，缺失或不匹配时拒绝。 | Protocols、Runner、report export、detached artifact import。 |
| no-live 边界 | 不接受 project path/upload execution、filesystem read、dynamic provider load；provider connected/runtime verified/NIC/capture/timing/live evidence 全部保持 false。 | 全部 bundle/monitor/library/runner/report/artifact resources 与 Hurl。 |

## 后续任务裁决

- `B8-LOCKWIRE-LIVE-TRANSPORT-BREAKING-MIGRATION` 在 B7 已完成后转为 `Open`；它只迁移 transport/Link Session，不承载工程 binding、manifest 或协议动作。
- `E5C3B2A1-WORKBENCH-COMMISSIONING-ACTION-BINDING` 在 E17 与 B8 后接 `count_slaves` 等显式 commissioning action；sim/replay/fault 可离线运行，live 未授权时 fail closed。
- `E5C3B2A2-WORKBENCH-RUNTIME-RUNNER-ASSIGNMENTS` 继续 `Deferred`；它未来用 provider-owned runner adapter 替换当前 `RuntimeProfile.lockwire_backend` 的占位分派，并承担真实 connect/disconnect/reconnect、timing、backpressure 与 cleanup。
- `E5V-WORKBENCH-LIVE-EVIDENCE` 保持 `Blocked`，继续独立要求 NIC、设备、权限、pcap/tshark 与现场运行窗口。

## 实现目标

- `fieldbus_core/protocol_adapter_manifest_asset/{moon.pkg,asset.mbt}`：provider-neutral immutable embedded asset descriptor。
- `fieldbus_core/cia402_scenario_loop/{moon.pkg,runtime_adapter_manifest.mbt}`：provider-owned CIA402 descriptor export。
- `isoproject/workbench_protocol_monitor/{moon.pkg,bundle_types.mbt,bundle.mbt,bundle_wbtest.mbt}`：catalog、resolver、canonical digest、selection issues、per-revision registry 与双 provider/额外未选/负例/defensive copy 测试。
- `isoproject/workbench_project_document/*`、`workbench_library_registry/*`、`workbench_protocol_monitor/*`：bundle-aware preview/active/inspection 与 revision replacement。
- `isoproject/workbench_backend/server.mbt`：final composition 显式注册 companion asset，并向 document/library/protocol stores 传递同一 catalog。
- mapping plan、monitor epoch、runner/report/shared response/front-end/Hurl/lifecycle：传播与检查 bundle asset/source provenance。
- `isoproject/README.mbt.md`、`TASKS.md`：记录能力、限制、审计和验证证据。

## 实施、审计与验证结果

- 实现完成：provider-neutral descriptor、CIA402 provider-owned immutable asset、functional bounded catalog、per-revision exact resolver、project preview/activate pinning、Libraries/Protocols inspection，以及 plan/monitor/runner/report/artifact provenance 已接通。production composition generation 固定为 1，且只显式注册 CIA402。
- schema cleanup 完成：`ProviderSlot` 仅保留 `id + provider_id`；`ProtocolAdapterBinding` 不重复 provider，`source_adapter_id` breaking rename 为 `trace_source_id`；manifest schema 升为 v2，不提供兼容字段。
- fresh-eyes audit 最终 `PASS`，Critical/High/Medium/Low 均为 0。审计收口了 duplicate source identity、invalid catalog 完整排序、bounds-before-decode、selected text 单次解析复用、artifact import `409` shared contract、Libraries/Protocols UI inspection、旧 provider 字段残留、runner mixed-composition start/complete fail-closed，以及 WebSocket lifecycle 的有界分片读取。
- `moon check --target all`、`moon info`、E17 变更文件的 `moon fmt --check`、PowerShell AST、`hurlfmt --check`、`git diff --check` 均通过。全 workspace `moon fmt --check` 仍被三个未纳入本任务的旧 `options("is-main")` package（`fieldbus_core/cmd/main`、`isoproject/cmd/main`、`lockwire/plugin_smoke_cmd`）阻断，本轮未扩大范围改写。`moon test --target all`：wasm `3570/3570`、wasm-gc `3570/3570`、JS `3573/3573`、native `3735/3735`。
- deterministic frontend bundle gate 通过：gzip `266791` bytes、SHA256 `c0fabaf4d97662d3344fe8864c698b88af89897d8fe7e8a4106609e58073c7f5`；Hurl `127.0.0.1:9070` 通过；lifecycle `9071` 与 fresh backend `9072` 通过。首轮 lifecycle 暴露的 16 KiB 单帧脚本假设已改为 16 KiB fragment、1 MiB 总消息上限的 bounded assembly，并完整重跑。
- 本轮没有动态加载 provider、读取工程路径、打开 NIC、扫描设备、收发 live frame 或产生 pcap/tshark/真实 timing/板级 evidence；B8 为 `Open`，E5C3B2A1/A2 为 `Deferred`，E5V 保持 `Blocked`。

## 来源

- `TASKS.md`，访问日期 2026-07-29：E17 范围、验收、no-live blocker 与一任务一提交要求。
- `docs/Isochronon-architecture.md` §4⑥、§5.2、§5.3、§5.5，访问日期 2026-07-29：最终入口 implementation 选择、Π 运行时数据表与能力边界。
- `docs/research/e15-protocol-runtime-adapter-manifest.md`，访问日期 2026-07-29：provider-owned manifest、canonical digest 与 registry compiler。
- `docs/research/e16-protocol-adapter-manifest-project-binding.md`，访问日期 2026-07-29：project-owned exact binding、closed-world registry 与 preview/activate gate。
- `fieldbus_core/cia402_scenario_loop/runtime_adapter_manifest.mbt`，访问日期 2026-07-29：当前 provider-owned embedded CIA402 manifest text。
- `isoproject/workbench_protocol_monitor/{manifest.mbt,manifest_types.mbt,monitor.mbt,types.mbt}`，访问日期 2026-07-29：当前 registry/compiler/monitor 与 provenance surface。
- `isoproject/workbench_project_document/document.mbt`、`isoproject/workbench_backend/server.mbt`，访问日期 2026-07-29：当前单一 registry 注入、revision lifecycle 与 production composition。
