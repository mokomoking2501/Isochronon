# MC1E Isochronon MoonECAT 只读消费研究

## 范围
- 任务：`MC1E-ISOCHRONON-MOONECAT-READONLY-CONSUMER`
- 运行阶段：Isochronon 父仓库 offline / simulation / replay adapter
- 证据类别：本地

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| MC1 总路线 | `docs/research/mc1-moonecat-medium-sixpack-feasibility.md` MC1E | MC1A-D 先让 MoonECAT 自身产出六件套 evidence；MC1E 才在父仓库只读消费 artifact 并映射到 `TraceLog`、Object/Protocol monitor 输入。 | 采纳 | 明确本轮只能做 adapter，不改变 MoonECAT schema 方向。 |
| MC1D artifact | `MoonECAT/runtime/medium_envelope_oracle_evidence/pkg.generated.mbti` | 已公开 `RuntimeEnvelopeOracleEvidenceReport`、`RuntimeEnvelopeEvidence`、`OracleArtifactEvidence`，并能生成 `RuntimeEnvelope` / `OracleArtifact` sections。 | 采纳 | MC1E 必须消费这个稳定 artifact，验证父仓库可读取包络和 oracle 证据。 |
| MC1A schema / slot | `MoonECAT/runtime/medium_evidence/pkg.generated.mbti`、`MoonECAT/runtime/medium_evidence_smoke/smoke.mbt` | `MediumEvidenceReport` 覆盖六个 `MediumEvidenceStage`，smoke 包通过 virtual slot + `overrides` 选择 simulation provider。 | 采纳 | 父仓库 adapter 应沿用 slot/provider 调用链，不直接 import `implement` provider 包。 |
| CL4 adapter 先例 | `fieldbus_core/moonecat_cia402_adapter/adapter.mbt` | 父仓库 adapter 不改 MoonECAT，生成 `TraceLog`、对象契约、协议和 `ObserverBackend` report。 | 部分采纳 | 采纳包边界和 monitor facade 形状；拒绝复用 CiA402 语义，因为 MC1E 验证的是六件套 evidence 消费链。 |
| TraceLog | `lockwire/trace/trace.mbt` | `TraceLog` 记录 `TraceEvent`，可生成 digest/golden text，并被 ObjectMonitor/ProtocolMonitor 消费。 | 采纳 | 每个 `MediumEvidenceSection` 可映射为一条 deterministic evidence event。 |
| ObjectMonitor / ProtocolMonitor | `isocontract/contract.mbt`、`concord/protocol_ast/protocol_ast.mbt` | ObjectMonitor 通过 binding label/direction 匹配事件；ProtocolMonitor 按角色投影和消息顺序匹配 `TraceLog`。 | 采纳 | 可把六件套 stages 定义成只读 evidence objects 和 provider->adapter 的接收序列。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| adapter 包边界 | `mokomoking2501/fieldbus_core/moonecat_medium_evidence_adapter` + `mokomoking2501/fieldbus_core/moonecat_medium_evidence_adapter_smoke` | 核心 adapter 只接收 `MediumEvidenceReport` 并直接读取 MC1D evidence package；smoke 包依赖 `medium_evidence_slot` 并声明 provider `overrides`；两者都不从 `mokomoking2501/fieldbus_core` 根包 re-export | 保持 MoonECAT 只产出原始 evidence，父仓库只读消费并归一到 Isochronon 监控输入；避免 virtual slot provider 选择泄漏到 adapter 核心或 `fieldbus_core` 根 API。 |
| evidence trace | `moonecat_medium_evidence_trace(report)` | `MediumEvidenceReport` -> `@trace.TraceLog` | 每个 section 变成一条 `Rx` evidence event，label 使用 `medium_evidence_stage_label`，medium_id 固定为 `moonecat.medium.evidence`。 |
| object monitor 输入 | `moonecat_medium_evidence_contracts()` | 六个 stage object + `TraceLabel` binding | 不把 MoonECAT schema 改写为 `isocontract`，只在消费侧提供 monitor 输入。 |
| protocol monitor 输入 | `moonecat_medium_evidence_protocol()` | provider -> adapter 的六阶段接收序列 | 验证 section 顺序和 label 可被 Concord monitor 消费，但不声称 EtherCAT live protocol conformance。 |
| 汇总报告 | `MoonEcatMediumEvidenceAdapterReport` | section count、sixpack、live flag、trace digest、monitor verdict、MC1D artifact refs | 作为 MC1E 的测试和 `.mbti` 审计面，避免暴露不必要的桥接层状态。 |

## 风险与开放问题
- 本轮会 import MoonECAT 本地 workspace member，因此父仓库验证依赖 `MoonECAT/` 本地资产存在；但不会把 `MoonECAT/` 内容加入父仓库提交。
- `overrides` 只用于选择 MoonECAT simulation provider；这仍是 offline/mock/replay 证据，不是真实 NIC、WKC/DC live、pcap/tshark 或认证证据。
- Object/Protocol monitor report 只验证 evidence section 可消费和顺序稳定，不等价于 CiA402、ESM、CoE 或 EtherCAT frame 级 conformance。

