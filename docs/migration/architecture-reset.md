# 架构重置迁移计划

## 迁移规则

本仓库处于实验阶段，不要求兼容旧 API。每个 package seam 迁移任务必须在**同一提交**完成：

1. 加入 replacement；
2. 迁移 workspace 内全部 consumer；
3. 更新 workspace 外 compatibility fixture；
4. 删除旧 package/import/type/function；
5. 审查公共 `.mbti` 和依赖方向；
6. 运行目标验证；
7. 回填 `TASKS.md`。

禁止 `V2`、`Legacy`、compatibility alias、`#deprecated` 或全局 fallback。Moon SemVer、module version、公开 `.mbti` 和显式 interface version 负责上下游管理。

## 阶段

| Phase | Task | 目标 | 主要删除项 | 完成信号 |
| ---: | --- | --- | --- | --- |
| 0 | `AR0-ARCHITECTURE-DOCUMENTATION-BASELINE` | 固定规范、ADR、术语、current status、裁决台账和迁移顺序 | 文档中的混合真相 | 62 项裁决覆盖、链接/审计 PASS |
| 1 | `AR1-ISOCONTENT-FOUNDATION` | 新建窄 `mokomoking2501/isocontent`；统一 canonical bytes/content digest/domain separation | 通用字符串 digest、sentinel、重复 canonical hash helper | 外部 consumer fixture + all-target tests |
| 2 | `AR2-LOCKWIRE-RUNTIME-RESET` | 建立 LinkBackend、SimulationKernel、RunTrace、fault/scenario/resource 终态和 backend registrations | live_transport、observe、生产 os/hal/reactor、平行 time/trace/fault executor、旧 plugin registry | 同一 protocol-neutral fixture 跨 sim/replay/fault/native-contract |
| 3 | `AR3-CONTRACT-CONCORD-CONFORMANCE` | 重建 Object Contract、GlobalProtocol AST、Local projection、新 isoconformance | ObserverBackend、重复 choreography contract steps、trace matcher object contract | 静态 lint/projection + terminal/incomplete conformance tests |
| 4 | `AR4-ISOPROJECT-ACTIVATION` | canonical ProjectDocument、ProjectInspection、Activated/Runnable revision、RunProfilePlan、三个 storage ports | LibraryRegistry、ProjectAssetRef/Kind、backend placeholder、重复 endpoint compiler | headless preview/activate/replacement/lifecycle |
| 5 | `AR5-PROVIDER-PROFILE-EXTRACTION` | typed manifests、profile/provider ownership、RunnerAdapter/action、删除 fieldbus_core | `fieldbus_core` 全模块和 re-export | 多协议 project + same runner backend matrix |
| 6 | `AR6-WORKBENCH-APPLICATION-RESET` | workbench_api/server/frontend release split、四 read models、typed client、composition root 外移 | runtime endpoint schema/manifest、generic decode、重复 report/evidence aggregate | Hurl/lifecycle/browser bundle gates |
| 7 | `AR7-REAL-BACKEND-AND-ASSURANCE` | target-specific native/embedded backends、802.1AS/gPTP、真实设备/evidence 与外部 assurance | production smoke/policy/source scan/self-proof API | DeviceVerified evidence，不接受 descriptor/mock 替代 |

截至 2026-07-31，Phase 0–6 已完成。Phase 4 已建立 validated
`ProjectDocument`、strict canonical JSON/显式 YAML import、不可变
`ProjectInspection`、`ActivatedProjectRevision`、`RunnableRevision` 和恰好三个
persistent storage ports。runner registration 与 exact per-revision assignment
已经分离，`RunProfilePlan` 不再持有 runner identity；旧 LibraryRegistry、asset/source
model、backend placeholder、重复 endpoint compiler、旧 Workbench server/frontend
实现均已删除。Phase 5 已删除整个 `fieldbus_core`，建立独立 profile/provider
release、typed provider bundle catalog、仅能从 activated manifest/profile pin
选择的 runner/action，以及 workspace 外 multi-provider backend matrix。Phase 6
已经以 `workbench_api`、`workbench_server` 和独立 frontend 重建四个顶层 read
model、strict typed codec/client、fixed multi-provider session、bounded cursor
stream、atomic project replacement 和唯一 terminal/incomplete
`RunArtifactBundle`；composition root 位于 server，旧 endpoint manifest、generic
decode 和临时 project projection 已删除。真实 NIC/device/evidence 仍由 Phase 7
验收。

## 阶段依赖

```text
AR0
  -> AR1
      -> AR2
      -> AR3
          -> AR4
              -> AR5
                  -> AR6
                  -> AR7
```

AR2 与 AR3 可在 AR1 后按独立包并行研究，但 `isoconformance` 需要两者稳定接口。AR7 的实验准备可提前，不能提前提升 evidence。

## 现有任务重映射

现有 Open/Deferred/Blocked row 不直接删除或宣称完成；在相应 AR phase intake 时逐项审计：

| 现有任务族 | 新阶段 | 处理原则 |
| --- | --- | --- |
| `B8`、`B9`、Lockwire D/L rows | AR2 / AR7 | B8 的 live transport 迁移并入完整 runtime reset；live/device rows 保持独立 evidence gate |
| `CH1B`–`CH5` | AR3 / AR5 / AR7 | GlobalProtocol owner 和 moonchor implementation 分离；不保留 ObserverBackend |
| `E5C3B2A1/A2` | AR4 / AR5 / AR6 | commissioning、runner assignment、Workbench session 分别落 owner；仅运行前选择 |
| `E5V`、`D1V`、`D57V`、`R1V` 等 | AR7 | 继续 Blocked，直到 NIC/device/permission/window/artifact 齐全 |
| `E17` | AR4 / AR5 | 保留已证明的 closed-world/deterministic selection 测试意图，替换 text/source-symbol asset model |
| `fieldbus_core` profile/provider rows | AR5 | 逐 owner 迁移后删除过渡 module，不做 re-export |

每个现有 row 在被新任务实际覆盖时必须记录 `superseded by` 或迁移结果；仅发布本计划不改变其状态。

## Phase 2 Lockwire 子顺序

1. 定义 `LinkBackend` 与 lease/buffer ownership；
2. 建立 explicit immutable backend registrations；
3. 统一 `RunTrace` 与 artifact schema；
4. 固定 Recording/Fault/backend decorator order；
5. 建立 `SimulationKernel` 和 `MediumModel` bridge；
6. 统一 fault、scenario、resource；
7. 迁移 native/embedded adapters；
8. 删除 observe/os/hal/reactor/live_transport 和生产 plugin/smoke API；
9. 用同一协议无关 fixture 验证 backend matrix。

802.1AS/gPTP 的协议实现属于 AR7；AR2 只应先稳定 generic clock/time-sync measurement seam 和 trace vocabulary。

## 真实证据门

真实 backend task 必须在 intake 时列明：

- provider 和 exact interface/device；
- OS/driver/permission；
- hardware timestamp 或 board capability；
- 操作许可和安全范围；
- capture/oracle 工具；
- run window；
- terminal artifact 和 evidence level。

缺任何关键条件时保持 `Blocked`，不得用 host mock、descriptor、编译成功或 manual command presence 代替。
