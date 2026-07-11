# E8 工程工作台项目验证检查研究

## 范围
- 任务：把 active `IsoProject` 的 lint diagnostics、声明目录与跨声明 binding 图提升为 revision-bound workbench read model，补齐当前仅有 lint 总数、无法检查具体问题和绑定解析状态的缺口。
- 运行阶段：target-independent/offline engineering inspection；不执行 runtime/provider，不打开 NIC，不读取 artifact。
- 证据类别：本地架构文档、本地 MoonBit 实现、本地 `profinet` 前后端共享构架与 Hurl 参考。
- 非目标：不修改 `IsoProject::lint()` 的领域规则，不新增 CLI、provider adapter、device scan、pcap/tshark 或 live evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E1 工程框架设计 | `docs/research/e1-engineering-framework-design.md` | `IsoProject` 应编排 device tree、application、task、library/provider 与 runtime profile，并先形成可 lint、可检查的工程层。 | 采纳 | E8 应检查工程绑定，不把执行逻辑写回项目模型。 |
| 项目模型 lint | `isoproject/IsoProject.mbt` | `IsoProject::lint()` 返回 `ProjectLintReport`，保留 missing device/application/task/library、invalid binding、live profile 计数及具体 `ProjectLintIssue`。 | 采纳 | 这是 active project 领域诊断的 owner；E8 必须逐项保留，不另造不一致的 lint 规则。 |
| 只读 project/task view | `isoproject/workbench_view/view.mbt` | project tree 已展示 device node 与关联 application/task id；task resource 只展示 `lint_status` 和 `lint_issue_count`，不包含完整 issue 或跨类型 binding 状态。 | 扩展 | 工程树不能替代 validation inspector；E8 需要独立资源，避免重复实现树。 |
| project document lifecycle | `isoproject/workbench_project_document/` | preview 暂存 lint issue，activate 后 active document resource 只保留 lint 总数；project revision 已成为所有 project-dependent state 的一致性键。 | 采纳并扩展 | E8 必须绑定 active project id/revision，不能复用临时 preview issue 作为当前工程事实。 |
| E6/E7 inspection | `isoproject/workbench_library_registry/`、`isoproject/workbench_run_plan/` | feature-owned DTO、canonical ordering、同 feature `FromJson`、`passes_no_live_boundary`、shared GET、backend projection、UI/Hurl/lifecycle 已形成稳定模式。 | 采纳 | E8 沿用 ownership 和 typed state-write gate，避免 frontend raw JSON 直接入 state。 |
| `profinet` shared contract | `C:\Users\afate\profinet\profinet_master_backend\shared\contract.mbt`、`validation.mbt` | 前后端共享 typed request/response；live 操作先过显式 `allow_live` 验证，无副作用分析和资源操作分开。 | 采纳其构架，拒绝协议内容复制 | E8 是无副作用资源 GET；只参考 shared ownership 和验证边界，不引入 PROFINET action 枚举。 |
| `profinet` Hurl | `C:\Users\afate\profinet\profinet_master_backend\server\api.hurl` | Hurl 同时验证静态 bundle、资源响应、请求校验和 live gate，不用离线 fixture 冒充真实 NIC 行为。 | 采纳 | E8 Hurl 应验证 shared manifest、revision replacement、canonical counts 和 no-live 字段，不声称现场验证。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 声明目录 | `WorkbenchProjectDeclaration` | `isoproject/workbench_project_validation` | 统一列出 project/device/application/task/asset/provider-slot/runtime-profile，并记录 empty/duplicate declaration 状态；typed boundary 可据目录重新检查 binding。 |
| 绑定图 | `WorkbenchProjectBinding` | 同上 | 确定性列出 project-root、device-parent/provider、application-device/task/asset、task-profile、asset-provider，状态由 source/target declaration multiplicity 推导为 `resolved`、`missing-*` 或 `ambiguous-*`。 |
| 诊断 | `WorkbenchProjectValidationIssue` | 同上 | `origin=model-lint` 逐项保留现有 lint；`origin=inspection` 只记录 empty/duplicate declaration 和非 resolved binding，不改领域 lint report。 |
| 聚合资源 | `WorkbenchProjectValidationResource` | shared `GET /api/project/validation` | 记录 project revision、领域 lint 计数、declaration/binding/issue 守恒和固定 false 的执行/NIC/runtime/evidence 字段。 |
| typed boundary | feature `FromJson` + `passes_no_live_boundary` | `workbench_response_boundary` | 解码后重算声明计数、binding resolution、排序和聚合状态，再允许 frontend state write；不只信任服务端 `status`。 |
| UI | `Validation` monitor tab | frontend-owned bundle | 展示 validation metrics、binding 表和 issue 表；保留 project tree、Libraries、Profiles 的现有职责。 |

