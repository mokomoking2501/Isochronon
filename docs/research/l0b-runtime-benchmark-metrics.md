# L0B-RUNTIME-BENCHMARK-METRICS 运行基准报告研究

## 范围
- 任务：为 Lockwire 本地 run/test 增加 benchmark/report 模型，覆盖 events/s、trace throughput、alloc/event、copy/frame 等字段与 target 支持状态。
- 运行阶段：offline/static + deterministic simulation/replay。
- 证据类别：本地源码、本地计划文档、本地测试。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire 计划 | `docs/lockwire-plan.md` §11.2、§13.1、§15 L0 | R12 要求 events/s、alloc/event、copy/frame、trace throughput、native/wasm digest 一致性等基准；S0 要求基准入库。 | 采纳 | 本任务的验收边界。 |
| P2P simulation | `lockwire/sim/sim.mbt` | `SimRun` 已包含 `BenchmarkSample`，记录 `events_per_run`、`nominal_events_per_second`、`copies_per_frame`，但没有统一 report、status 或 target 可比对字段。 | 采纳并收敛 | 保留兼容字段，把统一 report 放到 `lockwire/trace`，避免每个 medium 自造文本。 |
| Trace/replay | `lockwire/trace/trace.mbt` | `TraceLog` 已提供 `digest`、`portable_digest`、`to_golden_text` 和 artifact 导出；portable digest 已用于 native/wasm backend-neutral 比对。 | 采纳 | benchmark report 应复用 portable digest，并避免 backend label 影响 native/wasm 可比字段。 |
| Wasm diff | `lockwire/wasm/wasm.mbt` | `p2p_native_wasm_match()` 已证明 P2P portable digest 在 native/wasm profile 下相同。 | 采纳 | 在同一边界上补 `p2p_native_wasm_benchmark_match()`。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 指标状态 | `BenchmarkMetricStatus::{Measured, Estimated, Unsupported, Missing}` | `lockwire/trace` | 明确区分可测、估计、缺运行时计数器和未采集字段，避免把缺测量伪装成性能。 |
| 基准项 | `BenchmarkMetric` | `RuntimeBenchmarkReport.metrics` | 每个字段携带 name/status/value/unit/note，便于后续工程 report 和 CLI 输出。 |
| 统一报告 | `RuntimeBenchmarkReport` | `TraceLog::benchmark_report`、`SimRun::benchmark_report`、`p2p_benchmark_report` | 报告携带 scenario、seed、backend、portable digest、metrics 和 no-live/no-hard-realtime 边界。 |
| native/wasm 可比对 | portable trace size | `p2p_native_wasm_benchmark_match` | `to_golden_text()` 含 backend label，不能直接作为可比 byte size；benchmark 使用排除 backend label 的 portable text size。 |

## 风险与开放问题
- 当前 `events/s`、`trace-throughput`、`alloc/event` 显式为 `Unsupported`，因为本地 deterministic run 没有 wall-clock timer 或 runtime allocation counter；后续如果接入真实计时器，应在 native-real profile 单独标记为 measured。
- `copy/frame` 目前来自 medium fixture 声明，P2P 为 0；后续 FramePool/raw adapter 或 Fabric queue 需要按各自 copy path 补实际口径。
- 本轮不引入 CLI 命令，避免把 benchmark 文本提前固化为外部命令 surface；工程 E3/E4 可直接消费 report 类型。

## 实现目标
- `lockwire/trace/trace.mbt`：新增 `BenchmarkMetricStatus`、`BenchmarkMetric`、`RuntimeBenchmarkReport` 与 `TraceLog::benchmark_report`。
- `lockwire/sim/sim.mbt`：新增 P2P `SimRun::to_trace_log`、`SimRun::benchmark_report`、`p2p_benchmark_report`。
- `lockwire/wasm/wasm.mbt`：新增 `p2p_native_wasm_benchmark_match` 与 `p2p_benchmark_line`。
- `lockwire/Lockwire.mbt`：re-export benchmark report 类型与 P2P helpers。
- tests/README/TASKS：覆盖 unsupported 字段、native/wasm 可比对、no-live/no-hard-realtime 边界和归档证据。

## 来源
- `TASKS.md`，访问日期 2026-07-01：`L0B-RUNTIME-BENCHMARK-METRICS` 验收要求。
- `docs/lockwire-plan.md`，访问日期 2026-07-01：§11.2 native/wasm 差分、§13.1 S0、§15 L0。
- `lockwire/sim/sim.mbt`，访问日期 2026-07-01：现有 `BenchmarkSample` 与 P2P fixture。
- `lockwire/trace/trace.mbt`，访问日期 2026-07-01：现有 `TraceLog`、digest、portable digest、golden text。
- `lockwire/wasm/wasm.mbt`，访问日期 2026-07-01：现有 native/wasm portable digest helper。
