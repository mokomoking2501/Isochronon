# 项目检查与激活

## 所有权

headless `isoproject/activation` 拥有 project compiler。Workbench 只调用 preview/activate use case，不复制 lint、binding、manifest 或 plan 编译逻辑。

## ProjectInspection

同一 `ProjectDocument + ProjectRevision + BackendCompositionPin` 必须只编译为一个不可变 `ProjectInspection`。它包含：

- canonical project revision pin；
- project dependencies resolution；
- object contract 与 protocol role resolution；
- manifest 和 provider requirement resolution；
- selected `RunPreset` 产生的 `RunProfilePlan`；
- `ResolvedLinkPlan`；
- runner assignment requirements；
- typed rejection 列表；
- 可用于 read model 的稳定 provenance。

Project、Validation、Libraries、Protocols、Profiles 等 endpoint 只能投影此结果，禁止分别解析同一个工程。

## ActivatedProjectRevision

激活成功产生单一不可变 `ActivatedProjectRevision`，固定：

- `ProjectRevisionPin`；
- `BackendCompositionPin`；
- project inspection digest；
- resolved object/protocol/link plans；
- manifest/provider/runner identities；
- selected `RunProfilePlan`；
- 所有适用的 protocol/service/run budgets。

同一 project revision 不允许因 endpoint、UI session 或调用顺序得到不同计划。激活替换是原子操作；旧 revision 的 running session 不被热切换，新运行只可使用新的 active revision。

## RunnableRevision

`ActivatedProjectRevision` 只有在以下条件都满足后才能提升为 `RunnableRevision`：

- 没有 unresolved/rejected binding；
- 所有 selected backend、runner、manifest 和 provider registration 的 pin 仍精确匹配；
- `ResolvedRunBudget` 可满足且无 silent clamp；
- 运行 mode/target 的能力与 evidence level 满足 policy；
- 需要外部副作用的操作获得 exact、未过期的 `OperationPermit`。

`RunnableRevisionPin` 被 execution session 固定。session 开始后，project activation 或 catalog generation 的变化不改变该 session。

## 持久格式

`ProjectDocument` 只有一个 versioned typed codec，由 `isoproject/document` 拥有：

- canonical persistent encoding 是 canonical JSON；
- YAML 只作为显式 import format；
- decode 严格拒绝未知/重复/非法字段和非 canonical identity；
- digest 对 versioned canonical bytes 计算；
- core validated objects 与 wire DTO 分离。

不得由任意文件路径、动态库符号、上传文件执行内容或 source scanner 决定工程激活。
