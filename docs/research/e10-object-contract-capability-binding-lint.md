# E10 Object Contract 能力绑定 lint 研究

## 范围
- 任务：把 `Application.object_set_assets` 引用的真实 `isocontract.ContractRegistry` timing/clock requirements 绑定到 E9 `DeviceNode.capabilities`，形成可阻止错误 project activation 的工程级 lint、E3 plan 与 workbench inspection。
- 运行阶段：target-independent engineering declaration/static analysis；不加载源码文件、不执行 symbol、不连接 provider/NIC、不观测设备或链路。
- 证据类别：本地架构文档、本地 MoonBit Object Contract/engineering model、现有 E2/E3/E5 typed workbench 构架。
- 非目标：不按协议名、device family、binding kind 或 source path 推断能力；不实现动态 MoonBit symbol loader；不证明声明的链路能力真实成立；不替代 E5C3B2/E5V live evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon 架构 | `docs/Isochronon-architecture.md` §1.1、§1.2、§4③ | Object Contract 的 hard deadline/bounded freshness/absolute-time requirement 必须由路径 capability 判定；能力来自向量而非协议名。 | 采纳 | 这是 E10 的验收语义。 |
| Object Contract owner | `isocontract/contract.mbt` | `TimingContract` 已有 `period_ns`、`max_age_ns`、`deadline_ns`、`valid_for_ns`；`ContractRegistry` 保存真实 object/binding，`lint()` 检查 timing 与对象形状；尚无 clock requirement。 | 扩展 | 在 owner 增加 `ObjectClockRequirement`，避免工程层另造 source-clock 真源。 |
| Object Contract ingest | `isocontract/ingest.mbt` | JSON/YAML 均直接构造 `TimingContract`，未知 enum 可在 parse 阶段稳定拒绝。 | 采纳并扩展 | 增加 optional `clock_requirement`，缺失时为 `any`，保持旧文档兼容。 |
| 工程资产引用 | `isoproject/IsoProject.mbt` | `ProjectAssetRef` 显式携带 `kind/package_id/symbol/source_path`；`Application.object_set_assets` 只引用 asset id；当前 lint 只检查 id/kind，不解析 registry。 | 扩展 | catalog 只按显式 `package_id + symbol` 解析，`source_path` 仅展示，不作为执行入口。 |
| 当前 E9 lint | `isoproject/IsoProject.mbt` | 以 `TaskConfig.deadline_ns` 和 `clock_domain=physical` 检查 device capability；无法看到每个 Object Contract 的 max-age/deadline/clock requirement。 | 保留并补充 | task-level scheduling lint 与 object-level communication lint 是不同层，不能互相替代。 |
| full project lint/activation | `isoproject/ingest/ingest.mbt`、`isoproject/workbench_project_document/document.mbt` | ingest owner 在基础 `project.lint()` 上聚合 duplicate issues；preview/active resource 使用该 full lint，只有 PASS preview 可 activate。 | 采纳 | Object Contract assessment 应在这里聚合，才能真正阻止错误 activation。 |
| E3 plan | `isoproject/plan/plan.mbt` | E9 已把 device capability 与派生义务写入 canonical text/digest；尚无 object requirement/binding 记录。 | 扩展 | plan 应保留静态 requirement compatibility，但仍 `no_live_io=true`。 |
| E5 workbench | `workbench_capability_matrix`、`workbench_response_boundary`、`workbench_backend/api.hurl` | feature-owned DTO、shared endpoint、typed canonical predicate、revision-bound frontend state、Hurl/lifecycle 已形成稳定模式。 | 采纳 | E10 新增独立 requirement resource，在现有 Capabilities view 展示，避免复制 raw JSON contract。 |
| 当前 contract monitor | `isoproject/workbench_contract_monitor/monitor.mbt` | fixture composition root 直接调用 `axis_authority_contracts()`；runtime monitor 已检查真实 registry，但没有通用 project asset catalog。 | 作为边界证据 | E10 catalog 先服务静态工程 lint；runtime monitor 多 registry 选择可在 catalog 稳定后复用，不在本轮扩大 session API。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 对象时钟要求 | `ObjectClockRequirement::{AnyClock,PhysicalClock}` + `TimingContract.clock_requirement` | `isocontract` builder/ingest/lint consumer | 由 Object Contract owner 表达 absolute-time requirement；默认 `AnyClock` 保持现有 fixture 语义。 |
| defensive registry copy | `ContractRegistry::copy()` | catalog、monitor、tests | catalog 不向调用方泄漏 mutable `objects/bindings` 数组。 |
| 显式 registry catalog | `ObjectContractAssetCatalog` / `ObjectContractAssetCatalogEntry` | `isoproject/object_contract_binding` | entry 以 `package_id + symbol` 注册实际 `ContractRegistry`；default catalog 只登记本仓库已有 `mokomoking2501/isocontract|axis_authority_contracts`，custom catalog 支持后续协议包与测试。 |
| requirement flatten | `ObjectContractCapabilityRequirement` | assessment/E3/workbench | 每项保留 application/device/asset/object/kind、timing 值、bounded/physical requirement、device capability 与 compatibility；按全字段 canonical sort。 |
| 工程 lint | `ObjectContractCapabilityAssessment` + stable issue codes | E2 full lint、project document、workbench | 区分 missing/ambiguous/wrong-kind asset、unknown/ambiguous catalog entry、invalid registry、missing/ambiguous device/capability、bounded/physical incompatibility。 |
| full lint 聚合 | `lint_ingested_project()` 合并 assessment issues/counts | preview/activate/E8 validation | 基础 `IsoProject::lint()` 保持无跨包依赖；E2 owner 负责完整工程 lint 并使 invalid preview 不可 activate。 |
| E3 plan | `RunObjectContractRequirementPlan` 或复用 canonical requirement DTO | `RunTestPlan` text/digest | requirement 或 clock 变化必须改变 plan text/digest；不执行 registry/provider。 |
| workbench resource | `WorkbenchContractRequirementResource` | shared `GET /api/project/contract-requirements`、backend、typed response、Capabilities UI | 绑定 active project id/revision；owner predicate重算计数、status、排序和 no-live boundary。 |

