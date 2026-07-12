# MC1A-MOONECAT-EVIDENCE-SCHEMA MoonECAT 证据 schema 研究

## 范围

- 任务：在 `MoonECAT/` 分支 `isochronon-medium-sixpack` 内定义 Medium 六件套 evidence/report schema，并验证 K2 形状的 provider implementation、companion vocabulary、entry `overrides` 调用链。
- 运行阶段：offline/static/smoke、simulation/replay feasibility；本轮不进入真实 NIC、实机 WKC/DC、pcap/tshark、认证或发布。
- 证据类别：本地源码、本地 `pkg.generated.mbti`、本地 MoonBit 工具链验证、架构文档。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| MC1 总研究 | `docs/research/mc1-moonecat-medium-sixpack-feasibility.md` | 已裁定 MoonECAT 应先产出自身 EtherCAT/profile 原始证据，Isochronon 后续只读消费。 | 采纳 | MC1A 的 schema 不 import `concord`、`isocontract`、`fieldbus_core`，只定义 MoonECAT 内部 evidence 面。 |
| K2 调用链 | `docs/research/k2-plugin-call-chain-smoke.md`、`lockwire/plugin_*` | 已验证 virtual slot、`implement` provider、companion `extenum` vocabulary、entry `overrides` 的最小调用链。 | 采纳 | MC1A 按同形状拆为 schema 包、virtual slot、simulation provider、companion vocab、smoke consumer。 |
| MoonECAT runtime | `MoonECAT/runtime/run.mbt`、`scheduler.mbt`、`diagnosis.mbt`、`verification_report.mbt` | 已有 `RunReport`、`Telemetry`、`DiagnosticSurface`、`VerificationReport`、monitor/verdict。 | 采纳 | 这些是 runtime envelope、diagnostic source 和后续 MC1D artifact 对齐的本地事实来源。 |
| MoonECAT simulation | `MoonECAT/runtime/simulation/timebase.mbt`、`task_partition.mbt` | 已有 virtual timebase、cycle timing、process image slicing、multi-rate scheduling。 | 采纳 | MC1A provider 可用 simulation helper 证明 schema 能承载 mock/replay timing evidence。 |
| MoonECAT mock HAL | `MoonECAT/hal/mock/event.mbt`、`recording_nic.mbt`、`replay_nic.mbt`、`virtual_bus.mbt`、`virtual_slave_template.mbt` | 已有 `NicEventLog`、`RecordingNic`、`ReplayNic`、`VirtualBus`、`VirtualSlaveTemplate`。 | 采纳 | 这是 oracle artifact、node model、Medium transport evidence 的后续真实落点。 |
| 直接接入 Isochronon 判定层 | `mokomoking2501/concord`、`mokomoking2501/isocontract`、`mokomoking2501/fieldbus_core` | 这些包拥有最终 contract/monitor/adapter 判定。 | 拒绝 | MC1A 是 MoonECAT 内部 schema，不应让 MoonECAT 反向依赖 Isochronon 最终判定层。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 中立 schema | `MediumEvidenceStage`、`MediumEvidenceBoundary`、`MediumEvidenceSection`、`MediumEvidenceReport` | `MoonECAT/runtime/medium_evidence` | 六件套字段以 MoonECAT 自有证据表达，不承诺外部 conformance verdict。 |
| 开放诊断词汇 | `MediumEvidenceDiagnostic` extenum + label helper | `MoonECAT/runtime/medium_evidence` 与 companion vocab | 核心能识别内建 schema 词汇，并用 wildcard 跳过外部扩展。 |
| 编译期 provider 选择 | `medium_evidence_slot` virtual package | `pkg.mbti` 暴露 `describe_medium_evidence()` | 保持 provider 由最终入口显式 `overrides` 选择，避免核心包硬绑定 simulation 或外部资产。 |
| Simulation provider | `medium_evidence_simulation_provider` | `options("implement": ".../medium_evidence_slot")` | 用 mock/replay/simulation 证据证明六件套 schema 可被完整描述，但不声明 live。 |
| Companion vocabulary | `medium_evidence_simulation_vocab` | 普通 import 包 | provider implementation 不可直接 import，可 import 的扩展 evidence 放 companion 包。 |
| Smoke consumer | `medium_evidence_smoke`、`medium_evidence_smoke_cmd` | tests + `moon run` | 验证 `overrides`、provider、companion vocab 共同形成可运行调用链。 |

## 风险与开放问题

- MC1A 只验证 schema 和插件调用链，不证明 EtherCAT medium 语义细节、WKC/DC live、真实从站、pcap/tshark 或认证。
- `MediumEvidenceReport` 目前是中立结构和 mock/replay provider，尚未把真实 `RunReport`、`NicEventLog`、ESI/SII、PDO/CoE object evidence 全量抽取进 schema；这些属于 MC1B-D。
- MoonECAT 是父仓库未跟踪本地资产；MoonECAT 实现提交发生在 `MoonECAT/` 自身 git 分支，父仓库只提交研究与任务回填。

## 实现目标

