# CL3 ObserverBackend 研究

## 范围
- 任务：在 Concord 侧补 `ObserverBackend` / combined conformance report，把 `ObjectMonitor` 与 `ProtocolMonitor` 对同一 `TraceLog` 的结果组合为可归档 verdict。
- 运行阶段：offline/replay conformance monitor；不进入 native live I/O、真实设备、pcapng 导出或发布阶段。
- 证据类别：本地 `TASKS.md`、架构文档、W-1/CL1/CL2 研究记录、当前 MoonBit 源码与 generated `.mbti`。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| CL3 backlog | `TASKS.md` `CL3-OBSERVER-BACKEND` | 要求同一 `TraceLog` 输出 object/protocol 两类 verdict、matched steps、checked events、首个失败事件和原因，并覆盖 orphan receive、mixed role、过期 command、fault 后继续 command。 | 采纳 | 这是本轮验收来源。 |
| 架构清单⑥ | `docs/Isochronon-architecture.md` §4、§5.5 | `ObserverBackend` 不通信，只消费录制迹，对照 `Protocol AST` / object contract 做 conformance；Protocol AST 与 moonchor 对齐，不从编舞反编译。 | 采纳 | 本轮先落 `Protocol AST + Object Contract` 的可归档 monitor，不引入 moonchor backend。 |
| W-1 契约核 | `docs/research/w-1-contract-kernel.md` | 已有 `ObjectMonitor`、`ProtocolMonitor`，同一 trace 可分别通过或失败，但没有组合报告对象。 | 采纳并扩展 | CL3 应复用两个 monitor，不重复实现对象或协议规则。 |
| `ObjectMonitor` | `isocontract/contract.mbt` | `ObjectMonitorReport` 暴露 `checked_events` 与 `violations`；可检查 authority、freshness、deadline、payload range、fault 后继续 command。 | 采纳 | combined report 直接嵌入 object report，并从首个 violation 提取失败摘要。 |
| `ProtocolMonitor` | `concord/protocol_ast/protocol_ast.mbt` | `ProtocolMonitorReport` 暴露 `matched_steps`、`violations`、`last_event_time`；按单个 `LocalProtocol` 检查 label 顺序、role/direction、terminal fault。 | 采纳并扩展 | CL3 需要对多个 role projection 运行 monitor，并聚合 protocol verdict。 |
| MoonBit IDE 工具 | `moon ide outline concord\protocol_ast` | 当前 workspace 下报 `could not find package for folder ...`。 | 记录限制 | 本轮改用源码和 `.mbti` 审计；不把 IDE 工具失败当作代码失败。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 角色级 protocol verdict | `RoleProtocolReport` 保存 `role`、`matched_steps`、`violations`、`last_event_time` | `mokomoking2501/concord/protocol_ast` public type | 逐角色 projection 是 Protocol AST 的自然边界，避免把多角色逻辑塞回 `ProtocolMonitor`。 |
| 汇总 report | `ConformanceReport` 保存 `protocol_id`、`object_report`、`protocol_reports`、`checked_events`、`matched_steps`、`first_failure` | `ObserverBackend::check_trace` 返回值 | 同一对象可归档 object/protocol verdict 与首个失败摘要，后续 artifact 层可直接保存。 |
| 首个失败摘要 | `ConformanceFailure` 记录 `source`、`event_id`、`role`、`reason` | report helper | 满足验收对首个失败事件和原因的要求，同时不改变已有 violation 类型。 |
| ObserverBackend | `ObserverBackend::new(registry, protocol, roles)` + `check_trace(log)` | Concord 侧 facade re-export | 明确这是 observer/conformance 层，只消费 trace，不参与通信或真实 I/O。 |
| 测试边界 | 正例 + orphan receive、mixed role、过期 command、fault 后继续 command | `concord/protocol_ast/protocol_ast_test.mbt` | CL3 只补组合层测试，底层 object/protocol 规则继续由已有 tests 覆盖。 |

## 风险与开放问题
- 本轮 `ObserverBackend` 不实现 moonchor backend，也不生成或执行编舞函数；它只是 `Protocol AST + Object Contract` 的 offline conformance facade。
- `ProtocolMonitor` 目前是线性 local protocol，仍不表达 `Choice`、`Rec`、`Timeout` 或 mixed choice 静态检查；CL3 的 mixed role 负例以 trace 中错误角色/方向触发。
- 首个失败摘要按 object report 优先、再按 roles 顺序扫描 protocol report；这保持确定性，但不是按全局时间排序的跨 report merge。
- 本轮不实现 pcapng/sidecar artifact，也不读取或提交 `MoonECAT/`、`profinet_master/` 本地资产。

## 实现目标
- `concord/protocol_ast/protocol_ast.mbt`：新增 `ConformanceFailure`、`RoleProtocolReport`、`ConformanceReport`、`ObserverBackend` 与 helper。
- `concord/protocol_ast/protocol_ast_test.mbt`：覆盖 combined report 正例和 orphan receive、mixed role、过期 command、fault 后继续 command 负例。
- `concord/Concord.mbt`：re-export CL3 public types。
- `pkg.generated.mbti`：更新 public API 证据。
- `TASKS.md`：完成后归档 CL3，保留 CL4 为下一项。

## 来源
- `TASKS.md`，访问日期 2026-06-27：`CL3-OBSERVER-BACKEND` 验收。
- `docs/Isochronon-architecture.md`，访问日期 2026-06-27：§4 清单⑥与 §5.5 `ObserverBackend` 边界。
- `docs/research/w-1-contract-kernel.md`，访问日期 2026-06-27：W-1 `ObjectMonitor` / `ProtocolMonitor` 现状。
- `docs/research/cl1-contract-ingest.md`，访问日期 2026-06-27：Protocol AST fixture 边界。
- `docs/research/cl2-binding-primitives.md`，访问日期 2026-06-27：Object Contract lint 和 binding primitives 现状。
- `isocontract/contract.mbt`，访问日期 2026-06-27：`ObjectMonitorReport`、`ObjectViolation`。
- `concord/protocol_ast/protocol_ast.mbt`，访问日期 2026-06-27：`ProtocolMonitorReport`、`ProtocolViolation`、local projection。
