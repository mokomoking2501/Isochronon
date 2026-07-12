# E6 工程工作台库注册表检查研究

## 范围

- 任务：把 E1 `LibraryRegistry`、`ProjectAssetRef`、`ProviderSlot` 与 `Application` asset binding 投影为 revision-bound 工程 read model，并接入 workbench API、typed response boundary 与 Libraries UI。
- 运行阶段：engineering/workbench declaration inspection；不进入 DCP、Endpoint Mapper、Connect、PrmEnd、AppReady、RT、alarm、release 或 live provider 阶段。
- 证据类别：本地 E1/E2 model/ingest、E5C6 project lifecycle、E5C7 shared/Hurl、E5C11 frontend ownership、E5C12 typed response decode、`moon.work`/`moon.mod` 背景事实与 localhost lifecycle。
- 非目标：不解析或替代 MoonBit package manager，不读取 package registry，不证明 package 已安装、symbol 可链接、source path 存在或 provider runtime 可执行。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E1 project model | `isoproject/IsoProject.mbt` | `LibraryRegistry` 只含 `assets` 与 `provider_slots`；asset 记录 kind/package/symbol/source/provider slot，slot 记录 provider/package/descriptor/live default；fixture 有 5 assets、2 slots、4 package ids。 | 采纳为唯一声明 owner | 新 read model 应只投影，不给 E1 model 增加 workbench/JSON 语义。 |
| E1 lint | `IsoProject::lint`、`lint_application` | 检查至少一个 asset、device provider slot 是否存在、application 三类 asset id 是否存在；不检查 duplicate registry id、空 package/symbol/provider、canonical path、asset/slot package 一致性、unused asset/slot 或 live-default 声明。 | 扩展到独立 inspection，不修改基础 lint verdict | 基础 lint 负责工程可构造性；inspection 需要保留全部条目和稳定 issue，不能把 warning 都升级成 activation blocker。 |
| E2 ingest/canonical document | `isoproject/ingest/ingest.mbt`、`workbench_project_document/document.mbt` | JSON/YAML-like 能摄取 asset/slot；ingest lint 检查 duplicate asset/slot id；canonical project JSON 按 id 排序 asset/slot。 | 复用 typed model，inspection 再独立防御 | backend active project 不一定只来自当前 parser；read model 自身必须可审计、可对任意 typed project 重跑。 |
| Workspace package files | `moon.work`、`isoproject/moon.mod`、`lockwire/moon.mod`、`fieldbus_core/moon.mod`、`isocontract/moon.mod`、`concord/moon.mod` | 当前 workspace member 与 module import/version 是构建期事实，但 E1 registry 的 package id 也可能指向外部 module，JS/wasm target 不应读文件系统。 | 拒绝在本任务做动态 resolution | E1 研究明确工程层记录能力但不替代 MoonBit 包管理；读取当前 checkout 会把声明检查误报为安装验证。 |
| E5C6 lifecycle | `workbench_project_document`、`workbench_backend/server.mbt` | active project document 有单调 revision；activation 后 backend 原子重建 runtime/contract/runner/report/artifact store。 | inspection 在 GET 时由 active project+revision 纯投影 | 无需第七个可变 store，也不会产生 reset 空窗；revision/epoch 仍可与其他 project-dependent resource 同批校验。 |
| E5C7/E5C12 wire boundary | `workbench_shared/contract.mbt`、`workbench_response_boundary/decode.mbt`、frontend `apiJson` | shared endpoint 固定 method/path/schema/status；feature response `FromJson`、schema/no-live predicate 与 canonical reserialize 后才可进入 browser state。 | 新 endpoint 完整复用 | 不新增 raw JSON 旁路，不把 domain DTO 放进 shallow shared package。 |
| E5C11 frontend/Hurl | `isoproject_workbench_frontend/app/ui.mbt`、`workbench_backend/api.hurl`、两个 PowerShell gate | 完整 UI 属于 JS member；project-dependent resources由 `fetchProjectResources` 同批读取并按 id/revision检查；Hurl 与 served Node 验证 bundle/status/state。 | 增加 Libraries tab、resource identity 与 gate fixture | 这是一条从 model 到可用工作台的完整纵向功能，不只交付 headless DTO。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Feature owner | `mokomoking2501/isoproject/workbench_library_registry` | 只 import E1 model、shared schema 与 JSON；不 import backend、filesystem 或 package manager | 保持 target-independent，可在 wasm/js/native 使用同一检查。 |
| Resource | `WorkbenchLibraryRegistryResource` | project id/revision、status/counts、packages/assets/providers/usages/issues、固定 unverified/no-live fields | 一次 response 包含全局守恒关系，frontend 不需要拼接多个可能撕裂的资源。 |
| Package aggregation | `WorkbenchLibraryPackageResource` | package id、asset/slot/application usage/live-default counts、status/issue count | package 只是声明分组；不增加 installed/version/resolved 字段。 |
| Asset projection | `WorkbenchLibraryAssetResource` | 原字段、application ids、provider device ids、usage count、status/issue count | 可看到 ObjectContract/Protocol/Profile/Harness/Lockwire 资产由谁消费。 |
| Provider projection | `WorkbenchProviderSlotResource` | 原字段、device ids、asset ids、usage count、status/issue count | device 与 ProviderHarness binding 可一起审计，但 `provider_runtime_verified=false`。 |
| Application usage | `WorkbenchLibraryUsageResource` | application id、binding kind、asset id、matching asset count、status | missing/ambiguous binding 都保留，不因 lookup 失败丢掉原声明。 |
| Issue model | `WorkbenchLibraryRegistryIssue` | severity/code/target kind/id/message | error 决定 `declaration_valid=false`；unused、orphan slot、live default 是 warning，不阻止 project activation。 |
| 路径纪律 | package id/identifier/canonical relative path validators | 拒绝 empty、absolute、drive/反斜杠、`.`/`..`/empty segment；不检查路径存在 | 只证明声明文本形状安全稳定，不越界成 filesystem evidence。 |
| Wire/API | `ProjectLibraries` / `GET /api/project/libraries` | schema `isoproject.workbench.library-registry.v1`，status 200，shared endpoint count 33→34 | backend 每次从 current document store 投影；E5C12 decoder 用同一 response `FromJson`。 |
| UI | `Libraries` monitor tab | package summary、asset/provider tables、issues；随 `fetchProjectResources` 和 project epoch 更新 | 与 Tasks/Objects/Reports 同层，适合扫描和 revision replacement 检查。 |