## 风险与开放问题
- MoonBit 不提供从任意 `package_id + symbol` 字符串安全执行函数的通用 loader；E10 明确采用静态 catalog。未登记 symbol 必须报 `unresolved-object-contract-registry`，不能读取 `source_path` 或猜函数。
- project asset id、catalog key、device id 可能重复；assessment 只在唯一解析时继续，避免输入顺序决定结果。
- positive `max_age_ns` 或 `deadline_ns` 视为 bounded-link requirement；`period_ns` 只是发布/采样周期，`valid_for_ns` 是对象有效期，均不单独推出 bounded delay。
- `PhysicalClock` 只接受 E9 `ClockSyncGuarantee::Physical`。`Windowed`/`Causal` 不自动视为 physical；clock bridge 仍未建模。
- default catalog 当前只有一个真实 registry constructor，这是对当前工程资产的完整解析，不是动态发现所有未来 package。后续协议 object set 必须显式注册 catalog entry并补测试。
- static catalog/assessment 不是 source/symbol verification，也不是 runtime/live evidence；所有 verification/execution/NIC/evidence 字段必须保持 false。
- Browser runtime 若不可用，只报告 Node/bundle/Hurl/lifecycle 与静态 responsive gate，不声称截图、像素或点击验收 PASS。

## 实现目标
- `isocontract/contract.mbt`、`ingest.mbt`、tests：新增 clock requirement、defensive registry copy、JSON/YAML ingest 与 public API 证据。
- `isoproject/object_contract_binding/`：新增 catalog、canonical requirement assessment、stable issues、default fixture 与 duplicate/order/no-live tests。
- `isoproject/IsoProject.mbt`、`ingest/ingest.mbt`、`workbench_project_document/`、`workbench_project_validation/`：增加 full lint counts/issues，确保 incompatible preview 不可 activate且 validation 可检查。
- `isoproject/plan/`、`workbench_run_plan/`：把 requirement plan/count/text/digest 和 incompatibility issues 接入 E3 inspection，保持 offline boundary。
- `isoproject/workbench_contract_requirements/`、`workbench_shared/`、`workbench_response_boundary/`、`workbench_backend/`：新增 revision-bound typed resource 与 `GET /api/project/contract-requirements`。
- `isoproject_workbench_frontend/app/ui.mbt`：在 Capabilities view 增加 object requirement 与 issue table，并做 project id/revision 原子一致性校验。
- `scripts/check-workbench-frontend-bundle.ps1`、`scripts/workbench-backend-api-smoke.ps1`、`workbench_backend/api.hurl`：扩展 38-endpoint、18 state resource、revision 1→4 与 no-live gate。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 static catalog、activation lint、验证和 live/browser residual。

## 审计结论
- 最终结果：PASS，无阻塞发现。
- 首轮审计补齐 missing/wrong-kind project asset、invalid registry 和 catalog defensive-copy 直接测试，避免只覆盖 happy path、ambiguous asset 与 missing/duplicate catalog。
- E7 `WorkbenchRunPlanResource` 已纳入 E3 完整 `object_contract_assessment`、可重算汇总与 issues；typed response 会拒绝 assessment、count、status 或 no-live 字段漂移，不再出现 requirement endpoint invalid 而 run-plan inspection valid 的状态分裂。
- application/device/asset/object 等复合 target/sort/canonical key 使用长度前缀编码；专门的 `a|b`/`c` 与 `a`/`b|c` 碰撞反序测试证明 assessment JSON 与 plan digest 不依赖声明顺序。
- Browser runtime 不可用，保留 desktop/mobile 截图、像素与点击 residual；Node/bundle/Hurl/lifecycle 只作为静态和 HTTP 行为证据，不替代浏览器验收或 live evidence。

## 来源
- `docs/Isochronon-architecture.md` §1.1、§1.2、§4③，访问日期 2026-07-11：能力向量驱动的 Object Contract binding 合法性。
- `docs/research/e9-engineering-link-capability-vector.md`，访问日期 2026-07-11：E9 明确留下完整 Object Contract registry→capability lint。
- `isocontract/contract.mbt`、`isocontract/ingest.mbt`，访问日期 2026-07-11：真实 timing/binding registry owner 与 ingest。
- `isoproject/IsoProject.mbt`、`isoproject/ingest/ingest.mbt`、`isoproject/workbench_project_document/document.mbt`，访问日期 2026-07-11：工程 asset/application/full-lint/activation 边界。
- `isoproject/plan/plan.mbt`、`isoproject/workbench_capability_matrix/`、`isoproject/workbench_response_boundary/`、`isoproject/workbench_backend/api.hurl`，访问日期 2026-07-11：E3 plan 与 E5 typed workbench precedent。
