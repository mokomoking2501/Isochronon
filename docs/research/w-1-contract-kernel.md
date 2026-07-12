# W-1 Contract Kernel 研究

## 范围
- 任务：建立 `isocontract` 与 `concord/protocol_ast` 的本地包最小闭环。
- 运行阶段：simulation/offline trace monitor；不进入真实总线、native I/O 或发布阶段。
- 证据类别：本地架构文档、本地 Lockwire trace/observe API、本地 MoonECAT / profinet_master 协议资产。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 架构路线 | `docs/Isochronon-architecture.md` §1.2、§1.3、§7 | W-1 要交付 Object Contract、binding AST、contract_lint、ObjectMonitor，以及 Protocol AST、local projection、ProtocolMonitor；示例对象为 `axis.actual_position / axis.target_position / axis.statusword / axis.lifecycle`，示例协议为 `AxisAuthority`。 | 采纳 | 这是 W-1 的直接验收来源。 |
| Lockwire trace | `lockwire/trace/trace.mbt` | `TraceEvent` 已包含 `vtime`、`raw_ns`、`node_id`、`medium_id`、`direction`、`payload_digest`、`label`；`TraceLog` 可保存事件序列。 | 采纳 | ObjectMonitor 与 ProtocolMonitor 可以直接消费同一 `TraceLog`，不需要改 Lockwire 内核。 |
| Lockwire observe | `lockwire/observe/observe.mbt` | 现有 `TraceSink` / `TimelineProbe` 只负责记录事实，不解释协议 verdict。 | 采纳 | W-1 monitor 保持在契约层，避免把 observe 变成协议判官。 |
| MoonECAT monitor | `MoonECAT/runtime/monitor.mbt`、`MoonECAT/runtime/verdict.mbt` | MoonECAT 已有 runtime monitor 和 `Verdict` 分级，但绑定在 EtherCAT runtime 快照上。 | 拒绝直接依赖 | `isocontract` / `concord` 必须协议无关；MoonECAT 作为 W0 资产和参考，不进入 W-1 依赖链。 |
| MoonECAT DS402 资产 | `MoonECAT/runtime/run.mbt`、`MoonECAT/runtime/runtime_wbtest.mbt` | 已有 DS402 SII/PDO 映射、`0x6040` controlword、`0x6041` statusword、`0x6060` mode 的启动输出和 mailbox 命令证据。 | 采纳为 W0 输入 | 证明本地协议资产足够支撑 W0，但 W-1 只建立抽象层。 |
| profinet_master 资产 | `profinet_master/moon.mod`、`profinet_master/` 包目录 | 本地资产已作为 workspace member 暴露，包含 `ar`、`dcp`、`rpc`、`profidrive`、`simulation`、`verification` 等包。 | 拒绝直接依赖 | W-1 是协议无关契约核；PROFINET 资产后续作为协议 binding / oracle 输入，不进入本地框架核。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 对象契约 | `ObjectContract`、`ObjectKind`、`Schema`、`TimingContract`、`SafetyContract` | `mokomoking2501/isocontract` root package | 对象语义不依赖具体总线，可被 MoonECAT / CANopen / zenoh binding 复用。 |
| binding AST | `ObjectBinding`、`BindingKind`、`Authority` | `ObjectContract::with_binding` 与 `ContractRegistry` | 当前先以 trace label binding 闭环，后续可扩展到 PDO/SDO/key expression。 |
| 契约 lint | `ContractRegistry::lint` | 检查重复对象、未知 binding、负 timing、非法 Command 权限和范围 | 本地包可静态挡住明显坏契约，不等待协议包运行。 |
| ObjectMonitor | `ObjectMonitor::check_trace` | 消费 `@trace.TraceLog` | 与 Lockwire trace schema 对齐，可检查 authority、freshness、deadline/range、fault 后继续 command。 |
| Protocol AST | `GlobalProtocol`、`ProtocolMessage`、`LocalProtocol` | `mokomoking2501/concord/protocol_ast` | 显式规格工件，不从 moonchor 或协议实现反推。 |
| local projection | `GlobalProtocol::project` | 按 `Role` 生成 `LocalStep` | W-1 先实现线性控制面投影，choice/recursion 后续扩展。 |
| ProtocolMonitor | `ProtocolMonitor::check_trace` | 消费同一 `@trace.TraceLog` | 对照 local protocol 检查 label 顺序、role/direction 和 terminal fault。 |

## 风险与开放问题
- YAML/JSON 文本 ingest 暂不进入本地包 MVP；当前提供 typed builder 和普通数据表，等对象目录稳定后再补解析器。
- `payload_digest` 只能作为 W-1 的数值范围占位，真实 payload schema/range 需要后续 trace payload 或协议 binding 提供解码结果。
- W-1 的 Protocol AST 只覆盖线性消息序列和 terminal label；`Choice`、`Rec`、`Timeout`、`Fault` AST 形态后续按 W0/W1 需求扩展。
- `MoonECAT/` 与 `profinet_master/` 都是本地协议资产且带独立 `.git`，本轮不把它们作为父仓库普通目录提交。

## 实现目标
- `isocontract/`：新增本地 MoonBit module，提供对象契约、binding、lint、ObjectMonitor 和 `axis_authority_contracts`。
- `concord/protocol_ast/`：新增 Protocol AST、local projection、lint、ProtocolMonitor 和 `axis_authority_protocol`。
- `concord/`：新增 facade package，作为后续 Concord 包入口。
- `moon.work`：把 `isocontract`、`concord` 作为本地 workspace member；用户导入的协议资产仍按本地工作区资产处理，不纳入 W-1 契约核依赖。
- `TASKS.md`：M7 保持后置；W-1 完成后归档，W0 转为下一项。

## 来源
- `docs/Isochronon-architecture.md`，访问日期 2026-06-27：W-1/W0 路线、Object Contract 和 Protocol Contract 边界。
- `lockwire/trace/trace.mbt`，访问日期 2026-06-27：`TraceEvent` / `TraceLog` 可作为 monitor 输入。
- `lockwire/observe/observe.mbt`，访问日期 2026-06-27：observe 只记录事实，不承载协议 verdict。
- `MoonECAT/runtime/monitor.mbt`、`MoonECAT/runtime/verdict.mbt`，访问日期 2026-06-27：协议资产已有 runtime monitor 参考，但 W-1 不直接依赖。
- `MoonECAT/runtime/run.mbt`、`MoonECAT/runtime/runtime_wbtest.mbt`，访问日期 2026-06-27：DS402 controlword/statusword/mode 本地证据，作为 W0 输入。
- `profinet_master/moon.mod`、`profinet_master/` 包目录，访问日期 2026-06-27：本地协议资产已作为 workspace member 暴露，但 W-1 不直接依赖。
