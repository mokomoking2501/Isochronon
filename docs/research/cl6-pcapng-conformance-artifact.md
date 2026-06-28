# CL6 PCAPNG Conformance Artifact 研究

## 范围
- 任务：为闭环 trace 增加可交换 artifact 层，先稳定 pcapng/sidecar 或等价导出入口，使后续 real/replay/oracle 能消费同一证据。
- 运行阶段：offline/synthetic trace artifact + replay import + conformance summary；不进入真实 `pcapng` writer/reader、Wireshark/tshark 解析、真实设备或 native live I/O。
- 证据类别：本地 `lockwire/trace`、CL5 `cia402_scenario_loop`、CL3 `ObserverBackend`、设计文档。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| CL6 backlog | `TASKS.md` `CL6-PCAPNG-CONFORMANCE-ARTIFACT` | 要求闭环场景可导出 trace artifact 和 conformance summary，导入后 replay digest 不变；若首轮不实现完整 `pcapng`，需保留兼容路线和 TODO blocker。 | 采纳 | 定义本轮最小完成边界。 |
| 架构决策 | `docs/Isochronon-architecture.md` §5.7 | 长期主格式定为 `pcapng`，自定义块或 sidecar 保存 VTime、clock domain 等数据，目标是让 Wireshark/tshark 成为外部 decode oracle。 | 部分采纳 | 本轮不实现二进制 `pcapng`，但 artifact sidecar 明确 `pcapng` 兼容路线与 blocker。 |
| Lockwire 计划 | `docs/lockwire-plan.md` §8.1-§8.3、§13.4、§14.2 | trace 是仿真 truth、回放 input、真机取证 artifact、差分 oracle input 和 CI golden output；MVP 可先有自有 trace，`pcapng` adapter 作为后续增强。 | 采纳 | 当前最安全路径是稳定自有 `isotrace-text-v1` 和 sidecar，再把 `pcapng` writer/reader 后置。 |
| M3 trace/replay | `lockwire/trace/trace.mbt`、`docs/research/m3-trace-replay.md` | 已有 `TraceLog`、`Recording`、`Replay`、`digest`、`portable_digest`、`to_golden_text()`；M3 明确不声称 `pcapng` 可解析。 | 采纳 | CL6 应复用 golden line schema，补齐 artifact metadata 与 import parser，不另起二进制格式。 |
| CL5 scenario report | `fieldbus_core/cia402_scenario_loop/scenario_loop.mbt`、`docs/research/cl5-cia402-scenario-loop.md` | `Cia402ScenarioReport` 已包含 seed/backend/variant、trace、recording/replay/portable digest、fault report 和 combined `ConformanceReport`。 | 采纳 | 可在 profile 层包装 `TraceArtifact` 与 conformance summary，避免 `lockwire/trace` 依赖协议包。 |
| CL3 ObserverBackend | `concord/protocol_ast/protocol_ast.mbt` | `ObserverBackend::check_trace` 组合 ObjectMonitor 与 ProtocolMonitor，输出 `ConformanceReport` 与 `first_failure`。 | 采纳 | conformance summary 应只消费 report 字段，不把协议判定逻辑下沉到 Lockwire。 |
| MoonBit IDE | `moon ide outline lockwire/trace`、`moon ide outline concord/protocol_ast` | 当前工作区索引报 `Yojson.Json_error("Unexpected end of input")` 或 JSON 字段错误；`fieldbus_core/cia402_scenario_loop` outline 暂时报找不到包。 | 拒绝作为主要证据 | 已改用源码、`moon.pkg`、`pkg.generated.mbti` 审计，避免被 IDE 索引问题阻断。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 通用 trace artifact | `TraceArtifact` + `TraceArtifactSidecar`，格式为 `IsoTraceTextV1`。 | `TraceLog::to_artifact(seed~)`、`TraceArtifact::from_log(log, seed~)`、`TraceArtifact::import_log()`、`TraceArtifact::to_text()`。 | 保持 `lockwire/trace` 协议无关，artifact 可被 replay/oracle/CI 复用。 |
| 导入校验 | 从 artifact 内的 stable trace text 解析回 `TraceLog`，再用 `Replay::from_log(imported).digest(seed~)` 校验。 | `parse_trace_artifact_text(text)`、`parse_trace_log_text(text)`。 | 直接满足导入后 replay digest 不变，且不需要外部文件或 `pcapng` parser。 |
| sidecar 边界 | sidecar 记录 schema、`pcapng` 路线、blocker、event_count、digest、portable_digest、clock domains、backend labels。 | `TraceArtifactSidecar` public fields。 | 先把 `pcapng` 与 sidecar 的职责讲清，后续二进制 writer 可沿用同一 metadata。 |
| CiA 402 汇总 | `Cia402ConformanceArtifact` 包含 scenario report、trace artifact 和 summary text。 | `Cia402ScenarioReport::to_conformance_artifact()`、`run_cia402_conformance_artifact(...)`。 | profile/conformance 语义留在 `fieldbus_core`，Lockwire 不依赖 Concord。 |
| public API 证据 | 更新 `pkg.generated.mbti`。 | `moon info lockwire\trace`、`moon info fieldbus_core\cia402_scenario_loop`。 | artifact 是公开调用面，必须审计 `.mbti` diff。 |

