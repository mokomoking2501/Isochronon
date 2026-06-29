# MC1D MoonECAT 包络与 oracle artifact 研究

## 范围
- 任务：`MC1D-MOONECAT-ENVELOPE-ORACLE-ARTIFACT`
- 运行阶段：MoonECAT 分支内的 simulation / replay / offline evidence
- 证据类别：本地

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| MC1 六件套路线 | `docs/research/mc1-moonecat-medium-sixpack-feasibility.md` MC1D | MC1D 要验证 record/replay 同源、runtime metrics 与 diagnostic/report 对齐，且不声称 live NIC、pcap/tshark 或认证。 | 采纳 | 定义本轮验收边界。 |
| evidence schema | `MoonECAT/runtime/medium_evidence/medium_evidence.mbt` | 已有 `RuntimeEnvelope` 与 `OracleArtifact` stage、`Replay` boundary 和 `artifact_ref` 字段。 | 采纳 | MC1D 应挂回已有六件套 schema，不另起顶层 schema。 |
| simulation provider | `MoonECAT/runtime/medium_evidence_simulation_provider/provider.mbt` | 当前 `RuntimeEnvelope`/`OracleArtifact` section 仍是静态描述，只提到 `RunReport`、`Telemetry`、`NicEventLog`。 | 替换 | 需要接入真实 evidence report，避免只靠描述文本证明可行性。 |
| runtime envelope | `MoonECAT/runtime/run.mbt`、`runtime/scheduler.mbt`、`runtime/diagnosis.mbt` | `RunReport` 持有 `cycles_requested/cycles_ok/cycle_period_ns/output_period_ns/Telemetry/final_phase/fault`；`diagnostic_surface_from_run` 会把 telemetry 和 fault 转为 `DiagnosticSurface`。 | 采纳 | MC1D 的包络证据应从 `RunReport -> DiagnosticSurface` 抽取。 |
| replay artifact | `MoonECAT/hal/mock/event.mbt`、`event_persistence.mbt`、`recording_nic.mbt`、`replay_nic.mbt` | `NicEventLog` 保存有序 `NicEvent`；`to_ndjson_with_header`/`from_ndjson` 支持 NDJSON roundtrip；`ReplayNic` 用 cursor 消费同一事件序列。 | 采纳 | MC1D 的 oracle 证据应验证 NDJSON roundtrip 与 `ReplayNic` 可消费到 exhaustion。 |
| 现有 replay 测试 | `MoonECAT/hal/mock/replay_test.mbt`、`scenario_test.mbt` | 已覆盖 `count_slaves` Recording -> Replay、NDJSON roundtrip、ReplayNic mismatch/exhausted。 | 采纳结构 | 新 evidence 测试不复制所有 HAL 场景，只验证 MC1D evidence 抽取和六件套挂接。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| runtime envelope | `RuntimeEnvelopeEvidence` | `runtime_envelope_evidence_from_run(report)` | 以 MoonECAT 原生 `RunReport` 为输入，记录 cycle、telemetry、diagnostic issue 和 overall level。 |
| oracle artifact | `OracleArtifactEvidence` | `oracle_artifact_evidence_from_log(log, slave_count?, fingerprint?)` | 以 `NicEventLog` 为输入，记录 NDJSON header、roundtrip、ReplayNic exhaustion 和 event count。 |
| 聚合报告 | `RuntimeEnvelopeOracleEvidenceReport` | `runtime_envelope_oracle_evidence_report()` | 为 provider/smoke 提供一个稳定可测试的离线 evidence report。 |
| 六件套回填 | `to_runtime_envelope_section()`、`to_oracle_artifact_section()` | `medium_evidence_simulation_provider` | 保持 MC1A schema 为唯一六件套出口，MC1D 只提供真实 section 内容。 |

## 风险与开放问题
- 空拓扑 runtime run 只能证明 `RunReport`/`Telemetry`/`DiagnosticSurface` 映射链路，不证明真实从站 PDO、WKC 或 DC 行为。
- `NicEventLog` NDJSON 是 MoonECAT 自有事件流；pcapng/Wireshark/tshark 仍是外部 gate，不进入 MoonECAT 必需依赖。
- MC1E 之前不把 evidence 转成 Isochronon `TraceLog`、ObjectMonitor 或 Concord verdict。

