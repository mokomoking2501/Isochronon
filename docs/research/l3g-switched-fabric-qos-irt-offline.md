# L3G SwitchedFabric QoS/IRT 离线调度研究

## 范围
- 任务：在 L3F FIFO queue/capacity/load 模型之上补协议无关的 QoS/IRT 离线调度证据。
- 运行阶段：Lockwire `sim` 层；严格优先级、red/green phase table、netload drop policy 与 trace/replay evidence。
- 证据类别：本地代码、计划文档、L3F 前置实现；不包含真实 NIC、真实交换芯片 QoS、PROFINET ART、pcap/tshark、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| L3F FIFO fabric | `lockwire/sim/switched_fabric.mbt` | 已有 `SwitchedFabricQueueDiscipline`、`SwitchedFabricPort`、`SwitchedFabricTrafficFlow`、FIFO runner、timeline、report、Replay exhaustion 与 deterministic digest。 | 采纳并扩展 | L3G 不重写 L3F，只新增 QoS/IRT 专用 profile/run/report，避免把 FIFO 验收与 priority/IRT 验收混在一起。 |
| L3F 测试 | `lockwire/sim/switched_fabric_test.mbt` | 已覆盖 queue/drop/reorder/jitter/netload、same-seed digest 和 offline 边界。 | 采纳 | L3G 继续用 targeted tests 验证调度证据和 no-live 边界。 |
| Lockwire plan | `docs/lockwire-plan.md` §10.3 | SwitchedFabric 完整版本要求每端口优先级队列、背景流量发生器、netload 丢帧和 IRT 红绿相位离线表。 | 采纳最小闭合 | 本轮实现严格优先级 same-slot 排序、背景/低优先级流、red hold/drop 与 green release fixture，不扩展到真实 switch 或 ART oracle。 |
| 架构路线图 | `docs/Isochronon-architecture.md` §7 | PROFINET RT/ART 和 PI 认证路线后置，IRT 视产品需要后置；SwitchedFabric 可先补离线调度模型。 | 采纳边界 | L3G 只补 Lockwire 离线 substrate，不解锁 `W5V` live validation。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| strict priority | `SwitchedFabricQosIrtProfile` + `StrictPriorityQueue` | `lockwire/sim` public API | 在同 enqueue/同 output port 下按更小 `priority` 先调度，证明高优先级 flow 先于低优先级 backlog。 |
| IRT phase table | `SwitchedFabricIrtPhaseWindow` / `SwitchedFabricIrtPhaseKind` | profile fixture / report / timeline | 用整数 ns window 表达 red/green phase，保持 deterministic、target-agnostic、无真实 clock。 |
| red phase policy | red hold/drop counters + trace labels | `SwitchedFabricQosIrtRun`、`TraceLog` | 高优先级 red frame hold 到下一 green phase，低优先级/netload red frame drop，形成可审计 trace evidence。 |
| green release | `released_in_green_phase` + `fabric.switched.irt.green-release` | timeline / trace / tests | 明确 red-held frame 的释放点，不把 hold/drop 只藏在计数器里。 |
| live boundary | `real_irt_evidence=false` 与 README/TASKS 声明 | report / docs / backlog | 防止把离线 phase table 当成真实 PROFINET IRT、交换芯片 QoS 或认证证据。 |

## 风险与开放问题
- 本轮 strict priority 是离线 fixture 的同槽排序证据，不实现真实交换芯片多队列、CBS/TAS、cut-through/store-and-forward 差异。
- `red_phase_drop_priority_floor` 是本地 netload drop policy，不等同任何 PI/PNO ART 合规规则。
- IRT red/green phase table 不读取真实时钟，不证明设备同步、PTCP、IRT scheduling correctness 或 pcap/tshark oracle。
- `W5V-PROFINET-LIVE-ART-NETLOAD-LOCKED` 仍需真实设备、权限、pcap/tshark、p-net/ART 或认证工具。

## 实现目标
- `lockwire/sim/switched_fabric.mbt`：新增 `SwitchedFabricIrtPhaseKind`、`SwitchedFabricIrtPhaseWindow`、`SwitchedFabricQosIrtProfile`、`SwitchedFabricQosIrtRun`、`SwitchedFabricQosIrtReport` 与 `run_switched_fabric_qos_irt_offline`。
- `lockwire/sim/switched_fabric_test.mbt`：覆盖 strict priority same-slot、高优先级先于低优先级、red hold/drop、green release、trace label、same-seed digest 和 no-live flags。
- `lockwire/Lockwire.mbt`、`lockwire/cmd/main/main.mbt`、`lockwire/README.mbt.md`：导出 API、增加 CLI smoke 和边界说明。
- `TASKS.md`：归档 L3G，并保留 `W5V` 的真实 PROFINET/ART/netload/pcap/tshark blocker。

## 来源
- `TASKS.md`，访问日期 2026-07-02：L3G 验收项和 `W5V` locked validation 边界。
- `docs/lockwire-plan.md`，访问日期 2026-07-02：§10.3 SwitchedFabric 完整版本要求。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-02：§7 PROFINET RT/ART/IRT 路线和后置边界。
- `docs/research/l3f-switched-fabric-full-offline.md`，访问日期 2026-07-02：L3F FIFO 前置模型和未覆盖项。
- `lockwire/sim/switched_fabric.mbt`、`lockwire/sim/switched_fabric_test.mbt`，访问日期 2026-07-02：本地 queue/load 模型与测试风格。