## 风险与开放问题
- 本轮 artifact 格式是 `isotrace-text-v1`，不是可被 Wireshark/tshark 解析的 `pcapng`；`TraceArtifactSidecar.pcapng_blocker` 保留完整 TODO blocker。
- `TraceEvent` 仍使用现有 `Int64` / `Int` 解析边界，尚未升级到文档中理想的 `i128` timestamp。
- `TraceArtifact::to_text()` 是稳定人工/CI 文本，不是高性能热路径格式；real backend 热路径应后续引入 native-gated `pcapng` writer。
- `ConformanceReport` 的语义仍由 `concord/protocol_ast` 提供；Lockwire artifact 只保存事实与摘要，不证明协议全集。

## 实现目标
- `lockwire/trace/moon.pkg`：引入 `moonbitlang/core/string` 用于 artifact parser。
- `lockwire/trace/artifact.mbt`：实现 `TraceArtifactFormat`、`TraceArtifactSidecar`、`TraceArtifact`、parser、sidecar metadata 和 import。
- `lockwire/trace/trace_test.mbt`：覆盖 export/import/replay digest、文本 artifact parser、bad artifact 负例。
- `lockwire/Lockwire.mbt`：re-export trace artifact API。
- `fieldbus_core/cia402_scenario_loop/scenario_loop.mbt`：实现 CiA 402 conformance artifact wrapper 与 summary。
- `fieldbus_core/cia402_scenario_loop/cia402_scenario_loop_test.mbt`：覆盖 nominal artifact 导出、导入 replay digest、summary 和负例 failure 摘要。
- `fieldbus_core/FieldbusCore.mbt`：re-export profile 层 artifact API。
- `TASKS.md`：通过 audit/validation 后归档 CL6，保留 `pcapng` blocker 和后续任务边界。

## 来源
- `TASKS.md`，访问日期 2026-06-28：CL6 验收与 blocker 要求。
- `docs/Isochronon-architecture.md` §5.7，访问日期 2026-06-28：`pcapng` 长期主格式与 sidecar 决策。
- `docs/lockwire-plan.md` §8.1-§8.3、§13.4、§14.2，访问日期 2026-06-28：trace artifact、record/replay 和 MVP `pcapng` 边界。
- `lockwire/trace/trace.mbt` 与 `lockwire/trace/pkg.generated.mbti`，访问日期 2026-06-28：现有 `TraceLog`、`Replay`、digest 与 public API。
- `fieldbus_core/cia402_scenario_loop/scenario_loop.mbt` 与 `pkg.generated.mbti`，访问日期 2026-06-28：CL5 scenario report 与 digest/conformance 字段。
- `concord/protocol_ast/protocol_ast.mbt`，访问日期 2026-06-28：`ObserverBackend` 与 `ConformanceReport` 组合报告。
