# E13 工程协议运行时监视器研究

## 范围
- 任务：把 E12 的 device-bound `LocalProtocol` plan 接到 E5C3B1 deterministic runner trace，定义显式 Π，执行真实 `ProtocolMonitor`，并形成 revision/session/sequence-bound workbench runtime resource。
- 运行阶段：本地 deterministic simulation/replay；执行协议监视器，但不连接 provider、不打开 NIC、不验证 trace source、不声称 live evidence。
- 证据类别：本地架构、本地 MoonBit 实现、本机 sibling `profinet` 前后端 shared/Hurl 参考、localhost native lifecycle。
- 非目标：不把 CiA 402 profile trace 直接改名后冒充 role-local trace；不补 Choice/Rec/Timeout/Fault AST；不接 Lockwire/MoonECAT/PROFINET live provider。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon 架构 | `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.5 | Π 是总线事件到角色动作的一对多映射；每个 global protocol 必须有 local projection，并让 runtime trace 经过 monitor。 | 采纳 | E13 必须生成两端 observation 后执行 monitor，不能只展示 E12 静态 plan。 |
| E12 projection | `isoproject/protocol_session_binding/assessment.mbt` | 每个 role 已有 device/trace node、local/global index、direction、peer、label/object 与 terminal labels；2:1 conservation 已由 typed predicate 固定。 | 直接消费 | 避免运行时重新猜 role/device 或复制 `GlobalProtocol::project()`。 |
| Concord monitor | `concord/protocol_ast/protocol_ast.mbt` | `ProtocolMonitor` 顺序检查 known labels、direction、explicit trace identity、terminal 后消息与 missing/extra message。 | 直接执行 | 它是协议符合性 owner；workbench 只负责 Π、provenance 与 read model。 |
| CiA 402 runner | `fieldbus_core/cia402_scenario_loop/scenario_loop.mbt`、`isoproject/workbench_runner/runner.mbt` | trace 是 controller-view profile events；`controlword 0x0006`、`statusword 0x0021`、target、actual 对应 AxisAuthority 四边；mode write、fault、reset 也在同一 scenario trace。 | 显式 selector catalog | 只看 label 会把两次 controlword/statusword 混淆；selector 必须同时固定 source label、direction 与 payload digest。 |
| E5C3B1/E5C4 runtime | `workbench_runner`、`workbench_runtime`、`workbench_contract_monitor` | runner 绑定 project revision/source session；runtime/object monitor 用 sequence gate，activation 重建 store，REST/stream 保持 no-live provenance。 | 复用 lifecycle | 新 protocol store 必须同样在 start/stop/activation 重置，并拒绝 stale project/session/runtime/monitor sequence。 |
| Workbench typed boundary | `workbench_shared`、`workbench_response_boundary`、frontend `apiJson` | endpoint manifest 固定 method/path/schema/status，feature `FromJson` + owner predicate 通过后才写 browser state。 | 完整复用 | 新 runtime protocol resource 不能走 raw JSON 旁路。 |
| 本机 PROFINET sibling | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a` 的 `profinet_master_backend/shared/`、`server/api.hurl` | shared DTO/validation、same-origin frontend 和 Hurl 黑盒 gate 分层；live gate 失败不触碰 NIC。 | 采纳分层，拒绝扁平复制 | Isochronon 已有更严格 endpoint manifest/typed response owner，继续扩展现有机制。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| source selector | exact `label + direction + payload_digest` mapping rules | CiA402 runner trace → AxisAuthority edge/terminal/ignored class | 区分 shutdown/reset controlword 与 ack/reset status，禁止 label-only guessing。 |
| exchange Π | one source exchange → sender Tx + receiver Rx | E12 edge from/to role/device + role-local logs | 精确落实 2:1 runtime conservation，node id 来自工程 binding。 |
| terminal epoch | `fault.detected` → 每个 role 的 terminal observation；reset classified as next recovery epoch | mapper/resource/UI | 当前 `AxisAuthority` terminal 后没有 recovery AST；reset 不应制造“terminal 后 command”假阳性，也不能静默忽略。 |
| fail-closed coverage | every source event exactly matches one exchange/terminal/explicit-ignore rule | mapping gap/duplicate/missing counters | 未知、ambiguous、missing edge、duplicate edge 或 terminal count 漂移都不能得到 pass。 |
| runtime owner | `WorkbenchProtocolMonitorStore` | runner completion、activation/start/stop reset、GET resource | 隔离 mapper/monitor 逻辑，不把大 DTO 塞入 runner 或 static protocol assessment。 |
| typed inspection | `RuntimeProtocols` shared endpoint + feature `FromJson` predicate | backend、Protocols UI、Hurl/lifecycle | resource 绑定 project revision、source session、runtime sequence、monitor sequence，并展示 rule/event/role/violation。 |
| commissioning verdict | report 保存 protocol status/sequence/role/gap/violation summary | report generation/export/artifact bundle | 防止 runtime UI 已执行 protocol monitor，而离线 commissioning report 丢失该 verdict。 |

