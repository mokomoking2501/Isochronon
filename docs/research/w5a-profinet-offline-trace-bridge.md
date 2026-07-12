# W5A PROFINET Offline Trace Bridge 研究

## 范围
- 任务：`W5A-PROFINET-OFFLINE-TRACE-BRIDGE`。
- 运行阶段：dev-loop / research / implementation。
- 证据类别：本地未跟踪 `profinet_master/` 只读源码与 generated `.mbti`、本地 `lockwire/trace`、`concord/protocol_ast`。
- 非目标：不提交 `profinet_master/` 内容，不调用 rawnet/live API，不声称 pcap、tshark、ART/PI 或真实设备证据。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| workspace 成员 | `moon.work` | `./profinet_master` 是本地 workspace member，但目录未跟踪。 | 采纳为本地只读依赖 | W5A 可在本机验证 bridge，但提交不能包含该目录内容。 |
| PROFINET simulation fixtures | `profinet_master/simulation/pkg.generated.mbti`、`profinet_master/simulation/*.mbt` | 暴露 `ReplayScenario`、`ReplayStep`、`fixture_dcp_identify`、`fixture_rpc_connect`、`fixture_io_cyclic`、`fixture_record_read_im0`、`fixture_alarm_pull` 等 offline fixture。 | 采纳 | 这是最小可审计 offline parse/fixture surface，不触碰 live rawnet。 |
| RPC/record public constants | `profinet_master/rpc/pkg.generated.mbti`、`profinet_master/record/pkg.generated.mbti` | 暴露 Endpoint Mapper opnum/UDP port、PrmEnd/AppReady/Release control command 常量与 label。 | 采纳 | 用于补齐 simulation fixture 中没有直接覆盖的 Endpoint Mapper、PrmEnd、AppReady、Release 阶段标签。 |
| root `profinet_master` API | `profinet_master/pkg.generated.mbti` | 同时暴露 parse/encode/live/measure/validate API。 | 拒绝直接依赖 root live 面 | W5A 只用子包 offline surface，避免 live setter/rawnet/scan 进入验收。 |
| Isochronon trace/protocol | `lockwire/trace/trace.mbt`、`concord/protocol_ast` | `TraceLog`、Replay、portable digest、`ProtocolMonitor` 已可验证阶段化 label 顺序。 | 采纳 | Bridge 输出落到 `TraceLog`，ProtocolMonitor 作为 monitor input 证据。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 阶段分类 | `ProfinetOfflineStage` | `fieldbus_core/profinet_trace_bridge` | 明确 DCP、Endpoint Mapper、Connect、PrmEnd、AppReady、RT exchange、Record、Alarm、Release。 |
| fixture 输入 | `ProfinetOfflineStep`、`ProfinetOfflineStageSummary` | `profinet_offline_steps()`、`profinet_offline_stage_summaries()` | 将 `profinet_master/simulation` 的 replay step 和 `rpc`/`record` 常量归一化为本仓库 trace 事件。 |
| trace bridge | `profinet_offline_trace_fixture()` | `lockwire/trace` | 生成可 replay/digest 的 deterministic `TraceLog`，不接真实网卡。 |
| monitor 输入 | `profinet_offline_protocol()`、`profinet_offline_protocol_report()` | `concord/protocol_ast` | 每个阶段 label 进入 local `ProtocolMonitor`，作为 offline conformance 输入。 |
| 边界报告 | `ProfinetOfflineTraceBridgeReport` | tests / `TASKS.md` evidence | 记录 stage coverage、trace/replay/protocol 计数、`live_rawnet_evidence=false` 与 `root_reexported=false`。 |

## 风险与开放问题
- 本轮 bridge 依赖本机 `profinet_master/` workspace member；该目录未跟踪，提交只包含 Isochronon adapter 和研究记录。
- Endpoint Mapper、PrmEnd、AppReady、Release 中部分阶段使用 public constants 合成 offline stage step，不等于真实 RPC packet parse。
- 没有 pcap/tshark、PROFINET 设备、p-net/ART oracle、背景 netload 或长期运行证据；这些仍归 `W5V` locked validation。

## 实现目标
- `fieldbus_core/profinet_trace_bridge/`：新增独立包，import `mokomoking2501/profinet_master/simulation`、`rpc`、`record`，输出 `TraceLog`、stage summary、ProtocolMonitor report 和 bridge report。
- `fieldbus_core/moon.mod`：声明本地 `mokomoking2501/profinet_master` module dependency。
- 不修改 `fieldbus_core/FieldbusCore.mbt` root re-export，避免未跟踪本地资产依赖泄漏到 root API。
- `TASKS.md`：完成后归档 W5A，保留 W5V live/ART/netload blocker，W5B 继续作为非实机 Fabric load profile。

## 来源
- `TASKS.md`，访问日期 2026-06-30：W5A 验收与 W5V locked validation 边界。
- `moon.work`，访问日期 2026-06-30：`./profinet_master` 本地 workspace member。
- `docs/research/protocol-stack-readiness-audit.md`，访问日期 2026-06-30：PROFINET offline bridge 推荐边界。
- `profinet_master/simulation/pkg.generated.mbti`、`profinet_master/simulation/*.mbt`，访问日期 2026-06-30：offline replay fixture surface。
- `profinet_master/rpc/pkg.generated.mbti`、`profinet_master/record/pkg.generated.mbti`，访问日期 2026-06-30：Endpoint Mapper 与 PrmEnd/AppReady/Release 常量。
- `lockwire/trace/trace.mbt`、`concord/protocol_ast/pkg.generated.mbti`，访问日期 2026-06-30：TraceLog、Replay、ProtocolMonitor 接入面。
