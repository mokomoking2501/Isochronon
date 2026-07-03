# D77 MoonBit evidence test 迁移研究

## 范围
- 任务：`D77-MBT-EVIDENCE-TEST-MIGRATION`
- 运行阶段：底层 provider handoff evidence 的本地 policy 校验
- 证据类别：本地

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `D77-MBT-EVIDENCE-TEST-MIGRATION` | 要求把可本地闭合的 JSON schema、hash、digest、policy checker 迁入 MoonBit `.mbt` tests，PowerShell 只保留外部编排薄壳。 | 采纳 | 当前目标明确要求先用 `.mbt` test 替代脚本验证。 |
| `scripts/check-provider-harness-handoff-manifest.ps1` | provider manifest checker | 校验 `schema`、`status`、no-live、`protocol_stack_dependency=none`、`provider_harness_boundary=fieldbus_core/*_harness`、provider/handoff count、evidence slot、stdout line 和 digest。 | 部分采纳 | 第一轮迁移其中不依赖文件系统和 shell 的 provider/handoff policy；文件存在性、stdout/stderr SHA256、artifact SHA256 仍留给 ps1 thin wrapper。 |
| `scripts/check-provider-harness-handoff-manifest.ps1` | JSON manifest policy | 读取 manifest JSON 后检查 `executes_live_io=false`、`may_open_device_now=false`、provider/handoff count、双 provider、provider summary no-live 和 handoff `fieldbus_core/` entry。 | 采纳 | 第三轮把 JSON text 的 schema/no-live/count/boundary 判断迁入 `.mbt` test；脚本只应继续承担执行、读文件、artifact hash 和外部命令编排。 |
| `scripts/check-multitarget-link-evidence-handoff-suite.ps1` | D70 三目标 suite checker | 校验 `lockwire.multitarget-link-evidence-handoff-suite.v1`、三目标覆盖、no-live、Windows/Linux host target、STM32/ThreadX blocked、8 条命令日志、artifact/hash 和 plan digest。 | 部分采纳 | 第二轮迁移 target coverage、host/embedded blocked policy、ThreadX requirement coverage 和 deterministic policy digest；文件/日志/artifact SHA256 仍留给 ps1 thin wrapper。 |
| `scripts/check-native-preflight-manifest.ps1` | native preflight core policy | 校验 `lockwire.native-live-preflight.v1`、`run_status`、command count、executed/pass/fail/may_open_nic 计数、no-live/live-attempt policy，以及 UDP loopback、Npcap no-live dry-run、raw socket no-live dry-run 的命令形状。 | 部分采纳 | 第四轮先迁入 JSON text 的结构和命令意图 contract；stdout token、文件存在性、stdout/stderr SHA256、pcap/TShark artifact 与 live evidence field 仍留给后续 test 包或执行层。 |
| `scripts/check-native-pcap-artifact.ps1` | classic pcap artifact policy | 校验 classic pcap magic/endian、version 2.4、snaplen、linktype、packet record bounds、最小 packet 数、可选 EtherType，并输出文件 SHA256。 | 部分采纳 | 第五轮迁入不依赖文件系统的 bytes-level pcap format policy；`PcapPath` 读取、artifact SHA256、TShark oracle 与 live pcap 来源仍留给 ps1 thin wrapper 或外部工具。 |
| `scripts/check-native-live-evidence-session.ps1` | native live evidence session policy | 校验 `lockwire.native-live-evidence-session.v1`、session status、pipeline status、adapter、no-live、ready/unlisted policy、四条 session command 顺序、pcap/TShark gate、10 个 artifact label，以及 bundle/guarded summary 跨文件一致性。 | 部分采纳 | 第六轮迁入 summary JSON text 的 schema/no-live/ready/command/artifact label/pcap gate policy；文件存在性、stdout/stderr SHA256、PASS token、bundle/guarded summary 读取与跨文件 hash 仍留给 ps1 thin wrapper。 |
| `scripts/check-native-live-evidence-bundle.ps1` | native live evidence bundle policy | 校验 `lockwire.native-live-evidence-bundle.v1`、bundle status、pipeline status、adapter、no-live、ready/unlisted policy、3 条 command record、10 个 artifact label、pcap/TShark gate，以及 readiness/plan JSON 跨文件一致性。 | 部分采纳 | 第七轮迁入 bundle summary JSON text 的 schema/no-live/ready/command/artifact label/pcap gate policy；文件存在性、stdout/stderr SHA256、plan_check PASS token、readiness/plan JSON 读取与跨文件一致性仍留给 ps1 thin wrapper。 |
| `scripts/check-native-live-evidence-guarded-run.ps1` | guarded live run summary policy | 校验 `lockwire.native-live-evidence-guarded-run.v1`、status/mode、no-live/live execution gate、ready bundle policy、bundle checker command、两条 planned/live command record、refusal reason、pcap/TShark gate，以及 bundle summary/log 文件 hash。 | 部分采纳 | 第八轮迁入 guarded summary JSON text 的 schema/status/mode/no-live/live/ready/command/refusal/pcap gate policy；bundle summary 读取、stdout/stderr SHA256、bundle hash 和实机命令执行仍留给 ps1 thin wrapper。 |
| `scripts/check-native-live-evidence-handoff-plan.ps1` | native live evidence handoff policy | 校验 `lockwire.native-live-evidence-handoff.v1`、ready/failed 状态、source session、bundle、session checker、两条人工 live command、commands text、artifact/hash、pcap/TShark policy。 | 部分采纳 | 第九轮迁入 handoff summary JSON text 的 schema/status/no-live/ready/session-check/two-command/artifact label/pcap gate policy；source session/bundle 文件读取、stdout/stderr SHA256、PASS token、commands text 行内容仍留给 ps1 thin wrapper。 |
| `scripts/check-bottom-layer-live-evidence-completion.ps1` | bottom-layer completion policy | 校验 `isochronon.bottom-layer-live-evidence-completion.v1`、completion status、no-live checker-only gate、verification kit、Windows/Npcap + Linux raw + STM32/ThreadX target evidence、command logs、artifact/hash、pcap/TShark policy 和 completion digest。 | 部分采纳 | 第十轮迁入 completion summary JSON text 的 schema/status/no-live/complete/blocked/kit/target/command/artifact/pcap gate policy；文件读取、stdout/stderr SHA256、PASS marker、cross-file kit/target digest 与 PowerShell SHA256 completion_digest 仍留给 ps1 thin wrapper。 |
| `scripts/check-bottom-layer-live-evidence-request.ps1` | bottom-layer request package policy | 校验 `isochronon.bottom-layer-live-evidence-request.v1`、`request-ready`、no-live generator-only gate、verification kit、三目标 command count、10 条 operator command、2 条 may-open command、completion checker command、artifact/hash 和 request digest。 | 部分采纳 | 第十一轮迁入 request summary JSON text 的 schema/status/no-live/kit/target/command/artifact/completion command policy；commands text SHA256、artifact hash、PowerShell SHA256 request_digest 和 operator execution 仍留给 ps1 thin wrapper。 |
| `scripts/bottom-layer-live-evidence-request.ps1` | bottom-layer request package generator | 生成 Windows/Npcap、Linux raw、STM32/ThreadX 三目标现场采集命令、completion gate、commands text、artifact slot 和 request digest。 | 部分采纳 | 采纳生成器的稳定 JSON/command 形状作为 `.mbt` contract fixture；不把文件写入、digest 计算或现场执行搬进 test suite。 |
| `lockwire/driver/driver.mbt` | `link_readiness_matrix_report()` | 已有 Windows/Npcap、Linux raw/UDP/pcap、STM32/ThreadX 三目标 readiness matrix，含 live locked、no-live plan、driver/hal/os/reactor reference 和 replay digest。 | 采纳 | 这是 D70/D72 三目标 policy 的 MoonBit 数据源。 |
| `lockwire/hal/threadx_evidence_plan.mbt` | `threadx_evidence_plan_report()` | 已有 10 项 STM32/ThreadX board evidence requirement，默认全部 blocked 且无 live evidence。 | 采纳 | 用于证明 `.mbt` tests 不把 embedded evidence 冒充为完成态。 |
| `fieldbus_core/moonecat_master_harness/harness.mbt` | MoonECAT provider harness | 暴露 provider-owned descriptor、session binding、live command handoff 与 ownership report，默认不允许 live open，且不依赖 Lockwire 协议语义。 | 采纳 | 这是 D77 MoonBit policy test 的直接数据源。 |
| `fieldbus_core/profinet_master_harness/harness.mbt` | PROFINET provider harness | 暴露 DCP/helper/RT-pcap/root facade handoff，AR 会话语义由上位机分支托管，本分支只保留底层 I/O ownership/handoff。 | 采纳 | 覆盖 Windows/Linux/raw/UDP/pcap provider seam，同时不把 AR 会话拉回本分支。 |
| `fieldbus_core/cmd/main/main.mbt` | `harness-handoffs` | 已把 handoff 输出成 no-live 文本清单，wbtest 只检查关键字符串。 | 采纳 | 新 package 复用同一 canonical line 形状，但把 policy 结果做成 MoonBit report。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| package 边界 | `fieldbus_core/provider_handoff_evidence` | 消费 `fieldbus_core/*_harness` provider-owned 数据 | 组合发生在 `fieldbus_core` provider seam，不把协议栈耦合进 `lockwire/driver`。 |
| schema/policy | `ProviderHandoffEvidenceReport` | `provider_handoff_evidence_report().passes()` | 把 ps1 checker 中不依赖文件系统的 schema、no-live、boundary、count、evidence slot policy 迁入 `.mbt` test。 |
| 三目标底层 policy | `MultitargetBottomLayerEvidenceReport` | `multitarget_bottom_layer_evidence_report().passes()` | 把 D70/D72 中可本地闭合的 Windows/Linux/STM32-ThreadX 覆盖、blocked/no-live 和 ThreadX requirement policy 迁入 `.mbt` test。 |
| JSON manifest policy | `ProviderHandoffManifestPolicyReport` | `provider_handoff_manifest_policy_report_from_json(text).passes()` | 把 provider manifest 的 JSON schema、no-live、count、provider/handoff boundary 判断放进 MoonBit test suite，避免 `check-*.ps1` 继续承载 correctness。 |
| native preflight core policy | `lockwire/test/native_preflight` / `NativePreflightManifestPolicyReport` | `native_preflight_manifest_policy_report_from_json(text).passes()` | 把 native preflight manifest 的 schema、计数、no-live/live gate 和关键 dry-run 命令形状放入 Test Suite，开始把 `check-native-preflight-manifest.ps1` 的 correctness 层抽离出来。 |
| pcap artifact bytes policy | `lockwire/test/pcap` / `PcapArtifactPolicyReport` | `pcap_artifact_policy_report_from_bytes(bytes).passes()` | 把 classic pcap header、record bounds、linktype、packet count 与 EtherType oracle 迁入 MoonBit property/contract tests；执行层只负责把文件 bytes 和 hash 证据带进来。 |
| session summary JSON policy | `lockwire/test/session` / `NativeSessionPolicyReport` | `native_session_policy_report_from_json(text).passes()` | 把 no-live session pipeline 的 summary-level correctness 放入 MoonBit contract tests；跨文件 artifact/hash/PASS token 仍归执行层。 |
| bundle summary JSON policy | `lockwire/test/bundle` / `NativeBundlePolicyReport` | `native_bundle_policy_report_from_json(text).passes()` | 把 no-live bundle 的 readiness/plan/check 三段 summary-level correctness 放入 MoonBit contract tests；跨文件 readiness/plan/hash/PASS token 仍归执行层。 |
| guarded run summary JSON policy | `lockwire/test/guarded` / `NativeGuardedRunPolicyReport` | `native_guarded_run_policy_report_from_json(text).passes()` | 把 checked bundle 到 guarded live runner 的门禁语义放入 MoonBit contract tests；文件 hash、bundle summary cross-check 和真实命令执行仍归执行层。 |
| handoff summary JSON policy | `lockwire/test/handoff` / `NativeHandoffPolicyReport` | `native_handoff_policy_report_from_json(text).passes()` | 把 ready session 到人工 live execution handoff 的 no-live 交接语义放入 MoonBit contract tests，并拒绝 command record 中的 live I/O flag；文件 hash、PASS token 和 commands text 内容仍归执行层。 |
| completion summary JSON policy | `lockwire/test/completion` / `BottomLayerLiveCompletionPolicyReport` | `bottom_layer_live_completion_policy_report_from_json(text).passes()` | 把 D73 顶层完成态验收 summary 的 checker-only 语义放入 MoonBit contract tests；文件 hash、cross-file digest、stdout PASS marker、TShark 与实机证据仍归执行层。 |
| request summary JSON policy | `lockwire/test/request` / `BottomLayerLiveRequestPolicyReport` | `bottom_layer_live_request_policy_report_from_json(text).passes()` | 把 D74 operator request package 的 generator-only 语义放入 MoonBit contract tests；commands text、artifact hash、request_digest、operator execution、TShark 与实机证据仍归执行层。 |
| digest | `stable_lines_digest(...)` | 对 canonical handoff lines 做确定性 digest | 先证明本地 policy 的稳定输出；不声称替代文件 SHA256 或 artifact SHA256。 |
| shell 边界 | `replaces_shell_execution=false`、`replaces_file_sha256=false` | tests 明确断言 | 防止当前迁移误删仍需要外部命令、权限、tshark/pcap、实机 I/O 的 ps1 wrapper。 |
| 三层收敛 | Script / Test Suite / Framework | `run-*.ps1`、`lockwire/test/*`、framework API | Script 只执行和采集 artifact；`.mbt` test 接管 check/oracle/replay/conformance；Framework 固化 contract、trace、model 语义，Dxx 判断逻辑必须从 API 派生。 |

