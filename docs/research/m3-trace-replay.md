# M3-TRACE-REPLAY 轨迹记录回放研究

## 范围
- 任务：实现 `Recording` / `Replay` / `digest` / `golden trace` 和 `Probe` 最小 hook。
- 运行阶段：simulation/offline，Lockwire MVP `M3 Trace+Replay`。
- 证据类别：本地 / 设计文档 / 参考实现。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `docs/lockwire-plan.md` | §7.5 | `observe` 提供结构化 `Probe`、`TraceSink`、`MetricSink` hook，并明确 observe 只记录事实，不解释协议语义。 | 采纳 | M3 只做 timeline/trace 事件采集，不加入 verdict、WKC、ESM 或协议监视。 |
| `docs/lockwire-plan.md` | §8.1-§8.3 | trace 是仿真 truth、回放 input、差分 oracle 和 CI golden output；最小字段包含 `event_id`、`parent_id`、`vtime_ns`、`clock_domain`、`raw_ns`、`direction`、`payload_digest`、`rng_step`、`seed`、`backend`。 | 采纳到 MVP | 本轮实现稳定自有 schema、文本 golden 和 digest；pcapng adapter 后续增强。 |
| `docs/lockwire-plan.md` | §13.4 | `Recording(SimMedium)` 产出 trace，`Replay(trace)` 再跑 digest 一致。 | 部分采纳 | 当前 core/sim 还没有 trace-aware medium 装饰器接口，本轮先以 `TxEvent` / `RxEvent` 到 `TraceEvent` 的记录回放闭环证明 digest 一致。 |
| `docs/lockwire-plan.md` | §14.2、§14.3 | `lockwire/trace` 交付 Recording/Replay/digest，`lockwire/observe` 交付 Probe 最小 hook；M3 判据是录制到回放 digest 一致，probe 可写 timeline event。 | 采纳 | 这是本轮 public API 和测试边界。 |
| `docs/lockwire-plan.md` | §16.2 | MVP 先稳定 digest schema，pcapng adapter 做 M4/M5 亮点。 | 采纳 | 避免在 M3 引入 pcapng parser/writer 和外部工具链依赖。 |
| `lockwire/core/core.mbt` | `VTime`、`BackendProfile`、`TxEvent`、`RxEvent`、`SimDigest` | 已有类型化虚拟时间、后端 profile、发送/接收事件和 deterministic digest。 | 采纳 | `trace` 只依赖 `core`，复用这些类型，避免重复定义时间、后端和摘要。 |
| `lockwire/trace/trace.mbt` | 当前占位 | 仅有 `package_id()`。 | 替换 | M3 需要真实 `TraceEvent`、`TraceLog`、`Recording`、`Replay` API。 |
| `lockwire/observe/observe.mbt` | 当前占位 | 仅有 `package_id()`。 | 替换 | M3 需要最小 sink/probe hook。 |
| 本地参考仓库 | `References/MoonECAT/hal/mock/event.mbt`、`recording_nic.mbt`、`replay_nic.mbt`、`replay_test.mbt` | `NicEventLog` 是有序事件数组；`RecordingNic` 包装真实操作并追加事件；`ReplayNic` 用游标消费日志并检测 mismatch/exhausted；测试验证录制后回放结果一致。 | 采纳结构 | Lockwire 先采用 `TraceLog` + mutable cursor 的轻量 replay，而不是提前绑定 NIC 或协议语义。 |
| 本地参考仓库 | `References/MoonECAT/hal/mock/event_persistence.mbt` | NDJSON 文本导出/import 使用稳定字段名，方便回归脚本处理。 | 部分采纳 | M3 先提供稳定 `to_golden_text()`，不做 parser；后续需要文件持久化时再扩展。 |
| 本地参考仓库 | `References/MoonECAT/runtime/monitor.mbt`、`verdict.mbt` | Monitor/Verdict 给出协议/运行时语义判定。 | 拒绝进入 M3 | Lockwire `observe` 只采事实；协议 verdict 留给后续 contract/protocol 层。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 轨迹事件 | `TraceEvent` 公开 schema 字段，`TraceDirection` 表示 tx/rx/fault/tick/charge/process/resource/probe/meta。 | `TraceEvent::make(...)`、`tx_event_to_trace(...)`、`rx_event_to_trace(...)`。 | 字段直接对应 §8.3，同时可从 `core` 现有事件转换。 |
| 录制容器 | `TraceLog` 保存有序 `TraceEvent`，`Recording` 负责 append。 | `TraceLog::new()`、`append`、`digest(seed~)`、`to_golden_text()`、`Recording::record(...)`。 | 与 MoonECAT 的 `NicEventLog` 结构一致，MVP 足够简单。 |
| 回放游标 | `Replay` 持有 `TraceLog` 和 cursor，提供 `next`、`peek`、`remaining`、`is_exhausted`。 | `Replay::from_log(log)`。 | 明确 replay 只是消费已记录事实，不创造新事件。 |
| 摘要 | 复用 `@core.SimDigest`，混入事件 id、父 id、时间、domain、方向、seed、rng step、payload digest 与 backend。 | `TraceLog::digest(seed~)`、`recording.digest(seed~)`、`replay.digest(seed~)`。 | 与 M1/M2 digest 形态保持一致，方便后续 native/wasm/replay 差分。 |
| golden trace | 稳定文本行输出。 | `TraceLog::to_golden_text()`。 | 先服务 CI snapshot 和人工 diff；pcapng/NDJSON parser 后续增强。 |
| Probe hook | `observe` 定义 `TraceSink`、`MetricSink`、`Probe`，并给出 `TimelineProbe`。 | `TimelineProbe::new()`、`on_trace`、`write`、`events`。 | 满足“probe 可写 timeline event”，且不让 trace 反向依赖 observe。 |