## 风险与开放问题

- `unused-asset` 不能只看 application：带 provider slot 的 harness 在该 slot 被 device 使用时也算已消费；否则 fixture 会把实际 provider handoff 声明误报为 orphan。
- duplicate asset/slot id 必须保留每个声明条目；usage 用 `matching_asset_count` 表达 missing/ambiguous，不能任意选择第一个。
- `live_default_allowed=true` 只产生 warning 与显式计数；inspection 不执行 route，也不能将其改写成当前 server live gate 已满足。
- canonical path 只检查 lexical shape，不证明文件存在、member root 匹配、symbol export 或 module version；对应 verification 字段必须固定 false。
- frontend 增加第七个 monitor tab 后必须检查 tab grid、表格横向滚动和 mobile 文本容器；若 browser plugin 不可用，明确保留视觉 residual。
- E5C3B2/E5V/D57V/D1V/D2V/R1V 继续 Deferred/Blocked；库声明检查不能证明 provider、NIC、pcap、设备或板级 evidence。

## 实现目标

- `isoproject/workbench_library_registry/{moon.pkg,registry.mbt,registry_wbtest.mbt}`：deterministic projection、validators、counts/status/no-live predicate 与 valid/invalid fixture。
- `isoproject/workbench_shared/contract.mbt`：新增 `ProjectLibraries` read endpoint，manifest 33→34。
- `isoproject/workbench_backend/{moon.pkg,server.mbt,server_wbtest.mbt,api.hurl}`：active project+revision projection、typed dispatch、resource/status/Hurl assertions。
- `isoproject/workbench_response_boundary/{moon.pkg,decode.mbt,decode_wbtest.mbt}`：同类型 `FromJson`、schema/revision/no-live gate 与 tamper rejection。
- `isoproject_workbench_frontend/app/{ui.mbt,main_wbtest.mbt}`：Libraries tab、project resource identity/revision/epoch integration，不新增 raw response decode。
- `scripts/{check-workbench-frontend-bundle.ps1,workbench-backend-api-smoke.ps1}`：served bundle token、Node 实际 GET decode、revision replacement/non-mutating lifecycle。
- `isoproject/README.mbt.md`、`TASKS.md`：声明态边界、验证证据、browser/live residual。

## 来源

- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-11：Library Manager 参考、`LibraryRegistry`/provider slot 提案与不替代 MoonBit 包管理的边界。
- `docs/Isochronon-architecture.md` §1/§4/§5.1/§5.3，访问日期 2026-07-11：engineering/runtime 分层、资产可审计与 package capability discipline。
- `isoproject/IsoProject.mbt`、`isoproject/ingest/ingest.mbt`、`isoproject/workbench_project_document/document.mbt`，访问日期 2026-07-11：当前 registry、lint、ingest 与 canonical project 事实。
- `moon.work`、`isoproject/moon.mod`、`lockwire/moon.mod`、`fieldbus_core/moon.mod`、`isocontract/moon.mod`、`concord/moon.mod`，访问日期 2026-07-11：仅作为当前构建期背景，不作为 runtime resolution 证据。
- `isoproject/workbench_shared/contract.mbt`、`isoproject/workbench_response_boundary/decode.mbt`、`isoproject/workbench_backend/server.mbt`、`isoproject_workbench_frontend/app/ui.mbt`，访问日期 2026-07-11：shared endpoint、project lifecycle、typed state gate 与 UI ownership 模式。
