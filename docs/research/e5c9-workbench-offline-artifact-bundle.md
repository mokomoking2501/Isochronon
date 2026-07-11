# E5C9 工程工作台离线工件包研究

## 范围

- 任务：把 active project document、deterministic run plan 与 E5C8 retained commissioning report export 组成可下载、可重新导入校验的 offline artifact bundle。
- 运行阶段：engineering artifact / commissioning report 的离线组装、传递与完整性校验，不进入 provider live runtime。
- 证据类别：本地实现、架构文档、本机 sibling shared/backend/Hurl 参考；不包含实机、抓包或认证 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E2 project ingest/document | `isoproject/ingest/`、`isoproject/workbench_project_document/` | active resource 保存 canonical JSON、document digest、UTF-8 byte count、project revision，并以 65,536-byte preview gate 拒绝超限输入。 | 采纳 | bundle 的 project member 直接使用 active canonical text，不重新发明 project serializer；generation/verify 必须绑定 document digest 与 revision。 |
| E3 run plan | `isoproject/plan/plan.mbt` | `iso_project_run_test_plan(project, seed)` 生成 deterministic `RunTestPlan`，`to_text()` 输出稳定 `isoproject.run-test-plan.v1`，并保持 `no_live_io=true`。 | 采纳 | bundle 用 report seed 对 active project 重建 plan，既避免存第二份可漂移模型，也能在 import 时按字节比较。 |
| E4 commissioning | `isoproject/commissioning/commissioning.mbt` | report 将 present/missing/blocked evidence slot 与 pcap、device、certification blocker 明确分开；offline acceptance 不会把 live slot 提升为 present。 | 采纳 | bundle 只能搬运既有 slot，不得因打包或 integrity verify 改写 evidence status。 |
| E5C6 project lifecycle | `isoproject/workbench_project_document/{document,types}.mbt`、`isoproject/workbench_backend/server.mbt` | activation 递增 project revision，并原子重建 project-dependent stores；resource 公开 canonical text/digest。 | 采纳 | artifact store 属于 project-dependent state，activation 必须重置；旧 revision 的 generate/export/verify 返回 stale。 |
| E5C7 shared/Hurl | `isoproject/workbench_shared/`、`isoproject_workbench_frontend/app/main.mbt`、`isoproject/workbench_backend/api.hurl` | shared manifest 统一 method/path/media/request/schema/status；JS target 安装 typed builder；Hurl 负责 stateful HTTP 黑盒 gate。 | 采纳 | E5C9 endpoint 与 generate DTO 继续由 shared owner；浏览器不手写 method/media/status。 |
| E5C8 report store | `isoproject/workbench_report/` | retained export 已绑定 project revision、report sequence、runner session 与 report digest；download 对 context mismatch 返回 409；payload 保留完整 offline/no-live 边界。 | 采纳并补 `FromJson` | bundle generation 只消费 retained export；verify 需 typed 解析 embedded export 并再次执行 `passes_no_live_boundary()`。 |
| 本机 PROFINET sibling | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a` 的 `profinet_master_backend/shared/contract.mbt`、`server/main.mbt`、`server/api.hurl` | shared DTO 使用 `ToJson/FromJson`，server 统一 JSON response，Hurl 覆盖 offline/live gate；POST handler 仍直接 `body.read_all()`，且没有 revision-bound artifact bundle。 | 采纳 DTO/Hurl 分层，拒绝 body reader 与静态 report 复用 | Isochronon 已有 bounded reader、revision/epoch/store reset，不能退回无界读取或无 project/session provenance 的扁平 offline analyze response。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Owner | `WorkbenchOfflineArtifactBundleStore` | 新包 `isoproject/workbench_artifact_bundle/` | bundle schema、稳定成员顺序、digest、parse/verify 与 process-local current 由一个 target-independent owner 管理；backend 只做 composition/HTTP。 |
| 固定成员 | `WorkbenchOfflineArtifactMember` + 三段 payload | `project/project.json`、`plan/run-test-plan.txt`、`reports/commissioning-report.json` | 固定 3 个 member、固定顺序和 schema，避免任意 path/archive traversal；manifest 记录 UTF-8 bytes、deterministic digest、offline-only。 |
| Bundle | `WorkbenchOfflineArtifactBundle` | schema `isoproject.workbench.offline-artifact-bundle.v1` | 顶层 manifest 绑定 project id/revision/document digest、plan id/seed、report sequence/session/digest；payload 使用文本字段，保持 JSON 可交换与 deterministic stringify。 |
| 容量 | 262,144-byte wire/body 上限，3-member 固定上限 | domain parser + backend bounded reader | 足以容纳 65,536-byte project 与当前 report/plan，同时阻止无界 import；manifest 另公开 payload bytes 与 export bytes。 |
| Digest | package-private deterministic text digest | member digest + unsigned bundle digest | 与 E5C8 一致使用 `SimDigest` 风格的确定性跨 target digest；命名为 integrity digest，不冒充 SHA256 或来源认证。 |
| Generate | typed `WorkbenchOfflineArtifactBundleGenerateRequest` | project id/revision、report sequence/session/digest | backend 先从 report store lookup retained export，再把 active document/project 与 export 交给 bundle store；相同 identity 返回 200 idempotent，首次返回 201。 |
| Export | context-bound lookup | `GET /api/commissioning/artifacts/export?...` | query 同时带 revision、report sequence、session、bundle digest；activation 或新 bundle 后旧 URL 返回 409，缺 bundle 返回 404。 |
| Verify | typed parse + pure verification response | `POST /api/commissioning/artifacts/verify` raw bundle JSON | 先 bounded read，再区分 invalid-json 400、too-large 413、tampered/unsupported 422、stale-context 409、verified 200；任何 verify 结果都不替换 current。 |
| UI race gate | shared `epochCurrent` / `reportCurrent` + bundle identity | Reports tab Generate/Download/Verify | activation、poll、file read、response body await 后都复核 project epoch 和 bundle/report identity，避免旧操作覆盖新 revision。 |
| Shared contract | manifest 28→32 endpoints | GET current、POST generate、GET export、POST verify | 延续 E5C7 单一 wire owner；generate DTO 由 JS target builder 生成，verify 明确 `application/json` 与 raw bundle shape。 |

## 风险与开放问题

- deterministic digest 只用于跨 target 稳定性与篡改检测，不是密码学签名、SHA256 artifact fact 或 source authentication；字段与 UI 必须使用 `integrity_verified`，不能写成 evidence verified。
- JSON 字符串会转义 project/report 内部引号，wire byte count 大于三段 payload byte count；backend 必须在 parse 前限制 wire bytes，domain 再校验成员与总 payload bytes。
- verify 与 active project revision 绑定，因此它是 workbench contextual verification，不是脱离工程的通用归档签名验证器。
- bundle 不嵌入真实 pcap 文件、设备抓取或认证报告；相关 member 若未来加入，必须由 E5V 单独引入真实 artifact hash/provenance，而不是扩写本任务结论。
- browser 视觉检查取决于可用 browser；无截图时只能以 DOM/JS、served bundle、Node runtime 和 HTTP smoke 作为当前证据并披露 residual。

## 实现目标

- `isoproject/workbench_artifact_bundle/{types,bundle}.mbt`：固定三成员 bundle、store、generate/export/verify、容量和 no-live/integrity invariants。
- `isoproject/workbench_artifact_bundle/bundle_wbtest.mbt`：determinism/idempotency、roundtrip、tamper、stale、capacity、reset-friendly empty state。
- `isoproject/workbench_report/types.mbt`：为 verify 所需嵌套 export 类型增加预期 `FromJson` public derive。
- `isoproject/workbench_shared/{contract,requests}.mbt`：32-endpoint manifest 与 bundle generate DTO/parser/validator。
- `isoproject/workbench_backend/{server,frontend}.mbt`：composition/reset、bounded verify body、typed status/download、Reports bundle controls 与 async identity gate。
- `isoproject_workbench_frontend/app/main.mbt`：安装 bundle generate typed builder，继续共享 operation guards。
- `isoproject/workbench_backend/api.hurl`、`scripts/workbench-backend-api-smoke.ps1`：invalid/stale/tampered/verified、attachment、activation reset、await-race 与 server cleanup。
- `isoproject/README.mbt.md`、`TASKS.md`：API、边界、验证与 blocker 回填。

## 来源

- `docs/Isochronon-architecture.md` §1/§4/§5.1/§5.7，访问日期 2026-07-11：工程/runtime/trace/artifact 分层与 pcapng/live evidence 边界。
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-11：`CommissioningFlow`、`EvidenceSlot`、`RunArtifact` 与 workbench 后置边界。
- `isoproject/plan/`、`isoproject/commissioning/`、`isoproject/workbench_project_document/`、`isoproject/workbench_report/`，访问日期 2026-07-11：active canonical document、deterministic plan、offline evidence 与 retained report owner。
- `C:\Users\afate\profinet`，commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，访问日期 2026-07-11：检查 `profinet_master_backend/shared/contract.mbt`、`profinet_master_backend/server/main.mbt`、`profinet_master_backend/server/api.hurl`；该 checkout 无 `origin` remote。