## 风险与开放问题
- `TraceEvent` 当前使用 `Int64` 表示 `raw_ns` 和 `VTime.ns()`，尚未支持 `i128`；clock-layer 的多时钟域归一化留给 `P0-CLOCK-KERNEL` 和后续 trace schema 扩展。
- M3 不实现 pcapng writer/parser，也不声称 Wireshark/tshark 可解析。
- M3 不实现 real NIC recording，也不声称真实 I/O 可回放；仅提供 simulation/offline trace 事件闭环。
- `payload_digest` 本轮是稳定占位摘要，不是加密哈希或零拷贝 FrameRef 指纹。
- `Recording(SimMedium)` 装饰器需要 core/sim 接口继续演进；本轮先通过 `TxEvent` / `RxEvent` 显式转换证明 schema 和 digest。

## 实现目标
- `lockwire/trace/moon.pkg`：引入 `mokomoking2501/lockwire/core`。
- `lockwire/trace/trace.mbt`：实现 `TraceDirection`、`TraceEvent`、`TraceLog`、`Recording`、`Replay`、digest、golden text 和 tx/rx 转换 helper。
- `lockwire/trace/trace_test.mbt`：覆盖录制到回放 digest 一致、golden text 稳定、payload digest 占位和 replay cursor 行为。
- `lockwire/observe/moon.pkg`：引入 `mokomoking2501/lockwire/core` 与 `mokomoking2501/lockwire/trace`。
- `lockwire/observe/observe.mbt`：实现 `TraceSink`、`MetricSink`、`Probe`、`TimelineProbe`。
- `lockwire/observe/observe_test.mbt`：覆盖 probe 写入 timeline event 和 metric。
- `lockwire/Lockwire.mbt`：按需 re-export trace/observe 公共 API。
- `lockwire/*/pkg.generated.mbti`：通过 `moon info` 刷新 public API 证据。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-06-26：observe hook、trace schema、M3/S3 验收、MVP 不做 pcapng 的边界。
- `lockwire/core/core.mbt`，访问日期 2026-06-26：`VTime`、`BackendProfile`、`TxEvent`、`RxEvent`、`SimDigest` 复用边界。
- `lockwire/trace/trace.mbt`，访问日期 2026-06-26：当前占位实现。
- `lockwire/observe/observe.mbt`，访问日期 2026-06-26：当前占位实现。
- `References/MoonECAT`，URL `https://github.com/Afate2023/MoonECAT`，commit `9054b8a3d4595a4e9c0305fce8faf7029c4d8751`，访问日期 2026-06-26：已检查 `hal/mock/event.mbt`、`hal/mock/recording_nic.mbt`、`hal/mock/replay_nic.mbt`、`hal/mock/event_persistence.mbt`、`hal/mock/replay_test.mbt`、`runtime/monitor.mbt`、`runtime/verdict.mbt`。