## 风险与开放问题
- 当前已迁移 provider handoff policy、三目标底层 coverage policy、provider manifest JSON text 的 schema/no-live/count/boundary policy、native preflight manifest 的 core JSON policy、classic pcap artifact 的 bytes-level format policy、native session summary JSON policy、native bundle summary JSON policy、guarded run summary JSON policy、handoff summary JSON policy、completion summary JSON policy，以及 bottom-layer request summary JSON policy；仍不读取文件、不计算 stdout/stderr/artifact SHA256，也不启动外部命令或 TShark。
- `fieldbus_core/cmd/main` 与新 package 暂时各自生成 canonical lines，后续可让 CLI 复用 evidence package，减少重复。
- Windows/Npcap、Linux raw、STM32/ThreadX 的实机动作仍必须保持 `Blocked` 或 shell wrapper，不得由 `.mbt` tests 冒充 live evidence。
- 后续应把 `check-native-preflight-manifest.ps1`、`check-native-live-evidence-*.ps1`、`check-native-pcap-*.ps1` 继续迁成 `lockwire/test/native_preflight`、`lockwire/test/pcap`、`lockwire/test/session`、`lockwire/test/fault` 这类 MoonBit property/replay/contract tests；PowerShell 只保留 `run-native.ps1`、`run-linux.ps1`、`run-stm32.ps1` 这类执行层薄壳。

