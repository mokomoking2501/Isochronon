# W4B Zenoh Fabric Session 本地模拟研究

## 范围
- 任务：在 K1 minimal Fabric 上做 zenoh-style protocol session / partition-heal liveness simulation，远端 authority/session 通过 ProtocolMonitor，partition/heal 只使用本地 `TraceLog` 和随机包络口径。
- 运行阶段：dev-loop / research / implementation。
- 证据类别：本地源码、本地架构文档、本地已归档任务。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| K1 minimal Fabric | `lockwire/sim/fabric.mbt` | `FabricCapabilities::minimal_partitionable()` 暴露 `partitionable=true`、`background_load=false`；`run_fabric_partition_heal` 产生 partition/heal/drop/late/reorder trace 和计数。 | 采纳 | W4B 应复用 K1，不新建桥接层或真实网络。 |
| Topology fault trace | `lockwire/fault/fault.mbt` | `TopologyFaultHit::Partition` 输出 `TraceDirection::Fault`，`Heal` 输出 `Meta`。 | 部分采纳 | 原始 K1 trace 保留为 fabric evidence；组合到 ObjectMonitor session trace 时需要转成 envelope metadata/probe，避免误触发对象级 terminal fault。 |
| W4A zenoh mirror | `fieldbus_core/zenoh_mirror/zenoh_mirror.mbt` | 已有 `ZenohKey` binding、non-live 能力向量、CiA 402 Object/Protocol monitor 输入和 report。 | 采纳 | W4B 应在 W4A 之上增加 session/fabric envelope，不改对象语义。 |
| ObjectMonitor | `isocontract/contract.mbt` | 任意 `TraceDirection::Fault` 都会设置 `terminal_fault_seen`，之后的 command 会失败。 | 采纳为约束 | 拓扑 partition 不是对象 terminal fault；session 组合 trace 必须保留 label 但避免使用 Fault direction。 |
| live zenoh runtime | `TASKS.md` `W4V-ZENOH-LIVE-INTEROP-LOCKED` | 真实 zenohd/zenoh-pico、网络互通、吞吐/延迟属于 locked validation。 | 拒绝作为本轮证据 | W4B 仅证明本地 session/fabric 调用链，不声称 live interop。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| session report | `ZenohFabricSessionReport` | `fieldbus_core/zenoh_mirror` | 汇总 W4A conformance 和 K1 fabric evidence，明确 live interop 为 false。 |
| session trace | `zenoh_fabric_session_trace_fixture` | `lockwire/trace`、Concord monitor | 把 W4A profile trace 与 K1 fabric label 合成一条本地 replay trace，fabric 扰动以 `Meta/Probe` 表达。 |
| liveness boundary | `late_delivery_boundary_ns`、`liveness_boundary` | report/test/TASKS evidence | 说明只验证 heal 后本地 replay/protocol order，不能推出真实 zenoh 延迟或吞吐。 |
| fabric evidence | `fabric_*_count`、`fabric_trace_event_count` | report/test | 保留 partition/heal/drop/late/reorder 计数来自 K1 原始 trace。 |

## 风险与开放问题
- 组合 trace 中拓扑 partition 使用 metadata/probe 表达，不等于真实 zenoh network partition fault；真实互通仍在 `W4V` locked。
- 当前 ProtocolMonitor 只按 label/direction/role 检查顺序，不表达远端重连、session lease 或 QoS；W4B 只能验证本地 session 调用链。
- `FabricCapabilities::background_load=false`，因此本轮不能声称吞吐、背景流量或 netload。

## 实现目标
- `fieldbus_core/zenoh_mirror/session.mbt`：新增 `ZenohFabricSessionReport`、组合 trace、observer report 和 report builder。
- `fieldbus_core/zenoh_mirror/zenoh_fabric_session_test.mbt`：覆盖 K1 能力复用、partition/heal/drop/late/reorder 计数、Object/Protocol/ObserverBackend 通过和 non-live 边界。
- `fieldbus_core/zenoh_mirror/moon.pkg`、`fieldbus_core/FieldbusCore.mbt`：引入 `lockwire/sim` 并 re-export W4B public API。
- `TASKS.md`：完成后归档 `W4B-ZENOH-FABRIC-SESSION-SIM`，保留 W2A 为下一项。

## 来源
- `TASKS.md`，访问日期 2026-06-30：W4B 验收和 `W4V` locked validation 边界。
- `docs/research/k1-fabric-partition-min.md`，访问日期 2026-06-30：minimal Fabric 已完成边界。
- `lockwire/sim/fabric.mbt`，访问日期 2026-06-30：`run_fabric_partition_heal` 与 fabric capability/report。
- `lockwire/fault/fault.mbt`，访问日期 2026-06-30：TopologyFault trace direction 语义。
- `fieldbus_core/zenoh_mirror/zenoh_mirror.mbt`，访问日期 2026-06-30：W4A object mirror 和 conformance 输入。
