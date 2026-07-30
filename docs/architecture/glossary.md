# 术语入口

规范术语只在仓库根目录的 [`CONTEXT.md`](../../CONTEXT.md) 定义。本文件不复制定义，避免出现第二份 glossary 真相。

命名规则：

- 同一概念只保留一个 canonical name；
- identity、revision、pin、digest、evidence、permit 不互换；
- `ProjectDocument`、`ProjectInspection`、`ActivatedProjectRevision`、`RunProfilePlan`、`RunnerAssignment` 分别表示意图、编译结果、激活真相、执行计划和实现分派；
- `LinkBackend` 是生产 I/O seam，`MediumModel` 只用于离线模拟；
- `RunTrace` 是运行事实，`RunArtifactBundle` 是 terminal 工件；
- 历史术语出现时必须标注 historical/current implementation，不得用于新增 API。
