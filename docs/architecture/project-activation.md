# 项目检查与激活

## 所有权

headless `isoproject/activation` 拥有 project compiler。Workbench 只调用 preview/activate use case，不复制 lint、binding、manifest 或 plan 编译逻辑。`ProjectRevisionStore` 的不可变持久单元是 `ProjectRevisionRecord`：canonical document 加 exact selected provider asset closure/digests 和 composition pin。

## ProjectInspection

同一 `ProjectDocument + ProjectRevision + BackendCompositionPin` 必须只编译为一个不可变 `ProjectInspection`。它包含：

- canonical project revision pin；
- project dependencies resolution；
- object contract 与 protocol role resolution；
- manifest 和 provider requirement resolution；
- selected `RunPreset` 产生的 `RunProfilePlan`；
- `ResolvedLinkPlan`；
- runner assignment requirements；
- provider operation `ExecutionRequirements` 和 exact `ResolvedBackendBinding`；
- exact project revision/preset/deployment/task/protocol role 对应的
  `ResolvedRunnerAssignment`；
- typed rejection 列表；
- 可用于 read model 的稳定 provenance。

Project、Validation、Libraries、Protocols、Profiles 等 endpoint 只能投影此结果，禁止分别解析同一个工程。

`RunnerOffer` 只表示某个 runner registration 的能力集合；
`RunnerAssignmentOffer` 才表示 composition root 对 exact
`ProjectRevisionPin + preset + deployment + task binding + protocol role` 的显式选择。
`RunProfilePlan` 只保存工程自身的 mode、target、backend、deployment、task、budget
与 assurance requirements，不复制 runner identity。未选择、重复选择、选择未注册 runner，或
同一 revision/preset 下存在未消费 assignment 时，inspection 必须 fail closed。

## ActivatedProjectRevision

激活成功产生单一不可变 `ActivatedProjectRevision`，固定：

- `ProjectRevisionPin`；
- `BackendCompositionPin`；
- project inspection digest；
- resolved object/protocol/link plans；
- manifest/provider/runner identities；
- selected `RunProfilePlan`；
- 每个 terminal `RunnerAssignment` 绑定的 `ActivatedRevisionPin`、plan digest 与
  exact `ResolvedLinkPlan`；
- selected provider operation requirements digest 与 resolved backend binding digest；
- 所有适用的 protocol/service/run budgets。

同一 project revision 不允许因 endpoint、UI session 或调用顺序得到不同计划。激活替换是原子操作；旧 revision 的 running session 不被热切换，新运行只可使用新的 active revision。

`ProjectActivationSlot` 只是 composition root 的进程内原子替换单元，不是第四个
persistent storage port。候选 revision 必须先完整检查并激活，失败不能改变旧 active
revision。

## RunnableRevision

`ActivatedProjectRevision` 只有在以下条件都满足后才能提升为 `RunnableRevision`：

- 没有 unresolved/rejected binding；
- 所有 selected backend、runner、manifest 和 provider registration 的 pin 仍精确匹配；
- `ResolvedRunBudget` 可满足且无 silent clamp；
- 运行 mode/target 的机制 requirements 与 resolved backend binding 精确满足；
- provider asset closure 和 composition pin 与 `ProjectRevisionRecord` 一致。

`RunnableRevision` 不携带全局 verified 状态，也不消费 permit。开始 ProductionRun 时另外校验 exact `AssuranceGrant`；所有 live run 在首个外部 effect 前校验并原子消费 exact、未过期的 `RunPermit`。VerificationRun 可以在没有既有 claim 时由 permit 启动。

当前 application 使用 `promote_stored_runnable_revision` 完成持久闭包 gate：从
`ProjectRevisionStore` 按 activated project/revision 读取 immutable record，比较 document
digest、composition generation/digest 和排序后的 selected dependency closure，再委托纯
activation promotion。record 缺失或任一 pin 漂移都拒绝，Workbench 不可绕过该入口。

`RunnableRevisionPin` 被 execution session 固定。session 开始后，project activation 或 catalog generation 的变化不改变该 session。

一次性 provider operation 可以选择 operation-only deployment：task binding 仍进入
`RunProfilePlan` 并解析 timing/link/backend/budget，但不列出 protocol role，因此 runner
requirement/assignment 均为零。protocol role 仍可存在于工程中，用于 provider-owned
device binding 的所有权校验；实际 operation 由 verification request 与 permit 单独固定。
这只适用于一次性 operation，不适用于需要持续执行协议角色的 task。

## 持久格式

`ProjectDocument` 只有一个 versioned typed codec，由 `isoproject/document` 拥有：

- canonical persistent encoding 是 canonical JSON；
- YAML 只作为显式 import format；
- decode 严格拒绝未知/重复/非法字段和非 canonical identity；
- digest 对 versioned canonical bytes 计算；
- core validated objects 与 wire DTO 分离。

不得由任意文件路径、动态库符号、上传文件执行内容或 source scanner 决定工程激活。
