# W5B Fabric Load Profile 本地前置研究

## 范围
- 任务：`W5B-FABRIC-LOAD-PROFILE-MIN`。
- 运行阶段：dev-loop / research / implementation。
- 证据类别：本地 `lockwire/sim`、`lockwire/trace`、W5A offline bridge 结果。
- 非目标：不实现完整 `SwitchedFabricMedium`、真实 netload、ART/PI 认证、pcap/tshark 或真实 PROFINET 设备。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| K1 minimal Fabric | `lockwire/sim/fabric.mbt` | 已有 `FabricCapabilities::minimal_partitionable()`、partition/heal/drop/late/reorder trace vocabulary 和 deterministic digest。 | 采纳 | W5B 应在这个主架构支撑面上扩展 load profile，而不是直接构建协议栈 bridge。 |
| W5A offline bridge | `fieldbus_core/profinet_trace_bridge/` | 已将本地 `profinet_master` fixtures 映射为阶段化 `TraceLog` 和 ProtocolMonitor input。 | 采纳为边界 | W5B 不再读 `profinet_master`，只补 Fabric load semantics 的本地前置能力。 |
| `lockwire/trace` | `lockwire/trace/trace.mbt` | Replay、portable digest、`TraceDirection::Probe/Meta` 可表达非对象级诊断事件。 | 采纳 | 背景流量和 netload 语义占位应作为 Probe/Meta 事件，不伪装成真实负载测量。 |
| locked validation | `TASKS.md` `W5V-PROFINET-LIVE-ART-NETLOAD-LOCKED` | 真实 PROFINET RT、完整 SwitchedFabricMedium、p-net/ART、真实 netload 和认证仍 blocked。 | 拒绝作为本轮证据 | W5B 只完成 deterministic local fixture 和 acceptance wording。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| load 描述 | `FabricLoadClass`、`FabricBackgroundFlow`、`FabricLoadProfile` | `lockwire/sim` | 用结构化流描述 RT、background、acyclic 和 netload placeholder，避免把负载写死成字符串。 |
| trace 运行 | `FabricLoadProfileRun`、`run_profinet_rt_load_profile` | `lockwire/sim` | 复用 K1 minimal Fabric baseline，再追加 RT/background/netload Probe 事件。 |
| acceptance 报告 | `ProfinetRtLoadTraceReport` | tests / `TASKS.md` evidence | 明确 `complete_switched_fabric=false`、`real_netload_evidence=false`、`art_pi_certification_evidence=false`。 |

## 风险与开放问题
- 背景流量只是 deterministic fixture，不是 queueing、bandwidth、priority、jitter 或 switch buffer 仿真。
- netload 仅是语义占位，不能替代真实 pcap/tshark、ART/PI 或设备互操作证据。
- 后续若要完整 Fabric，需要单独设计 queue/scheduler/topology/link capacity，而不是扩张本轮 placeholder。

## 实现目标
- `lockwire/sim/load_profile.mbt`：新增 Fabric load profile、PROFINET RT load trace fixture 和 report。
- `lockwire/sim/load_profile_test.mbt`：覆盖 profile 结构、trace replay/digest、非 live/非 ART/非完整 Fabric 边界。
- `lockwire/Lockwire.mbt`、`.mbti`：re-export W5B public API，并审计 public interface 变化。
- `TASKS.md`：完成后归档 W5B；保留 W5V locked validation。

## 来源
- `TASKS.md`，访问日期 2026-06-30：W5B 验收与 W5V blocker。
- `docs/research/k1-fabric-partition-min.md`、`lockwire/sim/fabric.mbt`，访问日期 2026-06-30：K1 minimal Fabric 能力与 trace vocabulary。
- `docs/research/w5a-profinet-offline-trace-bridge.md`，访问日期 2026-06-30：W5A offline bridge 已完成，W5B 不直接读协议资产。
- `lockwire/trace/trace.mbt`，访问日期 2026-06-30：Replay、portable digest、Probe/Meta 事件能力。
