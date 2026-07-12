# E7 工程工作台运行剖面计划检查研究

## 范围

- 任务：把 E3 `RunTestPlan`、`RunProfilePlan` 与 `RunPlanArtifact` 投影为 active project/revision 绑定的工程工作台 read model，并接入 shared API、typed response boundary 与 Profiles UI。
- 运行阶段：engineering/offline plan inspection；不进入 provider connect、真实 runner、DCP、Connect、RT、alarm、release 或 live commissioning 阶段。
- 证据类别：本地 E1 project model、E2 ingest/canonical document、E3 plan、E4 commissioning、E5C6 lifecycle、E5C7 shared/Hurl、E5C12 typed response、E6 declaration inspection 与 localhost lifecycle。
- 非目标：不执行 plan、不连接 provider、不打开 NIC、不读取 trace/report/artifact 文件，不把 `real-linux` / `real-embedded` 的静态计划伪装成 runtime/live evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E1 project model | `isoproject/IsoProject.mbt` | `RuntimeProfile` 保存 id/kind/backend/trace/evidence policy/live requirement；task 以 profile id 绑定，application/task/device/provider 可静态遍历；基础 lint 只检查 task 的 profile 是否存在，不检查 duplicate/empty profile 字段或 orphan profile。 | 采纳为声明 owner | E7 不修改 E1 activation lint；额外 inspection issue 可显示 warning/error 而不扩大 project activation blocker。 |
| E2 ingest/document | `isoproject/ingest/ingest.mbt`、`workbench_project_document/document.mbt` | ingest 补 duplicate runtime profile id；canonical project JSON 对 profile/task/application/device 排序。 | 复用 typed project，inspection 仍独立防御 | backend active project 不应假设只来自某个 parser，且 read model 要保留 duplicate/ambiguous 条目。 |
| E3 plan | `isoproject/plan/plan.mbt` | 从 runtime profile 生成 backend/routes、task/application/provider binding、3 个基础 artifact、provider acceptance artifact、wasm timeline artifacts与 `SimDigest`；所有 `may_execute_live_io=false`、artifact `offline_only=true`。 | 采纳为唯一计划语义 owner | workbench 不应重新实现 artifact routing 和 digest；JSON package只投影 E3结果。 |
| E3 ordering | `iso_project_run_test_plan`、`task_ids_for_profile`、`application_ids_for_tasks`、`provider_slots_for_applications` | 当前按 project 数组声明顺序构造 profile/task/application/provider/artifact，digest/text 也按该顺序混合。 | 本轮修正 | 语义等价的 canonical project 仅因输入声明顺序不同就产生不同 plan digest，会破坏 revision inspection 与 bundle identity 的可比较性。 |
| E4/E5 artifact | `isoproject/commissioning`、`workbench_report`、`workbench_artifact_bundle` | E4/报告/bundle 已消费 E3 plan text/digest，但 UI 只能看到 report/bundle 摘要，无法逐 profile 检查绑定和 artifact route。 | 保持 owner，不改变 store | E7 是 read-only projection，不新增 mutable plan store，也不改变 runner/report generation。 |
| E5C6 lifecycle | `workbench_project_document`、backend project state | active document 有单调 revision；activation 后 project-dependent resources 同批刷新。 | GET 时由 active project+revision+固定 seed 纯投影 | 无 reset 空窗和第八个 store；same-project revision 与 different-project replacement 都可直接验证。 |
| E5C7/E5C12 | `workbench_shared`、`workbench_response_boundary`、frontend `apiJson` | method/path/schema/status由 shared enum固定；feature response `FromJson`、owner predicate、canonical reserialize 后才可写 browser state。 | 完整复用 | 不增加 raw `response.json()` 或把 domain DTO 倒置到 shared package。 |
| E6 Libraries UI | `workbench_library_registry`、frontend Libraries tab | 已建立 declaration-only resource、issues、counts、revision identity、表格和 no-live verification字段模式。 | 复用交互/审计模式 | Profiles 与 Libraries 同属工程检查面，但 E7 仍由独立 package 拥有计划语义。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| E3 canonicalization | 在 `iso_project_run_test_plan` 内排序 profile plans，并对 task/application/provider ids 做稳定排序 | E3 plan/bundle/report 全部调用者 | 一次修正计划 owner，避免 workbench 产生与 commissioning 不同的“第二计划”。 |
| Feature owner | `mokomoking2501/isoproject/workbench_run_plan` | import E1、E3、shared、JSON；不 import backend/runtime/filesystem | target-independent，可在 wasm/js/native 复用同一 JSON 与 boundary predicate。 |
| 根 resource | `WorkbenchRunPlanResource` | project id/revision、fixed seed、plan id/digest/counts/issues/no-live fields | 一次 response 保证 profile/artifact/count守恒，frontend无需拼接可撕裂资源。 |
| Profile resource | `WorkbenchRunProfileResource` | declaration fields、E3 backend/routes/bindings、artifact count、status/issues、live-required/planned-only | 显示 planned capability，但固定 `may_execute_live_io=false`、`runtime_executed=false`。 |
| Artifact resource | `WorkbenchRunPlanArtifactResource` | profile id、kind/id/route/schema/consumer/offline-only | 直接投影 E3，不读取 route 对应文件或验证 consumer。 |
| Issue model | `WorkbenchRunPlanIssue` | severity/code/target kind/id/message | duplicate/empty/ambiguous 为 error；orphan profile、real profile/live requirement为 warning/blocked context。 |
| Wire/API | `ProjectRunPlans` / `GET /api/project/run-plans` | schema `isoproject.workbench.run-plans.v1`，status 200，endpoint count 34→35 | backend 每次从 current project+revision 纯投影；typed decoder使用同一 response `FromJson`。 |
| UI | `Profiles` monitor tab | plan metrics、profile/binding table、artifact table、issues | 与 Libraries/Tasks 同层；窄屏复用横向 tab rail和可滚动表格。 |

