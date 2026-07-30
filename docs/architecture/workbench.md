# Workbench 与应用端口

## Headless use cases

以下能力必须在无 UI 条件下可用：

- project document import/export；
- inspection、preview、activate、replacement；
- execution prepare/start/poll/cancel；
- conformance evaluation；
- report/artifact projection；
- project/run/artifact lifecycle；
- host discovery 和 commissioning request construction。

Workbench server 组合这些 use case；frontend 只调用 `workbench_api`。

## 分离的动作

- `HostDiscoveryAction`：读取主机接口、权限和设施事实；
- `CommissioningAction`：一次性 scan、identify、read/write commissioning；
- `RunnerAdapter`：持续执行 task/session。

三者 effect、permit、lifecycle 和 evidence 独立。Host discovery 不证明设备连接；commissioning 成功不隐式选择 runtime runner。

## Shared API

`workbench_api` 提供 typed DTO、request/response codec 和 client。禁止：

- runtime endpoint manifest；
- schema-name string dispatch；
- generic endpoint decode switch；
- frontend 自行猜测 JSON shape；
- provider package直接导入 frontend。

core validated object 与 wire DTO 分离。所有 persistent payload 采用 versioned strict codec 和 canonical JSON。

## Read model

Workbench 只维护四个顶层 read model：

- Project
- Run
- Artifact
- Host

每个 read model 显式携带适用 pin。Validation、Libraries、Protocols、Profiles 是 Project read model 的投影；Tasks、Diagnostics、Objects 是 Run 投影；Reports、Timeline、Evidence 是 Artifact 投影；Interfaces/Permissions 是 Host 投影。

read model 不能重新编译 project、重新运行 conformance 或提升 evidence。

## Composition root

composition root 不属于 `isoproject`。`workbench_server` 或专用 executable 显式导入 provider，构造 `BackendComposition` 和 storage adapters，然后注入 headless application。

发布边界至少分为 `workbench_api`、`workbench_server` 和 frontend。前后端共享 typed contract，但不共享可变状态或 provider implementation。
