# 领域模型

## 单一真相链

```text
ProjectDocument
  + ProjectRevision
  + ProjectDependencies
  + BackendComposition
        |
        v
ProjectInspection
        |
        v
ActivatedProjectRevision
        |
        v
RunnableRevision + OperationPermit
        |
        v
ExecutionSession
        |
        v
RunTraceArtifact
        |
        v
RunArtifactBundle
```

`ProjectDocument` 是工程意图的 canonical persistent form。一次 revision 只编译一次，所有 preview、activation、runner、report 和 artifact read model 必须投影同一个 `ProjectInspection` 或已激活结果。

## 身份、修订和 Pin

- Identity 表示“是谁”，例如 `ProviderId`、`BackendId`、`RunnerId`、`ManifestId`、`AssetId`。
- Revision 表示某个持久对象的不可变版本，例如 `ProjectRevision`。
- Pin 表示一次下游决定精确引用的 identity/revision/digest/generation 组合。

三者不得由空字符串、`0`、负数或 magic digest 表示未知。核心对象必须经过验证后才可构造。

规范 pin：

- `ProjectRevisionPin`
- `BackendCompositionPin`
- `ActivatedRevisionPin`
- `RunnableRevisionPin`

## 工程、计划和 assignment

- `ProjectDocument` 声明稳定工程意图。
- `TaskConfig` 声明任务周期、优先级、deadline 等调度要求。
- `RunPreset` 选择一次运行的 mode 和 target。
- `RunProfilePlan` 是 selected preset 对 active project revision 的不可变编译结果，不是第二份工程真相。
- `RunnerAssignment` 把已编译的 task/session/plan 分配给 provider-owned `RunnerAdapter`。

一个工程可以组合多个协议。每个 `ApplicationDeployment` 可包含多个 `TaskBinding`，每个任务可绑定多个 `ProtocolRoleBinding`；assignment 对这些已解析绑定逐项指派 runner，但不得重写 project 或 plan。

## 链路

`DeviceNode` 表达工程设备身份与拓扑位置，`LinkRequirement` 表达执行所需链路性质。`ResolvedLinkPlan` 比较工程要求与 backend/provider offer，并明确给出满足或拒绝结果。链路要求不得隐藏在设备节点或字符串 backend name 中。

## 状态与结果

所有持久或跨边界状态使用封闭 enum/newtype。以下概念互不替代：

- `Rejection`：运行前输入、解析、能力或授权拒绝；
- `ExecutionFailure`：运行已经开始后的执行失败；
- `ConformanceVerdict`：对 trace 与契约的判定；
- `FaultOutcome`：故障注入的匹配、应用或拒绝结果。

## 内容标识

- `ContentDigest` 是 canonical bytes 的密码学内容标识；
- `SimulationFingerprint` 是确定性模拟语义的可比较指纹；
- 各领域使用 purpose-specific digest newtype 和 domain separation。

不同 digest 不得比较或互换，也不得用 sentinel 表达缺失。
