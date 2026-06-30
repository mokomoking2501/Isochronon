# W4A Zenoh Object Mirror 本地架构研究

## 范围
- 任务：实现纯 MoonBit `zenoh object mirror` 架构切片，为 CiA 402 对象建立 `ZenohKey` binding、能力向量、mirror trace fixture 和 Object/Protocol monitor 输入。
- 运行阶段：dev-loop / research / implementation。
- 证据类别：本地源码、本地架构文档、本地已归档任务。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `isocontract` | `isocontract/contract.mbt` | `BindingKind` 已包含 `ZenohKey`，lint 规则要求 `key` 非空；`ObjectBinding::matches` 仍按 label、medium、direction 匹配 trace。 | 采纳 | W4A 只需要提供 key expression 和 trace label，不需要改 ObjectMonitor。 |
| CiA 402 profile | `fieldbus_core/profile_cia402/profile_cia402.mbt` | `cia402_contracts_for_bindings` 可把任意 medium binding 映射成相同对象语义；`cia402_enable_fault_reset_protocol` 已覆盖 8 步 enable/fault reset 流程。 | 采纳 | zenoh mirror 是对象映射层，应复用 profile 语义而不是复制状态机。 |
| CANopen adapter | `fieldbus_core/canopen/canopen.mbt` | 已有 medium-local asset、binding、contract、protocol、trace fixture、ObserverBackend report 模式。 | 采纳 | W4A 可沿用同样包边界和测试形状。 |
| K1 minimal Fabric | `lockwire/sim/fabric.mbt`、`docs/research/k1-fabric-partition-min.md` | 已有 partitionable fabric 能力和 partition/heal trace vocabulary。 | 暂不采纳到 W4A 实现 | W4A 只做 object mirror；W4B 再消费 K1 做 session/fabric liveness。 |
| live zenoh runtime | `docs/Isochronon-architecture.md` §7 W4′ | 路线允许未来 zenoh-pico/zenohd/网络互通。 | 拒绝作为本轮证据 | 用户要求真实验证先锁定；本轮不得声称 live interop、吞吐或硬实时。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| medium identity | `zenoh_mirror_medium_id()` | `fieldbus_core/zenoh_mirror`、root facade | 与 CANopen/MoonECAT adapter 的 `*_medium_id` 形状一致。 |
| 能力向量 | `ZenohMirrorCapabilities::local_non_live()` | 测试、研究记录、后续 W4B | 明确 `partitionable=true`、`bounded_delay=false`、`hard_realtime_sink=false`，防止把 mirror 当成硬实时闭环证据。 |
| object mirror asset | `ZenohCia402Mirror`、`zenoh_cia402_mirrors` | 包内 public API、`.mbti` | 记录 object id、label、key、mirror kind、方向和行为，便于审计 key expression。 |
| contract/protocol 输入 | `zenoh_cia402_bindings/contracts/protocol/observer_backend` | `isocontract`、`concord` | 复用现有 ObjectMonitor/ProtocolMonitor，不新建桥接层。 |
| trace fixture | `zenoh_cia402_trace_fixture` | `lockwire/trace` | 以 Meta 事件标注 session/diagnostic，Object/Protocol 只检查 8 个 CiA 402 label。 |

## 风险与开放问题
- `ZenohKey` 当前 lint 只校验 key 非空，尚未实现 key expression grammar；W4A 只能验证本地约定，不验证真实 zenoh keyexpr parser。
- `TraceEvent` 没有独立 key 字段，monitor 匹配仍靠 label/medium/direction；key 作为 binding 审计证据保存在 contract 中。
- `bounded_delay=false` 和 `hard_realtime_sink=false` 必须留在 report/API 中，避免后续文档误把 mirror 作为实时控制通道。

## 实现目标
- `fieldbus_core/zenoh_mirror/zenoh_mirror.mbt`：新增能力向量、CiA 402 mirror asset、`ZenohKey` binding、contract/protocol/observer 和 trace fixture。
- `fieldbus_core/zenoh_mirror/zenoh_mirror_test.mbt`：覆盖 key lint、能力向量、ObjectMonitor、ProtocolMonitor、ObserverBackend 和非硬实时声明。
- `fieldbus_core/FieldbusCore.mbt`、`fieldbus_core/moon.pkg`：root facade 显式 re-export W4A API。
- `TASKS.md`：完成后归档 `W4A-ZENOH-OBJECT-MIRROR-LOCAL`，保留 W4B 为下一项。

## 来源
- `TASKS.md`，访问日期 2026-06-30：W4A 任务验收和 locked validation 边界。
- `docs/research/non-live-protocol-architecture-roadmap.md`，访问日期 2026-06-30：非实机协议架构队列和真实验证锁定策略。
- `docs/Isochronon-architecture.md` §1.1、§1.2、§7，访问日期 2026-06-30：能力向量、Object/Protocol contract 和 W4′ 路线。
- `isocontract/contract.mbt`，访问日期 2026-06-30：`ZenohKey` binding lint 和 ObjectMonitor 匹配行为。
- `fieldbus_core/profile_cia402/profile_cia402.mbt`，访问日期 2026-06-30：CiA 402 profile contract/protocol 复用面。
- `fieldbus_core/canopen/canopen.mbt`，访问日期 2026-06-30：medium-local adapter 模式。