- `MoonECAT/runtime/medium_evidence/medium_evidence.mbt`：新增六件套 schema、boundary、diagnostic extenum、report helper。
- `MoonECAT/runtime/medium_evidence_slot/pkg.mbti`：新增 virtual slot 接口。
- `MoonECAT/runtime/medium_evidence_simulation_provider/provider.mbt`：新增 simulation/mock/replay provider。
- `MoonECAT/runtime/medium_evidence_simulation_vocab/vocab.mbt`：新增 companion vocabulary 扩展。
- `MoonECAT/runtime/medium_evidence_smoke/smoke.mbt`、`smoke_wbtest.mbt`：验证六件套覆盖、非 live 声明和 companion diagnostic label。
- `MoonECAT/runtime/medium_evidence_smoke_cmd/main.mbt`：用 run smoke 输出 provider/kind/section_count/diagnostic/live_claimed。
- `MoonECAT/docs/ARCHITECTURE.md`：登记 Medium Evidence 包和 provider/companion/entry 边界。
- `TASKS.md`：归档 MC1A，解锁 MC1B。

## 验证记录

- MoonECAT 分支：`isochronon-medium-sixpack`。
- MoonECAT 提交：`6398c2c Add medium evidence schema smoke`。
- public API 证据：`runtime/medium_evidence/pkg.generated.mbti`、`runtime/medium_evidence_simulation_vocab/pkg.generated.mbti`、`runtime/medium_evidence_smoke/pkg.generated.mbti`、`runtime/medium_evidence_smoke_cmd/pkg.generated.mbti` 已随 MoonECAT 提交纳入审计；`runtime/medium_evidence_slot/pkg.mbti` 是 virtual slot 手写接口。
- smoke 输出：`moonecat.runtime.simulation / mock-replay-simulation / 6 / external / false`，表示 provider 来源、provider kind、六段 section 数、companion diagnostic label 和非 live 声明。
- 验证命令：`moon check runtime\medium_evidence runtime\medium_evidence_slot runtime\medium_evidence_simulation_provider runtime\medium_evidence_simulation_vocab runtime\medium_evidence_smoke runtime\medium_evidence_smoke_cmd --target all`、`moon test runtime\medium_evidence_smoke --target wasm-gc`、`moon run --target wasm-gc runtime\medium_evidence_smoke_cmd`、`cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test runtime\medium_evidence_smoke --target native'`、`cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon run runtime\medium_evidence_smoke_cmd --target native'`、`moon info runtime\medium_evidence runtime\medium_evidence_slot runtime\medium_evidence_simulation_provider runtime\medium_evidence_simulation_vocab runtime\medium_evidence_smoke runtime\medium_evidence_smoke_cmd`、`moon check runtime --target all`、`moon fmt --check runtime\medium_evidence runtime\medium_evidence_slot runtime\medium_evidence_simulation_provider runtime\medium_evidence_simulation_vocab runtime\medium_evidence_smoke runtime\medium_evidence_smoke_cmd`、`git diff --check` 均通过。

## 审计结论

- audit/review PASS：MC1A 完成的是 schema 与插件调用链可行性，不把 MoonECAT 直接耦合到 Isochronon 判定层。
- `medium_evidence` schema 能覆盖 Medium/节点/Object evidence/包络/oracle/profile-protocol 六项；simulation provider 只声明 `MockSimulation`、`Replay`、`StaticSchema` 等边界，`live_claimed=false`。
- provider package 通过 virtual slot `implement` 接入，consumer/cmd 入口用显式 `overrides` 选择 provider；companion vocab 以普通包扩展 `MediumEvidenceDiagnostic`，核心 label helper 用 wildcard 处理外部扩展。
- 未声称真实 NIC、实机 WKC/DC、pcap/tshark、认证、发布或 MoonECAT live HAL 可用；这些仍由 MC1F blocked gate 约束。
- MoonECAT 核心 runtime 未 import `mokomoking2501/concord`、`mokomoking2501/isocontract`、`mokomoking2501/fieldbus_core`；后续 MC1B-D 继续在 MoonECAT 内补 EtherCAT medium/node/object/artifact 证据，MC1E 才在 Isochronon 父仓库做只读消费。

## 来源

- `TASKS.md`，访问日期 2026-06-29：MC1A 验收条件与 MC1B-D 依赖顺序。
- `docs/research/mc1-moonecat-medium-sixpack-feasibility.md`，访问日期 2026-06-29：MoonECAT 内外边界与六件套拆分计划。
- `docs/research/k2-plugin-call-chain-smoke.md`，访问日期 2026-06-29：virtual package、`implement`、`overrides`、companion vocabulary 工具链结论。
- `MoonECAT/runtime/pkg.generated.mbti`，访问日期 2026-06-29：`RunReport`、`Telemetry`、`DiagnosticSurface`、`VerificationReport` public API。
- `MoonECAT/runtime/simulation/pkg.generated.mbti`，访问日期 2026-06-29：simulation/timebase/process-image public API。
- `MoonECAT/hal/mock/pkg.generated.mbti`，访问日期 2026-06-29：mock/replay/virtual bus public API。
- `MoonECAT` commit `6398c2c`，访问日期 2026-06-29：MC1A schema、provider、companion vocab、smoke/cmd 和 generated `.mbti` 实现提交。