## 实施记录
- MoonECAT 分支 `isochronon-medium-sixpack` 新增 `runtime/medium_envelope_oracle_evidence`，公开 `RuntimeEnvelopeEvidence`、`OracleArtifactEvidence`、`RuntimeEnvelopeOracleEvidenceReport`。
- `runtime_envelope_evidence_from_run(report)` 从 `RunReport` 与 `diagnostic_surface_from_run(report)` 抽取 cycle、telemetry、fault label、diagnostic issue count 与 overall level，并检查 runtime metrics 与 diagnostic surface 同源。
- `oracle_artifact_evidence_from_log(log, ...)` 从 `NicEventLog::to_ndjson_with_header` 导出 NDJSON，使用 `NicEventLog::from_ndjson` 回读，并用 `ReplayNic` 消费 `Sent/Received/RecvTimeout/RecvFailed/LinkDown/SendFailed` 到 exhaustion。
- `runtime_envelope_oracle_evidence_report()` 以空拓扑 runtime run 验证 envelope 映射，以 `RecordingNic -> count_slaves -> ReplayNic` 验证 record/replay 同源，再产出 `VerificationReport` markdown/json。
- `medium_evidence_simulation_provider` 的 `RuntimeEnvelope` 与 `OracleArtifact` sections 已改为来自 MC1D report；`medium_evidence_smoke` 增加 artifact_ref、oracle boundary 与 MC1D report 覆盖断言。

## 实现目标
- `MoonECAT/runtime/medium_envelope_oracle_evidence/`：新增 MC1D evidence package。
- `MoonECAT/runtime/medium_evidence_simulation_provider/provider.mbt`：使用 MC1D report 生成 `RuntimeEnvelope` 与 `OracleArtifact` sections。
- `MoonECAT/runtime/medium_evidence_smoke/`：补充 provider 输出中 MC1D artifact/evidence 的 smoke 覆盖。
- `TASKS.md`：归档 MC1D 或记录剩余 blocker，并保留验证命令。

## 验证
- `moon check runtime\medium_envelope_oracle_evidence runtime\medium_evidence_simulation_provider runtime\medium_evidence_smoke runtime\medium_evidence_smoke_cmd --target all`
- `moon test runtime\medium_envelope_oracle_evidence runtime\medium_evidence_smoke --target wasm-gc`
- `cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test runtime\medium_envelope_oracle_evidence runtime\medium_evidence_smoke --target native'`
- `cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon run runtime\medium_evidence_smoke_cmd --target native'`
- `moon info runtime\medium_envelope_oracle_evidence runtime\medium_evidence_smoke`
- `moon check runtime --target all`
- `moon fmt --check runtime\medium_envelope_oracle_evidence runtime\medium_evidence_simulation_provider runtime\medium_evidence_smoke`
- `git -C MoonECAT diff --check`

## Audit
- audit/review PASS：任务适配 MC1D；没有引入 Isochronon 反向依赖；public API 变化已由 generated `.mbti` 审计；测试覆盖 runtime envelope、NDJSON roundtrip、ReplayNic exhaustion、provider virtual slot smoke；未声称 live NIC、实机 WKC/DC、pcap/tshark、认证或发布。

## 来源
- `TASKS.md`，访问日期 2026-06-29：MC1D 当前验收条件和 MC1E/MC1F 顺序。
- `docs/research/mc1-moonecat-medium-sixpack-feasibility.md`，访问日期 2026-06-29：MC1D 六件套边界。
- `MoonECAT/runtime/run.mbt`、`runtime/scheduler.mbt`、`runtime/diagnosis.mbt`，访问日期 2026-06-29：`RunReport`、`Telemetry`、`DiagnosticSurface`。
- `MoonECAT/hal/mock/event.mbt`、`event_persistence.mbt`、`recording_nic.mbt`、`replay_nic.mbt`，访问日期 2026-06-29：record/replay 与 NDJSON artifact。