## 实现目标
- `fieldbus_core/provider_handoff_evidence/evidence.mbt`：新增 provider handoff evidence report、canonical lines 与 deterministic digest。
- `fieldbus_core/provider_handoff_evidence/evidence.mbt`：新增三目标底层 evidence report，覆盖 Windows/Npcap、Linux raw 和 STM32/ThreadX blocked evidence policy。
- `fieldbus_core/provider_handoff_evidence/evidence.mbt`：新增 provider manifest JSON text policy report，覆盖 schema、no-live、count、provider summary 和 handoff boundary。
- `lockwire/test/native_preflight/native_preflight.mbt`：新增 native preflight manifest JSON text policy report，覆盖 schema、command counts、no-live/live gate 和 UDP/Npcap/raw-socket dry-run command shape。
- `lockwire/test/pcap/pcap.mbt`：新增 classic pcap artifact bytes policy report，覆盖 magic/endian、version 2.4、snaplen、linktype、packet record bounds、packet count、可选 EtherType 和 EtherType u16 range。
- `lockwire/test/session/session.mbt`：新增 native session summary JSON policy report，覆盖 schema/status、adapter、pipeline/no-live/ready policy、四条 session command shape、10 个 artifact label、pcap/TShark gate policy。
- `lockwire/test/bundle/bundle.mbt`：新增 native bundle summary JSON policy report，覆盖 schema/status、adapter、pipeline/no-live/ready policy、readiness/live_plan component status、3 条 command record、10 个 artifact label、pcap/TShark gate policy。
- `lockwire/test/guarded/guarded.mbt`：新增 guarded run summary JSON policy report，覆盖 schema/status/mode、no-live/live execution gate、ready bundle policy、bundle checker command、两条 planned/live command、refusal reason 与 pcap/TShark gate policy。
- `lockwire/test/handoff/handoff.mbt`：新增 native handoff summary JSON policy report，覆盖 schema/status、no-live handoff、source session ready policy、session checker command、两条 manual live command、command live I/O flag、artifact label 与 pcap/TShark gate policy。
- `lockwire/test/completion/completion.mbt`：新增 bottom-layer completion summary JSON policy report，覆盖 schema/status、checker-only no-live gate、complete/blocked requirement、verification kit、三目标 evidence、completion checker command、artifact label 与 pcap/TShark gate policy。
- `lockwire/test/request/request.mbt`：新增 bottom-layer request summary JSON policy report，覆盖 schema/status、no-live generator-only gate、verification kit、三目标 target command count、10 条 operator command、exact 2 条 may-open command、completion checker command 与 artifact label policy。
- `fieldbus_core/provider_handoff_evidence/evidence_test.mbt`：覆盖 schema/policy、双 provider handoff、三目标底层 policy、digest 稳定性与 no-live 边界。
- `lockwire/test/native_preflight/native_preflight_test.mbt`：覆盖 native preflight no-live manifest 通过、live attempt 需求、count mismatch 和 dry-run 参数拒绝。
- `lockwire/test/pcap/pcap_test.mbt`：覆盖 classic little-endian Ethernet pcap 通过、缺失 EtherType 拒绝、packet payload 截断拒绝、linktype mismatch 拒绝和 EtherType 越界拒绝。
- `lockwire/test/session/session_test.mbt`：覆盖 no-live needs-interface session 通过、live execution flag 拒绝、ready requirement 拒绝、artifact label 缺失拒绝、pcap/TShark gate 正例和缺失 pcap gate 拒绝。
- `lockwire/test/bundle/bundle_test.mbt`：覆盖 no-live needs-interface bundle 通过、ready requirement 拒绝、live execution flag 拒绝、readiness live attempt 拒绝、command/artifact label 缺失拒绝、pcap/TShark gate 正例、failed pipeline allowed 和缺失 pcap gate 拒绝。
- `lockwire/test/guarded/guarded_test.mbt`：覆盖 no-live dry-run 通过、live execution flag 拒绝、refused 默认拒绝与显式允许、ready bundle requirement、live execution 正例、缺失 executed command 和缺失 pcap gate 拒绝。
- `lockwire/test/handoff/handoff_test.mbt`：覆盖 ready no-live handoff 通过、failed 默认拒绝与显式允许、ready requirement、顶层和 command live execution flag、缺失 `-AllowLiveExecution`、危险参数、缺失 pcap gate 与 pcap/TShark gate 正例。
- `lockwire/test/completion/completion_test.mbt`：覆盖 blocked no-live completion 通过、complete requirement 正例、blocked/complete requirement 互斥、live flag 拒绝、failed 默认拒绝与显式允许、target evidence 缺失、pcap gate 缺失、guarded checker pcap args 缺失和 artifact label 缺失。
- `lockwire/test/request/request_test.mbt`：覆盖 request-ready no-live package 通过、verification kit requirement、live flag 拒绝、operator delegation、target coverage、may-open command count、operator command、completion checker command 和 artifact label 缺失拒绝。
- `TASKS.md`：回填 D77 分轮完成证据与剩余边界。

