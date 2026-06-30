# 非实机协议架构路线重排研究

## 范围
- 任务：根据用户要求，将真实验证、外部 oracle、认证、pcap/tshark、硬件环境相关任务归入锁定分类；优先推进 W4、W2、W1B、W5 的非实机架构内容。
- 运行阶段：dev-loop / task-breakdown；本轮不实现代码。
- 证据类别：本地架构文档、本地已归档任务、本地源码。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 架构路线 | `docs/Isochronon-architecture.md` §7 | 路线为 W1(CANopen) -> K1/W4(zenoh) -> W2(Modbus) -> W5(PROFINET)，PROFINET live/ART/Netload 后置。 | 采纳 | 用户要求先完成架构，暂不处理真实验证。 |
| K1 minimal Fabric | `lockwire/sim/fabric.mbt`、`docs/research/k1-fabric-partition-min.md` | 已有 `FabricCapabilities::minimal_partitionable()`、partition/heal、drop/late/reorder trace vocabulary。 | 采纳 | W4 的 Object mirror / Protocol session 可以基于 minimal Fabric 继续推进，不需要 live zenoh。 |
| W1A CANopen | `fieldbus_core/canopen/canopen.mbt`、`docs/research/w1a-canopen-cia402-local.md` | 已有 CANopen COB-ID、NMT、CiA 402 binding、contract、protocol、trace fixture、ObserverBackend report。 | 采纳 | W1B 非实机下一步应是 frame/medium/SDO-PDO skeleton，不是 vcan oracle。 |
| PROFINET readiness | `docs/research/protocol-stack-readiness-audit.md`、`profinet_master/` | `profinet_master` 子包可提供 offline parse/encode surface；live API、pcap、设备和认证不能作为本地架构完成证据。 | 采纳 | W5 应先做 offline trace bridge / fabric load profile，真实 ART/Netload/认证保持 locked。 |
| Object/Protocol monitors | `isocontract/`、`concord/protocol_ast/`、`lockwire/trace/` | 已有 ObjectBinding、ObjectMonitor、ProtocolMonitor、ObserverBackend、TraceLog。 | 采纳 | W4/W2/W1B/W5 非实机任务都应落到 trace + contract + protocol monitor 输入。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 验证锁定分类 | `Locked Validation Backlog` | `TASKS.md` 当前未完成任务 | 将真实设备、pcap、外部 oracle、认证、发布凭据等不本地可闭合事项从架构任务中拆出，避免阻塞本地架构闭环。 |
| W4 非实机 | `W4A-ZENOH-OBJECT-MIRROR-LOCAL`、`W4B-ZENOH-FABRIC-SESSION-SIM` | `fieldbus_core/zenoh_mirror` 或后续本地包，`lockwire/sim` minimal Fabric | 先做 key expression binding、object mirror、Protocol session、partition/heal/liveness trace，不接 zenoh-pico 或 zenohd。 |
| W2 非实机 | `W2A-MODBUS-REGISTER-PROFILE`、`W2B-MODBUS-FRAMING-SIM` | `fieldbus_core/modbus` | 先做 register-backed Query/Command、TCP/RTU frame fixture、t3.5 静默定界模型，不接真实串口/TCP 设备。 |
| W1B 非实机 | `W1B-CANOPEN-FRAME-MEDIUM-ARCH` | `fieldbus_core/canopen`、后续 `lockwire/sim` ArbitratedBus skeleton | 在 W1A binding 后补 CAN frame envelope、SDO/PDO expedited fixture、arbitration/error-state skeleton；vcan oracle 改锁定。 |
| W5 非实机 | `W5A-PROFINET-OFFLINE-TRACE-BRIDGE`、`W5B-FABRIC-LOAD-PROFILE-MIN` | `fieldbus_core/profinet_trace_bridge`、`profinet_master/` 本地资产、`lockwire/sim` | 先消费 `profinet_master` offline parser/fixtures，映射 DCP/RPC/AR/IO/Alarm 阶段 trace；netload/ART/设备保留 locked。 |

## 风险与开放问题
- `profinet_master/` 在父仓库仍是未跟踪本地资产；W5 非实机任务可以依赖其本地 workspace member，但父仓库提交不应纳入该目录内容。
- W4 的 zenoh 当前只允许纯 MoonBit mirror/session 模型；真实 zenohd/zenoh-pico 互通属于 locked validation。
- W1B 名称从旧的 vcan oracle blocker 改为非实机架构切片；原 vcan/CANopenNode oracle 需保留为单独 locked validation 行，避免丢失来源。

## 实现目标
- `TASKS.md`：新增非实机协议架构 backlog，按 W4 -> W2 -> W1B -> W5 排列 Open 项。
- `TASKS.md`：新增 locked validation backlog，保留 MC1F、W1V、W2V、W4V、W5V 等真实验证/外部 oracle blocker。
- 后续 dev-loop：优先从 `W4A-ZENOH-OBJECT-MIRROR-LOCAL` 开始实现。

## 来源
- `TASKS.md`，访问日期 2026-06-30：当前 W4/W2/W1B/W5 状态和 MC1F blocker。
- `docs/Isochronon-architecture.md` §1.1、§1.2、§1.3、§4、§7，访问日期 2026-06-30：能力向量、Object Contract、Protocol Contract、接入六件套和路线。
- `docs/lockwire-plan.md` §9、§10.3、§15，访问日期 2026-06-30：minimal Fabric、partition/heal、完整 Fabric 后置。
- `docs/research/k1-fabric-partition-min.md`，访问日期 2026-06-30：minimal Fabric 已完成边界。
- `docs/research/w1a-canopen-cia402-local.md`，访问日期 2026-06-30：CANopen W1A 本地 binding 已完成边界。
- `docs/research/protocol-stack-readiness-audit.md`，访问日期 2026-06-30：PROFINET offline bridge 候选和 live blocker。
