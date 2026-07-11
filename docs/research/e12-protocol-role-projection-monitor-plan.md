# E12 协议角色投影与监视器计划研究

## 范围
- 任务：把 E11 已解析的 application Protocol Contract session 进一步投影为每个 role 的真实 `LocalProtocol`，并把 role/device 绑定转换为可审计的 `trace_node_id` monitor plan。
- 运行阶段：target-independent engineering declaration/static projection；不执行 runner、provider、ObserverBackend、source symbol 或 NIC。
- 证据类别：本地架构文档、本地 Concord projection/ProtocolMonitor、E11 protocol session assessment、E3/workbench typed/Hurl/lifecycle 既有模式。
- 非目标：不为当前线性 `GlobalProtocol` 伪造 Choice/Rec/Timeout/Fault AST；不把 monitor plan 声称为 runtime conformance；不在本任务改造 deterministic runner 的 profile label→Protocol Contract Π 映射。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon 架构 | `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.5 | 每个 GlobalProtocol 必须生成 role LocalProtocol，projection 进入 runtime monitor；Protocol AST 与执行 trace 通过 protocol id、label、object 对齐。 | 采纳静态投影与 monitor plan；runtime 接入后续独立处理 | E12 可完整证明工程声明与投影守恒，但没有 provider trace identity/Π 的运行证据。 |
| Concord projection | `concord/protocol_ast/protocol_ast.mbt` | `GlobalProtocol::project(role)` 按 global message index 生成 send/receive local steps并复制 terminal labels。 | 直接调用 | 不复制投影算法，不从 E11 edge DTO 反向重建 LocalProtocol。 |
| Concord monitor | `concord/protocol_ast/protocol_ast.mbt` | `ProtocolMonitor::new` 直接持有 LocalProtocol；`LocalStep::matches` 固定要求 `event.node_id == role.label()`。 | 保留默认兼容并增加 explicit trace node binding | application 已显式 role→device；工程/device trace 不能被迫把 node id 改成 role 名。 |
| E11 assessment | `isoproject/protocol_session_binding/assessment.mbt` | 显式 catalog 解析 GlobalProtocol，role→device/capability 与每条 global edge 已 canonical 化，但没有 local projection/monitor plan。 | 在同一 owner 扩展 | 避免第二套 catalog/session 解析与状态分裂。 |
| E3/E7 plan | `isoproject/plan/plan.mbt`、`workbench_run_plan/resource.mbt` | plan text/digest 和 typed run-plan 已携带完整 protocol session assessment。 | 扩展 projection counts/lines/digest | projection 是工程 plan identity 的组成部分。 |
| Workbench Protocols | `workbench_protocol_sessions`、frontend Protocols view | 39th endpoint/第 19 个 state resource 已显示 session、role、global edge 与 issue。 | 原 endpoint 内扩展 | 不为同一 declaration assessment 增加重复 wire resource。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| defensive local protocol | `LocalProtocol::copy()` | `ProtocolMonitor::new`、tests | local steps/terminal labels 是 mutable arrays，monitor 不应泄漏调用方 mutation。 |
| trace identity | `ProtocolMonitor::bind_trace_node_id(String)` | default role-label monitor + project/device-bound monitor | 保持 W−1 既有调用兼容，同时让 E11 device id 成为明确匹配身份。 |
| role projection | `ProtocolRoleProjectionAssessment` | E11 assessment/JSON/workbench | 保留 application/asset/protocol/role/device、send/receive counts、terminal labels 与 monitor-ready 状态。 |
| local step | `ProtocolLocalStepProjection` | E3 text/digest、Protocols table | 保留 local/global index、direction、peer role/device、label/object 与 trace node id。 |
| conservation gate | assessment owner predicate | typed response before state write | 每个 global edge 必须精确对应 sender send 与 receiver receive 两条 local step；tampered counts/peer/index/order 必须拒绝。 |
| no-live boundary | explicit booleans | resource/run-plan/Hurl | `projection_generated=true`，但 `monitor_executed=false`、`trace_source_verified=false`、`live_evidence_claim=false`。 |

## 风险与开放问题
- 当前 AST 没有 choice/recursion，因此 E12 只能证明线性 projection 的 2:1 message conservation；mixed choice、orphan receive、illegal recursion 要等 AST 扩展后进入同一 predicate。
- 当前 deterministic CiA 402 scenario trace 使用 profile labels 且主要从 controller 视角记录；把它喂给 project protocol monitor需要显式 Π，把一个 global exchange 投影为 sender Tx 与 receiver Rx 两份 role-local observation。该 runtime 功能不能用 E12 静态 plan 替代。
- `trace_node_id=device_id` 是工程绑定，不是设备观测；capability/trace/source/provider 均保持 unverified。
- terminal label 属于 protocol-level control boundary；E12 复制并展示，不推断 fault recovery 是否允许，后续 runtime Π 必须面对 `AxisAuthority` terminal fault 与 CiA 402 reset trace 的实际对齐。
- Browser runtime 若不可用，只报告 bundle/Node/Hurl/lifecycle 与静态 DOM gate，不声称视觉或点击 PASS。

## 实现目标
- `concord/protocol_ast/protocol_ast.mbt`、tests：defensive local copy 与 explicit trace-node monitor binding。
- `isoproject/protocol_session_binding/assessment.mbt`、tests：role projections、local steps、monitor plan readiness、2:1 conservation、canonical/no-live/tamper/collision tests。
- `isoproject/plan/`、`workbench_run_plan/`：projection summary/text/digest/nested predicate。
- `workbench_protocol_sessions/`、frontend Protocols view：revision-bound projection/step inspection。
- Hurl/lifecycle/bundle/README/TASKS：projection counts、monitor no-execution、revision replacement、cleanup 与 residual。

## 来源
- `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.5，访问日期 2026-07-11：global/local projection、monitor 与 Protocol AST/trace 对齐边界。
- `concord/protocol_ast/protocol_ast.mbt`、`protocol_ast_test.mbt`，访问日期 2026-07-11：真实 linear projection、ProtocolMonitor、ObserverBackend 与同 trace conformance owner。
- `docs/research/e11-protocol-session-role-capability-binding-lint.md`、`isoproject/protocol_session_binding/`，访问日期 2026-07-11：显式 catalog、role/device capability、global edge 与 collision-safe canonical precedent。
- `isoproject/plan/plan.mbt`、`workbench_run_plan/resource.mbt`、`workbench_protocol_sessions/resource.mbt`，访问日期 2026-07-11：E3 identity、typed no-live predicate 与 revision resource owner。
