# ADR-0002：单一 Activated Project Revision

## Status

Accepted — 2026-07-30

## Context

Project document、validation、library/manifest selection、run profile、runner binding 和 Workbench endpoint 曾各自承担部分解析，形成重复真相。一个 project 又允许多协议、多 task 和多个 runner；若每个 consumer 自行解析，revision、composition generation 和运行计划会漂移。

## Decision

headless `isoproject/activation` 对 `ProjectDocument + ProjectRevision + BackendCompositionPin` 只执行一次编译，产生一个 `ProjectInspection`。激活成功产生不可变 `ActivatedProjectRevision`，固定所有 resolved plan 和 pin。

selected `RunPreset` 编译为 `RunProfilePlan`；`RunnerAssignment` 只把已编译 task/role 分配给 provider runner，不复制工程或计划。运行前检查和 exact permit 产生 `RunnableRevision`。active session 固定其 runnable pin，不热切换。

## Consequences

- Workbench endpoint 改为 read-model projection；
- activation replacement 必须原子化；
- project compiler、runner selection 和 UI state 分离；
- 旧 `RuntimeProfile.lockwire_backend`、多 endpoint parsing 和 sentinel revision 必须删除；
- 一个多协议 project 可拥有多个 assignment，但仍只有一个 activated truth。