## 风险与开放问题
- 当前 mapper 只支持唯一 `AxisAuthority` session 与 `cia402-deterministic-runner`；多 application/session/provider 必须增加显式 mapping catalog identity，不能复用同一 trace 猜测目标 session。
- 当前 terminal policy 是工程裁决：`axis.lifecycle.fault` 关闭 AxisAuthority epoch，fault reset/status 属于后续 recovery epoch。未来 AST 增加 `Fault(edge,recovery)` 后，应把两个 explicit-ignore rule 替换为新的 recovery local steps。
- stale-command 属于 Object Contract timing 失败，protocol order 仍可 pass；out-of-order-status 应由 ProtocolMonitor fail；injected-fault 的 scenario Object Contract 可 fail，而当前 AxisAuthority epoch monitor仍可 pass。工作台必须并列保留这些 verdict，不能合并为一个布尔值。
- source trace 是本地 runner-reported simulation；`evaluation_performed=true` 不等于 `trace_source_verified=true`，provider/NIC/pcap/timing/live 字段继续为 false。
- Browser Plugin 若不可用，只报告 bundle/Node/Hurl/lifecycle 与静态 DOM gate，不声称视觉或点击 PASS。

## 实现目标
- `isoproject/workbench_protocol_monitor/`：exact mapping catalog、2:1 projection、terminal epoch、store/resource/predicate 与正负测试。
- `isoproject/workbench_runner/`：start/stop epoch reset、completion evaluation、runner protocol verdict/sequence/journal。
- `isoproject/workbench_shared/`、`workbench_response_boundary/`、`workbench_backend/`：第 40 个 endpoint、第 20 个 typed state resource、revision lifecycle。
- `isoproject_workbench_frontend/app/ui.mbt`：Protocols runtime metrics、source classification、role monitor 与 violation inspection。
- `isoproject/workbench_report/`：commissioning report protocol verdict 与 context gate。
- Hurl/lifecycle/bundle/README/TASKS：nominal execution、revision reset、no-live boundary、cleanup 与 visual/live residual。

## 来源
- `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.5，访问日期 2026-07-11：Π、local projection、runtime monitor 与 ObserverBackend 边界。
- `docs/research/e12-protocol-role-projection-monitor-plan.md`，访问日期 2026-07-11：device-bound plan、2:1 conservation 与 terminal/recovery 未决项。
- `fieldbus_core/cia402_scenario_loop/scenario_loop.mbt`、`isoproject/workbench_runner/runner.mbt`，访问日期 2026-07-11：真实 deterministic source trace、payload 区分、runner provenance/lifecycle。
- `concord/protocol_ast/protocol_ast.mbt`、`isoproject/protocol_session_binding/assessment.mbt`，访问日期 2026-07-11：真实 `ProtocolMonitor` 与 E12 projection 工件。
- `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，访问日期 2026-07-11：检查 `profinet_master_backend/shared/{contract,validation}.mbt`、`profinet_master_backend/server/{main.mbt,api.hurl}` 的 shared/backend/frontend/Hurl 分层。
