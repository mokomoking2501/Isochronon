# L3F SwitchedFabric FIFO 离线模型研究

## 范围
- 任务：将 K1/W5B 的 minimal Fabric 与 netload placeholder 扩展为离线 SwitchedFabric FIFO queue/capacity/load 模型。
- 运行阶段：Lockwire `sim` 层；协议无关的 switched fabric queue/link/load/replay 证据。
- 证据类别：本地代码、计划文档、已有 trace/replay fixture；不包含真实 NIC、PROFINET ART、pcap/tshark 或设备互操作。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| K1 minimal Fabric | `lockwire/sim/fabric.mbt` | `MinimalFabric` 支持节点、基础延迟、partition/heal、drop/late/reorder trace vocabulary。 | 采纳 | L3F 继续复用 `TraceLog`、seed digest 和 fabric vocabulary，但不把 K1 扩成协议栈 bridge。 |
| W5B load profile | `lockwire/sim/load_profile.mbt` | `FabricLoadProfile` 描述 RT/background/netload placeholder flow，明确 `complete_switched_fabric=false`。 | 采纳为前置 | L3F 要把 placeholder 升级为离线 queue/capacity/load 记账，而不是继续只追加 probe。 |
| trace/replay | `lockwire/trace/trace.mbt` | `TraceLog`、`Replay`、portable digest 可作为本地证据和回归 oracle。 | 采纳 | L3F 的验收应以 replay exhaustion、same-seed digest 和 stable report 为主。 |
| Locked validation | `TASKS.md` `W5V-PROFINET-LIVE-ART-NETLOAD-LOCKED` | 真实 PROFINET RT、ART/netload、pcap/tshark、认证仍 Blocked。 | 拒绝作为本轮证据 | L3F 只证明 Lockwire 离线 fabric 能力，不解锁 W5V。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| link capacity | `SwitchedFabricPort` / `capacity_octets_per_tick` | `lockwire/sim` public API | 用整数 tick 表达确定性序列化时间，避免浮点和真实 clock。 |
| per-port queue | `SwitchedFabricFrameRecord` / `SwitchedFabricQueueDiscipline` | report/test/trace | 记录 enqueue/depart/arrive、queue occupancy、drop/reorder/jitter，并把本轮 fixture 固定为 FIFO，避免把未实装的优先级调度声明为已验证能力。 |
| background load | `SwitchedFabricTrafficFlow` | profile fixture | 将 RT/background flow 同一化，背景流占用 queue 和 netload 记账。 |
| acceptance report | `SwitchedFabricOfflineReport` | tests / CLI / TASKS evidence | 汇总 replay、digest、drop/reorder/jitter/netload、offline/live 边界。 |

## 风险与开放问题
- `complete_switched_fabric=true` 只表示本地离线模型包含 queue/capacity/background/netload 记账；不表示真实 switch、真实 PROFINET ART 或 PI 认证。
- 当前模型可用确定性整数 tick 表达 serialization/backlog；本轮 fixture 验证 FIFO queue/capacity/load，不模拟真实交换芯片、cut-through/store-and-forward 细节、严格优先级调度、IRT 红绿相位表或 QoS 标准。
- 真实 netload、pcap/tshark、p-net/ART oracle 和设备互操作仍归 `W5V` locked validation。

## 实现目标
- `lockwire/sim/switched_fabric.mbt`：新增 offline switched fabric profile、runner、report 和 timeline。
- `lockwire/sim/switched_fabric_test.mbt`：覆盖 queue/capacity/background/drop/reorder/jitter/netload、replay/digest、非 live 边界。
- `lockwire/Lockwire.mbt`、`lockwire/cmd/main/main.mbt`、`lockwire/README.mbt.md`：导出与 smoke 入口。
- `TASKS.md`：归档 L3F 并保持 W5V/D1V 等 live blocker。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-07-02：§10.3 `SwitchedFabric` 完整版本要求每端口优先级队列、背景流量发生器、netload 丢帧和 IRT 红绿相位离线表。
- `lockwire/sim/fabric.mbt`，访问日期 2026-07-02：K1 minimal Fabric 的 partition/heal/drop/late/reorder 基线。
- `lockwire/sim/load_profile.mbt`，访问日期 2026-07-02：W5B load profile placeholder 和非 live 边界。
- `lockwire/trace/trace.mbt`，访问日期 2026-07-02：Replay、TraceLog portable digest 与 benchmark/report 口径。