## 实施记录
- 新增 `fieldbus_core/moonecat_medium_evidence_adapter` 核心包，接收调用方提供的 `MediumEvidenceReport`，并直接读取 `runtime_envelope_oracle_evidence_report()`；核心包不 import `medium_evidence_slot`。
- 新增 `fieldbus_core/moonecat_medium_evidence_adapter_smoke`，作为 provider-selected 入口，通过 `medium_evidence_slot` + package-local `overrides` 读取 MoonECAT simulation provider 后调用核心 adapter。
- `moonecat_medium_evidence_trace(report)` 将六个 `MediumEvidenceSection` 映射为 `TraceLog` 的 `Rx` evidence events：`medium.transport`、`node.model`、`object.binding`、`runtime.envelope`、`oracle.artifact`、`profile.protocol`。
- `moonecat_medium_evidence_contracts()` 和 `moonecat_medium_evidence_protocol()` 在父仓库消费侧生成只读 evidence object contracts 与 provider -> adapter 的六阶段接收协议。
- `MoonEcatMediumEvidenceAdapterReport` 汇总 section count、sixpack coverage、live flag、TraceLog portable digest、Object/Protocol monitor verdict、MC1D artifact refs。
- 首次尝试从 `mokomoking2501/fieldbus_core` 根包 re-export 直接持有 slot 的 adapter 会让根包测试也要求 virtual slot override；已改为核心 adapter + smoke 入口拆分，并撤回 root re-export。

## 实现目标
- `fieldbus_core/moonecat_medium_evidence_adapter/moon.pkg`：新增核心 adapter 依赖，不声明 provider `overrides`。
- `fieldbus_core/moonecat_medium_evidence_adapter/adapter.mbt`：实现 `MediumEvidenceReport` -> `TraceLog`、Object/Protocol monitor 输入和 MC1E 汇总报告。
- `fieldbus_core/moonecat_medium_evidence_adapter/moonecat_medium_evidence_adapter_test.mbt`：覆盖 report 消费、MC1D artifact refs、TraceLog labels、ObjectMonitor/ProtocolMonitor/ObserverBackend 通过。
- `fieldbus_core/moonecat_medium_evidence_adapter_smoke/`：通过 provider `overrides` 验证 MoonECAT simulation provider -> core adapter 调用链。
- `fieldbus_core/moon.mod`：声明本地 `mokomoking2501/MoonECAT` module 依赖；adapter 不从 `fieldbus_core/FieldbusCore.mbt` 根包 re-export，调用方直接 import `mokomoking2501/fieldbus_core/moonecat_medium_evidence_adapter`。
- `TASKS.md`：MC1E 完成后归档，并保留 MC1F live gate blocker。

## 验证
- `moon check fieldbus_core\moonecat_medium_evidence_adapter fieldbus_core\moonecat_medium_evidence_adapter_smoke --target all`
- `moon check fieldbus_core --target all`
- `moon test fieldbus_core\moonecat_medium_evidence_adapter fieldbus_core\moonecat_medium_evidence_adapter_smoke --target wasm-gc`
- `moon test fieldbus_core --target wasm-gc`
- `cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test fieldbus_core\moonecat_medium_evidence_adapter fieldbus_core\moonecat_medium_evidence_adapter_smoke --target native'`
- `cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test fieldbus_core --target native'`
- `moon info fieldbus_core\moonecat_medium_evidence_adapter fieldbus_core\moonecat_medium_evidence_adapter_smoke fieldbus_core`
- `moon fmt --check fieldbus_core\moonecat_medium_evidence_adapter fieldbus_core\moonecat_medium_evidence_adapter_smoke fieldbus_core`
- `git diff --check`

## Audit
- audit/review PASS：MC1E 只读消费 MoonECAT artifact；MoonECAT 源码和 schema 未修改；核心 adapter 不 import virtual slot，provider selection 只在 smoke 包；`fieldbus_core` 根包未 re-export 避免 provider 选择泄漏；public API 变化集中在新 adapter/smoke `pkg.generated.mbti` 和 `fieldbus_core/moon.mod` 依赖；未声称真实 NIC、WKC/DC live、pcap/tshark、认证或发布。

## 来源
- `TASKS.md`，访问日期 2026-06-29：MC1E 验收条件和 MC1F blocker。
- `docs/research/mc1-moonecat-medium-sixpack-feasibility.md`，访问日期 2026-06-29：MC1A-F 分阶段边界。
- `docs/research/mc1d-moonecat-envelope-oracle-artifact.md`，访问日期 2026-06-29：MC1D 包络与 oracle artifact 口径。
- `MoonECAT/runtime/medium_evidence/pkg.generated.mbti`，访问日期 2026-06-29：`MediumEvidenceReport`、`MediumEvidenceSection`、stage/boundary public API。
- `MoonECAT/runtime/medium_envelope_oracle_evidence/pkg.generated.mbti`，访问日期 2026-06-29：MC1D report 和 artifact public API。
- `fieldbus_core/moonecat_cia402_adapter/adapter.mbt`，访问日期 2026-06-29：父仓库只读 adapter 先例。
- `lockwire/trace/trace.mbt`、`isocontract/contract.mbt`、`concord/protocol_ast/protocol_ast.mbt`，访问日期 2026-06-29：`TraceLog`、ObjectMonitor、ProtocolMonitor 输入形状。