## 风险与开放问题
- `IsoProject::lint()` 当前不检查 duplicate/empty declaration id、device parent/root 解析；E8 将这些标为 inspection issue，但不回写或偷偷改变领域 lint 计数。
- 同 id 多声明时不能把 binding 误报为 resolved；目标匹配数大于一必须为 `ambiguous-target`，source 重复时同样保留 ambiguity。
- canonical ordering 必须消除输入数组声明顺序对 JSON、Hurl 和 detached lifecycle 比较的影响；完全相同的重复声明只影响 multiplicity，不依赖原始索引。
- browser runtime 若仍不可用，只能报告 served bundle、Node/Hurl/lifecycle 和静态 responsive gate，不声称截图、像素或交互验收 PASS。
- E8 不读取 `moon.work`、provider descriptor 或 source file；这类真实性仍分别属于 E6 verification 与 E5C3B2/E5V live evidence。

## 实现目标
- `isoproject/workbench_project_validation/`：新增 declaration、binding、issue、resource DTO、canonical builder、typed no-live predicate 与 white-box tests。
- `isoproject/workbench_shared/contract.mbt`：新增 `ProjectValidation` 与 `GET /api/project/validation`，更新 manifest 测试。
- `isoproject/workbench_response_boundary/`：引入 feature owner 并补接受/篡改拒绝测试。
- `isoproject/workbench_backend/`：新增 active project/revision projection、native tests 和 Hurl revision replacement 断言。
- `isoproject_workbench_frontend/app/ui.mbt`：批量获取 validation 资源，校验 project id/revision，增加 Validation tab、metrics、binding 与 issue 表。
- `scripts/check-workbench-frontend-bundle.ps1`、`scripts/workbench-backend-api-smoke.ps1`：扩展 deterministic bundle 和完整 lifecycle gate。
- `isoproject/README.mbt.md`、`TASKS.md`：记录资源、边界、验证和剩余 live blocker。

## 来源
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-11：工程项目模型、任务、库/provider 与 runtime profile 编排边界。
- `isoproject/IsoProject.mbt`，访问日期 2026-07-11：`IsoProject::lint()`、`ProjectLintReport` 与 fixture。
- `isoproject/workbench_view/view.mbt`，访问日期 2026-07-11：现有 project tree/task 只读资源及 lint 总数缺口。
- `isoproject/workbench_project_document/`，访问日期 2026-07-11：preview/activate 与 active project revision 生命周期。
- `isoproject/workbench_library_registry/`、`isoproject/workbench_run_plan/`、`isoproject/workbench_response_boundary/`，访问日期 2026-07-11：feature-owned DTO、canonical typed gate 和 no-live inspection 模式。
- `C:\Users\afate\profinet\profinet_master_backend\shared\contract.mbt`、`validation.mbt`，访问日期 2026-07-11：本地前后端 shared typed contract 与 live gate 参考。
- `C:\Users\afate\profinet\profinet_master_backend\server\api.hurl`，访问日期 2026-07-11：本地 HTTP resource/action/Hurl 分层参考。