## 来源
- `TASKS.md`，访问日期 2026-07-03：D77 任务描述和用户裁决。
- `scripts/check-provider-harness-handoff-manifest.ps1`，访问日期 2026-07-03：provider manifest checker 的本地 policy 规则。
- `fieldbus_core/moonecat_master_harness/harness.mbt`，访问日期 2026-07-03：MoonECAT provider-owned handoff 数据。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-03：PROFINET provider-owned handoff 数据。
- `fieldbus_core/cmd/main/main.mbt`，访问日期 2026-07-03：`harness-handoffs` no-live 输出形状。
- `scripts/check-multitarget-link-evidence-handoff-suite.ps1`，访问日期 2026-07-03：D70 三目标 suite checker 的本地 policy 规则。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-03：native preflight manifest checker 的 schema、count、no-live/live gate 与 dry-run command policy。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-03：native preflight manifest 的 command record、target、live_attempt 和 no-live dry-run command 生成形状。
- `scripts/check-native-pcap-artifact.ps1`，访问日期 2026-07-03：classic pcap magic/endian、version、snaplen、linktype、packet record、最小 packet、EtherType 与 SHA256 校验规则。
- `scripts/check-native-live-evidence-session.ps1`，访问日期 2026-07-03：native session summary 的 schema、status、adapter、no-live、ready、command、artifact label、pcap/TShark gate 与跨文件 hash/PASS token 校验规则。
- `scripts/native-live-evidence-session.ps1`，访问日期 2026-07-03：session summary JSON 的生成字段、四条 command record、policy flags 和 artifact label 形状。
- `scripts/check-native-live-evidence-bundle.ps1`，访问日期 2026-07-03：native bundle summary 的 schema、status、adapter、no-live、ready、command、artifact label、pcap/TShark gate 与 readiness/plan 跨文件校验规则。
- `scripts/native-live-evidence-bundle.ps1`，访问日期 2026-07-03：bundle summary JSON 的生成字段、三条 command record、policy flags 和 artifact label 形状。
- `scripts/check-native-live-evidence-guarded-run.ps1`，访问日期 2026-07-03：guarded run summary 的 schema、status/mode、no-live/live、ready bundle、bundle checker command、planned/live command、refusal reason 与 pcap/TShark policy。
- `scripts/run-native-live-evidence-bundle.ps1`，访问日期 2026-07-03：guarded run summary JSON 的生成字段、bundle checker command record、dry-run/refused/live-execution command record 形状。
- `scripts/check-native-live-evidence-handoff-plan.ps1`，访问日期 2026-07-03：native handoff summary 的 schema、ready/failed、source session、bundle、session checker、manual live command、commands text、artifact/hash 与 pcap/TShark policy。
- `scripts/native-live-evidence-handoff-plan.ps1`，访问日期 2026-07-03：handoff summary JSON 的生成字段、session checker command record、两条 manual command record 和 artifact label 形状。
- `scripts/check-bottom-layer-live-evidence-completion.ps1`，访问日期 2026-07-03：completion summary 的 schema、completion status、no-live policy、verification kit、target evidence、command logs、artifact/hash、pcap/TShark policy 与 completion digest。
- `scripts/bottom-layer-live-evidence-completion.ps1`，访问日期 2026-07-03：completion summary JSON 的生成字段、三目标 evidence、4 条完成态 checker command、5 个 artifact label 和 blocked/complete status 规则。
- `scripts/check-bottom-layer-live-evidence-request.ps1`，访问日期 2026-07-03：request package 的 schema、status、no-live policy、verification kit、三目标 command count、operator command、completion checker command、artifact/hash 与 request_digest 校验规则。
- `scripts/bottom-layer-live-evidence-request.ps1`，访问日期 2026-07-03：request package JSON 的生成字段、三目标 target、10 条 operator command、2 条 may-open command、2 个 artifact label 和 generator-only no-live 规则。
- `lockwire/driver/driver.mbt`，访问日期 2026-07-03：D57 readiness matrix 和三目标 target 数据。
- `lockwire/hal/threadx_evidence_plan.mbt`，访问日期 2026-07-03：STM32/ThreadX board evidence requirement 数据。