## 风险与开放问题

- E3 digest 是 deterministic `SimDigest`，不是 SHA256 provenance；JSON 必须以 decimal string 暴露 digest，避免 JS number 精度漂移。
- duplicate profile id 必须保留每条声明；task binding 用 matching profile count 表达 missing/ambiguous，不能由 `profile_for()` 任意取最后一项。
- orphan runtime profile 是 warning，不代表工程无效；real profile 或 `live_io_required=true` 只表示后续执行需要 live gate，当前 plan 仍必须 `may_execute_live_io=false`。
- artifact route/schema/consumer 只证明 E3 声明生成，不证明文件存在、consumer 已安装、provider 已连接或 runner 已执行；对应 verification/execution 字段固定 false。
- browser runtime 若仍不可用，保留 desktop/mobile visual residual；不得用 Node/Hurl 代替截图结论。
- E5C3B2/E5V/D57V/D1V/D2V/R1V 继续 Deferred/Blocked；E7 不生成真实 timing、frame、pcap/tshark、设备或板级 evidence。

## 实现目标

- `isoproject/plan/{plan.mbt,plan_test.mbt}`：canonical profile/task/application/provider ordering与 declaration-order independence 回归。
- `isoproject/workbench_run_plan/{moon.pkg,resource.mbt,resource_wbtest.mbt}`：typed projection、issue/status/count/no-live predicate、valid/invalid/reordered fixtures。
- `isoproject/workbench_shared/{contract.mbt,shared_test.mbt}`：新增 `ProjectRunPlans` read endpoint，manifest 34→35。
- `isoproject/workbench_response_boundary/`：同 feature type `FromJson`、schema/count/status/no-live gate与 tamper rejection。
- `isoproject/workbench_backend/{moon.pkg,server.mbt,server_wbtest.mbt,api.hurl}`：active project+revision projection、typed dispatch、Hurl revision assertions。
- `isoproject_workbench_frontend/app/{ui.mbt,main_wbtest.mbt}`：Profiles tab、project identity/revision integration、profile/artifact/issues tables。
- `scripts/{check-workbench-frontend-bundle.ps1,workbench-backend-api-smoke.ps1}`：served bundle token、Node decoder、revision replacement/non-mutating lifecycle。
- `isoproject/README.mbt.md`、`TASKS.md`：plan inspection、determinism、validation与 browser/live residual。

## 来源

- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-11：`RuntimeProfile`、engineering/runtime 分离、E3/E4 artifact 与 workbench 边界。
- `docs/research/e3-run-profile-plan-artifact.md`，访问日期 2026-07-11：E3 plan owner、digest、artifact与 no-live 设计。
- `isoproject/IsoProject.mbt`、`isoproject/ingest/ingest.mbt`、`isoproject/plan/plan.mbt`、`isoproject/commissioning/commissioning.mbt`，访问日期 2026-07-11：当前 profile declaration、lint、plan、report事实。
- `isoproject/workbench_project_document/`、`isoproject/workbench_shared/`、`isoproject/workbench_response_boundary/`、`isoproject/workbench_library_registry/`、`isoproject/workbench_backend/`、`isoproject_workbench_frontend/app/ui.mbt`，访问日期 2026-07-11：revision lifecycle、shared endpoint、typed state gate和 UI ownership模式。
