# E15 协议运行时适配器清单研究

> 2026-07-29 E17 回填：manifest 已 breaking 升为 `isoproject.protocol-runtime-adapter-manifest.v2` / version 2，并将 `source_adapter_id` 固定命名为 `trace_source_id`；provider text 由 final composition 的 bounded embedded bundle catalog 选择。下文 v1/单 registry 表述保留为 E15 历史基线，当前边界见 `e17-protocol-adapter-manifest-bundle-catalog.md`。

## 范围

- 任务：把 E14 的 code-owned runtime mapping definition 提升为 provider-owned、版本化、可摘要的 adapter manifest，并在进入 catalog compiler 前完成文本摄取与 registry 冲突检查。
- 运行阶段：工程工作台的离线 provider handoff declaration；位于 project Protocol Contract plan 与未来真实 provider runner binding 之间。
- 证据类别：本地 MoonBit JSON decode、canonical digest、registry/compiler、typed backend/frontend、Hurl；不包含 provider connect、NIC、capture、真实 timing、pcap/tshark 或板级 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E14 runtime mapping catalog | `isoproject/workbench_protocol_monitor/catalog_types.mbt`、`catalog.mbt` | 显式 definition 已包含 application/asset/protocol/source adapter/session namespace/terminal policy 与 exact rules；compiler 能拒绝 session、edge、selector、endpoint 和 terminal policy 错误。 | 采纳 | E15 只增加声明来源、版本、摘要和 registry 层，不重复实现 protocol edge 编译。 |
| E14 per-session monitor store | `isoproject/workbench_protocol_monitor/monitor.mbt` | catalog invalid/ambiguous 时不创建 epoch；每个 source adapter 唯一选择一个 mapping。 | 采纳 | manifest registry invalid 时也必须沿用同一 fail-closed 执行边界。 |
| CIA402 provider package | `fieldbus_core/cia402_scenario_loop` | 确定性 scenario runner 是 `cia402-deterministic-runner` 的实际代码所有者。 | 采纳 | manifest 稳定文本与九条规则应由 provider 包导出，workbench 只负责解析、校验和编译，避免重复声明所有权。 |
| 工程文档摄取 | `isoproject/ingest/ingest.mbt`、`isoproject/workbench_project_document/document.mbt` | 使用 `@json.parse`/typed decode，canonical representation 排序后计算 deterministic `SimDigest`，preview/activate 不读取任意外部路径。 | 采纳 | manifest text 由调用者或 embedded registry 提供，backend 不接受文件路径；摘要从排序后的语义字段计算。 |
| Provider handoff manifest | `docs/research/d71-provider-harness-handoff-manifest.md` | provider seam 通过 manifest、digest、checker 与 evidence slot 交接，同时明确 no-live。 | 采纳边界，拒绝 PowerShell 工件形状 | E15 复用 provider-owned/no-live/provenance 思路，但运行时声明正确性应由 MoonBit typed parser/compiler 持有，不引入脚本主逻辑。 |
| sibling PROFINET 前后端共享构架 | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`；`profinet_master_backend/shared/contract.mbt`、`profinet_master_backend/server/api.hurl`、`profinet_master_frontend/app/main.mbt` | shared typed DTO 由 backend 与 frontend 共用，Hurl 在真实本机 server 上固定状态码和 JSON 形状；live 操作先过显式 gate。 | 采纳 shared/Hurl 组织，拒绝其扁平操作信封 | IsoProject 已有 feature-owned resource 与 response boundary，E15 应扩展现有 `/api/runtime/protocols` v2 resource，不新建平行命令 API。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 文本清单 | `WorkbenchProtocolAdapterManifest` + `parse_workbench_protocol_adapter_manifest` | package-local JSON text ingest；schema `isoproject.protocol-runtime-adapter-manifest.v1`、version `1` | 字段完整 typed decode；unsupported schema/version 与 malformed JSON 可给稳定 issue。 |
| 语义摘要 | `workbench_protocol_adapter_manifest_digest` | 对 schema/version/manifest/provider 与排序后的 mapping/rule 全字段计算 `SimDigest` | 声明顺序不影响 digest，任何 selector、endpoint、policy 或 provenance 改动都会改变 digest。 |
| Provider registry | `WorkbenchProtocolAdapterManifestRegistry` | `new().with_manifest_text(text)`；defensive text copy | 一次检查 duplicate provider/manifest/mapping/adapter/rule/selector、digest mismatch 与跨 manifest 冲突，不读取任意路径。 |
| Compiler bridge | `compile_workbench_protocol_adapter_manifest_registry(project, revision, registry)` | 先 manifest assessment，再构造 E14 catalog 并补 plan provenance | unknown project target 和 edge/role/device 继续由 E14 compiler 单一负责；任一 manifest issue 时 monitor 不创建 epoch。 |
| 迁移边界 | `WorkbenchProtocolMonitorStore::new` 默认 manifest；`new_with_catalog` 显式 legacy | backend/正常 fixture 使用 manifest；E14 负例继续直接注入 catalog | 保留 direct catalog 测试和嵌入方兼容能力，同时资源明确 `legacy-direct-catalog`，不伪造 provider manifest provenance。 |
| Typed inspection | `/api/runtime/protocols` 增加 registry digest、manifest/provider/count/issue 与 selected plan provenance | shared response、response boundary、Protocols UI、Hurl/lifecycle | 操作者可以从 monitor/report 追溯 mapping 来自哪个 provider manifest，而不会把声明提升为 live evidence。 |

## 风险与开放问题

- v1 只接受 embedded/in-memory JSON text，不提供任意 filesystem path、上传执行或动态 provider load；未来配置入口需要独立权限、容量与签名策略。
- `SimDigest` 是仓库内确定性完整性标识，不替代发布签名、SHA-256 artifact 校验或供应链认证。
- 一个 provider 在 v1 registry 中只允许一个 manifest；后续若需要分片，应先定义 provider bundle/version ordering，不能静默合并。
- manifest provenance 可以进入 runner/report，但 `provider_runtime_verified`、`trace_source_verified`、NIC/capture/timing/live evidence 必须保持 false。

## 实现目标

- `isoproject/workbench_protocol_monitor/manifest_types.mbt`：typed manifest、resource、issue、registry assessment 与 no-live predicate。
- `fieldbus_core/cia402_scenario_loop/runtime_adapter_manifest.mbt`：provider-owned CIA402 manifest 文本、规则与声明摘要。
- `isoproject/workbench_protocol_monitor/manifest.mbt`：JSON ingest、独立 canonical digest 校验、embedded provider text registry validation、E14 compiler bridge。
- `isoproject/workbench_protocol_monitor/manifest_wbtest.mbt`：顺序无关 digest、schema/version/digest/duplicate/cross-manifest/unknown target 负例、双 manifest session fixture与 defensive copy。
- `isoproject/workbench_protocol_monitor/monitor.mbt`、`types.mbt`：默认 manifest 构造、legacy direct catalog 迁移边界、manifest provenance 与 fail-closed epoch。
- runner/report/shared/response-boundary/frontend/Hurl/lifecycle：传播并校验 manifest provenance，不增加 endpoint，不读取文件路径。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 E15 能力、限制、审计和验证证据。

## 来源

- `TASKS.md`，访问日期 2026-07-12：E15 范围、验收与 live blocker。
- `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.5，访问日期 2026-07-12：Protocol Contract、project/provider/runtime 分层。
- `docs/research/e14-protocol-runtime-mapping-catalog.md`，访问日期 2026-07-12：E14 compiler、multi-session 与 provider-owned manifest 开放问题。
- `isoproject/workbench_protocol_monitor/{catalog_types.mbt,catalog.mbt,monitor.mbt}`，访问日期 2026-07-12：当前 mapping catalog 和 monitor epoch 边界。
- `fieldbus_core/cia402_scenario_loop/{scenario.mbt,runtime_adapter_manifest.mbt}`，访问日期 2026-07-12：CIA402 provider runner 与 provider-owned manifest 文本所有权。
- `isoproject/ingest/ingest.mbt`、`isoproject/workbench_project_document/document.mbt`，访问日期 2026-07-12：typed JSON ingest 与 canonical digest 模式。
- `docs/research/d71-provider-harness-handoff-manifest.md`，访问日期 2026-07-12：provider handoff manifest/no-live 边界。
- `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，访问日期 2026-07-12：已检查 `profinet_master_backend/shared/contract.mbt`、`profinet_master_backend/server/api.hurl`、`profinet_master_frontend/app/main.mbt`。
