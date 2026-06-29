# K1-FABRIC-PARTITION-MIN 最小 Fabric 分区/愈合研究

## 范围

- 任务：补齐主架构里的 `partitionable=true` 故障词汇、最小 Fabric 分组隔离和 seed 可复放 partition/heal 场景。
- 本轮重点是架构结构完整性，不构建协议栈 bridge，不接 MoonECAT/PROFINET runtime，不实现背景流量发生器或 netload。
- 经验记录：协议栈 readiness 审查只应产生接入边界和后续切片；在主架构仍缺 K1 时，不应直接构建桥接层，而应先在 Lockwire/Isochronon 核心结构中寻找最近的架构缺口并补齐。

## 现有实现综述

| 来源 | 位置 | 现有行为 | 本轮取舍 |
| --- | --- | --- | --- |
| 能力向量 / K1 架构要求 | `docs/Isochronon-architecture.md` §1.1、§2.3、§4、§7 | `partitionable=true` 才解锁 Partition/Heal，K1 是场景层故障编排器 + SwitchedFabric 最小分组隔离原语。 | 采纳为验收标准；只做 minimal Fabric，不做完整 SwitchedFabricMedium。 |
| Fabric 最小实现要求 | `docs/lockwire-plan.md` §10.3、§15 L4 | MVP 先做延迟、丢失、乱序、分组隔离/愈合；背景流量与 netload 后置。 | 本轮实现 partition/heal、drop、late、reorder trace vocabulary；明确不含背景流量。 |
| 现有 P2P/Segment | `lockwire/sim/sim.mbt` | 已有 `P2pLink` 和 `SegmentLine`，但没有分组隔离或 topology-level fault。 | 不改已有语义；新增 `fabric.mbt` 承载最小 Fabric。 |
| 现有 FaultPlan | `lockwire/fault/fault.mbt` | 已有 frame-local delay/drop/corrupt/dup/reorder。 | 补 `TopologyFaultKind::Partition/Heal` 和 `TopologyFaultHit`，避免把跨链路相关故障塞进单帧 `FaultKind`。 |
| 现有 TraceLog | `lockwire/trace` | 已能记录 `TraceEvent`、portable digest 和 golden text。 | K1 场景直接输出 `TraceLog`，用于 replay/digest/pcapng 后续消费。 |

## 抽象与接口提案

- `FabricCapabilities`：表达 minimal Fabric 的能力向量，重点暴露 `partitionable=true` 和 `background_load=false`。
- `TopologyFaultKind` / `TopologyFaultHit`：把 partition/heal 作为拓扑级故障记录到 trace；`Partition` 用 `TraceDirection::Fault`，`Heal` 用 `TraceDirection::Meta`。
- `MinimalFabric`：只实现节点、基础延迟、端口组隔离和 heal；实现 `@core.Medium`，跨组帧在分区期间丢弃。
- `FabricPartitionScript`：固定 seed、partition_at、heal_at 和 port groups，作为后续 scenario/fabric 编排器的最小脚本形状。
- `run_fabric_partition_heal(seed~)`：生成一条包含 `fabric.partition`、`fabric.heal`、`fabric.drop.partition`、`fabric.rx.late`、`fabric.rx.reordered` 的可复放 trace。

## 风险与开放问题

- `MinimalFabric` 不是完整 SwitchedFabric：没有每端口优先级队列、背景流量、netload 丢帧、PROFINET ART 口径或真实 I/O。
- 本轮没有接入 zenoh、MoonECAT 或 PROFINET；协议栈 bridge 应在主架构具备 partition/heal 和 trace artifact 基础之后再切片推进。
- 当前 `FabricPartitionScript` 是固定最小脚本，后续可扩展为由 seed 派生的脚本 DSL、负载剖面和 liveness 收敛谓词。

## 实现目标

- `lockwire/fault`：新增 topology-level partition/heal trace 事件。
- `lockwire/sim`：新增 minimal Fabric、能力向量、partition/heal script、可复放 runner 和 tests。
- `lockwire/cmd/main`：新增 `k1-partition-heal --seed N` smoke 输出。
- `TASKS.md`：归档 K1，并记录 PS1 bridge 不能绕过主架构补齐。

## 来源

- `TASKS.md`，访问日期 2026-06-29：`K1-FABRIC-PARTITION-MIN` 验收。
- `docs/Isochronon-architecture.md` §1.1、§2.3、§3.3、§4、§7，访问日期 2026-06-29。
- `docs/lockwire-plan.md` §9、§10.3、§15 L4，访问日期 2026-06-29。
- `lockwire/sim/sim.mbt`、`lockwire/fault/fault.mbt`、`lockwire/scenario/scenario.mbt`、`lockwire/trace/pkg.generated.mbti`，访问日期 2026-06-29。
