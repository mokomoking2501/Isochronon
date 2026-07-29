# E5C10 工程工作台离线工件导入预览研究

## 范围

- 任务：让 E5C9 offline artifact bundle 在 backend restart、不同 active revision 或不同 active project 下先做 detached integrity inspection，再把 embedded canonical project 送入 E5C6 preview/lint，最后仍由现有 sequence+digest Activate 显式切换工程。
- 运行阶段：engineering artifact 的离线 import/check 与 project preview，不进入 provider runtime，不打开 NIC，不恢复 runner/report/artifact current。
- 证据类别：本地架构、当前 MoonBit 实现、本机 sibling shared/backend/Hurl 参考、目标无关单测与本机 HTTP lifecycle；不包含实机、抓包、来源认证或 live evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 工程框架研究 | `docs/research/e1-engineering-framework-design.md` | `CommissioningFlow` 明确包含 `scan/import/check/run/record/replay/report`，`RunArtifact` 是工程交付件；live evidence 缺失时必须保持 missing。 | 采纳 | E5C9 已完成 bundle generate/export/contextual verify，但尚未把 detached import 接回 project preview。 |
| E5C6 project lifecycle | `isoproject/workbench_project_document/{document,types}.mbt` | `preview(text)` 先清旧候选、解析/lint、生成 canonical JSON/digest 和单调 sequence；`activate` 只接受 latest sequence+digest，并递增 revision、触发既有 stores reset。 | 采纳其 preview/activate owner，不复制解析器 | import 成功后应调用同一个 preview；失败必须在调用 preview 前结束，否则 tampered bundle 会误清旧候选。 |
| E5C9 bundle owner | `isoproject/workbench_artifact_bundle/{bundle,types}.mbt` | `bundle_integrity_issues` 校验固定三成员、UTF-8 byte count、payload/overall deterministic digest 与 no-live 边界；`verify` 继续解析 canonical report、重建 plan，但最后要求 active project/document/store revision 一致。 | 拆分 detached 与 contextual 两阶段 | member/digest/report/project/plan 内部检查可复用；active context 409 仍由原 `verify` 保留，import 不应把不同 revision 误判为 tampered。 |
| Backend bounded reader | `isoproject/workbench_backend/server.mbt` | project preview 受 65,536 bytes 限制；artifact verify 受 262,144 bytes 限制；声明超限或 capacity+1 chunked/unknown body 返回完整 413、`Connection: close` 与 EOF。 | 原样复用 | import 与 verify 都接收同一 bundle wire shape，必须保持相同 stalled-body/memory 上限。 |
| Shared contract 与浏览器 consumer | `isoproject/workbench_shared/contract.mbt`、`isoproject_workbench_frontend/app/main.mbt`、`isoproject/workbench_backend/frontend.mbt` | 32-entry manifest 统一 method/path/media/schema/status；行为脚本通过 `apiFetch` 消费 shared contract，epoch guard 防 activation 后旧 async response 回写。 | 采纳 | import 是 raw bundle，无新 request DTO；增加一个 shared endpoint，并在 file read、response、JSON body 后复核 epoch。 |
| Stateful Hurl/lifecycle | `isoproject/workbench_backend/api.hurl`、`scripts/workbench-{hurl-api,backend-api-smoke}.ps1` | Hurl 覆盖常规状态矩阵；PowerShell 覆盖真实 stalled body、runner/report/bundle 生命周期、跨 revision 和 cleanup。 | 采纳职责分工 | Hurl 负责 malformed/unsupported；lifecycle 负责有效 old bundle cross-revision import、preview replacement、explicit activation 和 262,145-byte transport。 |
| 本机 PROFINET sibling | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a` 的 `profinet_master_backend/shared/contract.mbt`、`server/main.mbt`、`server/api.hurl` | shared DTO/Hurl 分层可复用；backend 的 offline analyze 仍是无 project revision 的扁平 response，没有 bundle import/preview，POST handler 直接读取完整 body。 | 采纳 shared/Hurl 分层，拒绝其 upload/body/state shape | E5C10 必须保留 Isochronon 的 bounded reader、project revision、preview candidate 和 no-live provenance 语义。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Detached owner | `WorkbenchOfflineArtifactBundleImportInspection` | `workbench_artifact_bundle` public outcome | 先校验 wire/schema/member/digest，再解析 canonical report 与 embedded project，重建 E3 plan；不读取 active store。 |
| 结果分支 | `Ready(inspection, project_text)` / `Rejected(inspection)` | backend composition | backend 只能在 `Ready` 时调用 document preview，从类型分支上阻止失败输入清空 latest preview。 |
| 内部一致性 | manifest ↔ project preview digest/text/id ↔ report revision/identity ↔ regenerated plan | detached inspect | `integrity_verified=true` 只表示 bundle 自洽；不表示来源认证、active context 或 live evidence。 |
| Import response | `WorkbenchOfflineArtifactBundleImportResponse` | schema `isoproject.workbench.offline-artifact-import.v2`（E17 后） | 返回 source project/revision/report/bundle identity、source composition generation/catalog/resolution digest、`source_context_current`、active context 和嵌套 `WorkbenchProjectDocumentPreviewResponse`；失败 preview 为 `None`，当前 composition 不匹配返回 `composition-mismatch`。 |
| HTTP endpoint | `POST /api/project/document/import-artifact` | shared id `project-artifact-import` | raw `application/json` bundle，状态 `200/400/413/422`；成功只更新 latest preview，不能自动 activate。 |
| 容量与关闭 | 262,144-byte bounded request | backend existing bounded reader | declared 262,145 与 stalled chunked capacity+1 都需 413+close+EOF；embedded project 再由 E5C6 65,536 gate 防守。 |
| Context | `source_context_current` | manifest id/revision/document digest 对比 import 前 active document | 只作信息字段；false 不阻塞 detached import，true 也不提升 evidence。 |
| UI lifecycle | Project panel `Import` file input + import metadata | `frontend.mbt` | 成功把嵌套 canonical preview 写入 editor；manual edit/preview 清 import metadata，old import sequence 经现有 Activate 返回 stale-preview。 |
| Async gate | `projectEpoch` + project-document busy | file read、HTTP response/body/error | backend activation/reload 跨 epoch 时丢弃旧结果；同一页面内 import/manual preview 由 busy 串行化。 |
| Public API | shared endpoint 32→33；artifact inspection/import response/outcome | `.mbti` 审查 | domain owner 保持 target-independent；backend 只持 HTTP 与 store composition。 |

## 风险与开放问题

- detached inspection 必须在调用 active document store 前完成全部检查；否则 malformed/tampered/unsupported bundle 会产生 preview side effect。
- embedded project 虽已被 member digest 覆盖，仍必须重新 parse/lint、比较 canonical text 与 document digest；只比 manifest 文本 hash 不能证明它是可激活工程。
- embedded report 必须通过自身 report digest/no-live gate并保持 canonical JSON；plan 必须用 embedded project 与 manifest seed 重建后逐字段和文本比较。
- `source_context_current=false` 是正常可移植导入，不应返回 409；原 `/artifacts/verify` 继续保持 contextual 409，两个 endpoint 不合并。
- import 只恢复工程文档候选，不把历史 report/bundle 写入新 revision，也不把旧 source revision 改写成当前 revision；activation 后 report/artifact current 仍按既有 reset 为空。
- deterministic digest 不是 SHA256、签名、provenance 或 source authentication；UI/README/TASKS 必须继续明确 no-live 边界。
- 浏览器视觉/截图取决于可用 browser；没有视觉证据时只声明 DOM/static JS/served bundle/Node/HTTP smoke，并保留 residual。

## 实现目标

- `isoproject/workbench_artifact_bundle/{types,bundle}.mbt`：detached inspection、cross-member project/report/plan consistency、typed import response/outcome、too-large response。
- `isoproject/workbench_artifact_bundle/bundle_wbtest.mbt`：backend-restart-style detached roundtrip、cross-context success、tamper/unsupported/rejected-no-preview shape。
- `isoproject/workbench_shared/{contract,shared_test}.mbt`：33-entry manifest 与 raw bundle import endpoint。
- `isoproject/workbench_backend/{server,server_wbtest}.mbt`：bounded import-to-preview composition、dispatch/status/static frontend gate。
- `isoproject/workbench_backend/frontend.mbt`：Project Import control、source/context metadata、epoch/busy/manual replacement lifecycle。
- `isoproject_workbench_frontend/app/{main,main_wbtest}.mbt`：33-entry served contract 与现有 operation guard evidence。
- `isoproject/workbench_backend/api.hurl`：invalid-json/unsupported import，确认 active document 不变。
- `scripts/workbench-backend-api-smoke.ps1`：262,145-byte declared/chunked 413、rev1 bundle 在 rev2 detached import、active stores non-mutating、manual preview replacement stale 409、re-import explicit activation、cleanup。
- `isoproject/README.mbt.md`、`TASKS.md`：API、边界、验证、audit 与 blocker 回填。

## 来源

- `docs/Isochronon-architecture.md` §1/§4/§5.1，访问日期 2026-07-11：engineering/runtime、协议工件与 MoonBit owner 分层。
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-11：`CommissioningFlow`、`RunArtifact`、project management 与 no-live 边界。
- `docs/research/e5c9-workbench-offline-artifact-bundle.md`，访问日期 2026-07-11：固定三成员、contextual verify、容量与 deterministic integrity 语义。
- `isoproject/workbench_artifact_bundle/`、`isoproject/workbench_project_document/`、`isoproject/workbench_shared/`、`isoproject/workbench_backend/`，访问日期 2026-07-11：当前 domain/store/shared/server/UI/Hurl 实现。
- `C:\Users\afate\profinet`，commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，访问日期 2026-07-11：检查 `profinet_master_backend/shared/contract.mbt`、`profinet_master_backend/server/main.mbt`、`profinet_master_backend/server/api.hurl`；该 checkout 没有 bundle import/project preview owner。
