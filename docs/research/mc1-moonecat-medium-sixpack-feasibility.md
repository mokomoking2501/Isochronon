# MC1-MOONECAT-MEDIUM-SIXPACK-BRANCH MoonECAT Medium 六件套可行性研究

## 范围

- 任务：在 `MoonECAT/` 独立分支中验证 Medium 六件套是否能由协议栈自身表达，而不是在 Isochronon/`fieldbus_core` 侧直接耦合接入。
- 运行阶段：offline/simulation/replay feasibility；第一阶段不进入真实 NIC、实机 WKC/DC、认证或发布。
- 证据类别：本地源码、本地 `pkg.generated.mbti`、架构文档、已有 CL4/K1/PROTOSTACK 审查证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 架构六件套 | `docs/Isochronon-architecture.md` §4 | 协议接入必须交付 Medium/传输绑定、节点模型、Object Contract/Binding、包络实例化、Oracle 绑定、Profile/Protocol Contract。 | 采纳 | MC1 的验收对象是六件套可行性，不是单个 runtime trace bridge。 |
| K2 plugin call chain | `lockwire/plugin_vocab`、`lockwire/plugin_slot`、`lockwire/plugin_mock`、`lockwire/plugin_mock_vocab`、`lockwire/plugin_smoke` | 已验证当前 MoonBit 工具链下 virtual slot、`implement`、`overrides`、`extenum` companion vocabulary 的最小调用链。 | 采纳并修正边界 | 外部资产依赖应插件化，而不是一律禁止；核心不反向依赖插件，最终入口显式 `overrides`。 |
| K1 minimal Fabric | `lockwire/sim/fabric.mbt`、`TASKS.md` `K1-FABRIC-PARTITION-MIN` | 已实现 `@core.Medium` minimal Fabric 与 partition/heal trace vocabulary，但明确不含完整 Fabric、背景流量或真实 I/O。 | 采纳为边界 | 证明主架构最近缺口已补；下一步可以验证协议栈自身是否能提供六件套证据。 |
| MoonECAT HAL | `MoonECAT/hal/pkg.generated.mbti`、`MoonECAT/hal/mock/pkg.generated.mbti` | 已有 `Nic`/`ZeroCopyNic`、`EcError`、`VirtualNic`、`ReplayNic`、`RecordingNic`、`NicEventLog`。 | 采纳 | 这是 Medium/Oracle/Replay 的自然落点，但需要改造为可审计的 evidence surface，而不是直接套 Isochronon 类型。 |
| MoonECAT runtime | `MoonECAT/runtime/pkg.generated.mbti` | 已有 `RunReport`、`Telemetry`、`MonitorResult`、`Verdict`、`DiagnosticSurface`、`VerificationReport`、configuration/validate/diagnosis surface。 | 采纳 | 可作为包络统计、节点模型、profile/protocol 事件序列的输出骨架。 |
| MoonECAT runtime/simulation | `MoonECAT/runtime/simulation/*.mbt` | 已有 simulation/cosim/multi-rate/task partition/timebase/drift compensation 相关文件。 | 部分采纳 | 适合承载 feasibility 场景，但需要检查是否能稳定表达 lookahead、fault semantics、trace artifact。 |
| CL4 adapter | `fieldbus_core/moonecat_cia402_adapter/adapter.mbt` | 已把 MoonECAT DS402 资产映射为 canonical CiA 402 object/protocol trace fixture。 | 采纳为消费方参考 | 后续 Isochronon 可只读消费 MoonECAT evidence；MC1 不应让 MoonECAT 反向 import `fieldbus_core`。 |
| 已撤回的 PS1 bridge 草稿 | 当前工作区无保留 diff | 曾计划 `fieldbus_core/moonecat_stack_bridge` 直接 import MoonECAT 子包。 | 拒绝 | 用户明确要求验证 Medium 六件套可行性，而不是直接耦合接入。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 分支边界 | `isochronon-medium-sixpack` | `MoonECAT/` git branch | 大规模修改 MoonECAT 时与当前 `base` 隔离；父仓库只记录任务和研究。 |
| 插件化调用链 | `plugin_vocab` + virtual `plugin_slot` + provider `implement` + companion evidence package + entry `overrides` | `lockwire/plugin_*` 已验证；MC1A 可按同形状迁移到 MoonECAT 分支 | 解决外部资产插件化依赖：不是不依赖 MoonECAT，而是让依赖只出现在插件 provider/companion/entry 层，核心包不反向依赖。 |
| 中立证据面 | `MediumSixpackEvidence` / `MediumEvidenceReport` 风格的 MoonECAT 内部类型 | `MoonECAT/runtime` 或 `MoonECAT/runtime/simulation` | 让 MoonECAT 自己表达六件套，不依赖 Isochronon 包路径。 |
| Medium 语义 | EtherCAT MAC/segment semantics、lookahead、fault interpretation table | `MoonECAT/hal` + `MoonECAT/protocol` + `MoonECAT/runtime/simulation` | EtherCAT 是厚 SegmentInterpreter，不是普通 switched fabric；应记录 FMMU/SM/WKC/ESM/DC 的可验证边界。 |
| 节点模型 | Virtual slave / template / scan/configuration model 归档 | `MoonECAT/hal/mock`、`MoonECAT/runtime/configuration*` | 已有 virtual slave 与 configuration surface，可扩展成节点模型证据。 |
| 对象绑定 | DS402 / CoE / PDO evidence export | `MoonECAT/runtime`、`MoonECAT/mailbox`、`MoonECAT/protocol` | 后续可由 Isochronon 映射到 Object Contract，但 MoonECAT 不应直接依赖 `isocontract`。 |
| 包络与 Oracle | telemetry、verification report、record/replay/pcapng 或 NDJSON artifact | `MoonECAT/runtime/verification_report.mbt`、`MoonECAT/hal/mock/recording_nic.mbt` | 先用 mock/replay 证明可归档与可复放，再决定真实 NIC gate。 |

## MoonECAT 内外边界判定

| 六件套环节 | 适合放进 MoonECAT | 不适合放进 MoonECAT | 判定理由 |
| --- | --- | --- | --- |
| ① Medium / 传输绑定 | EtherCAT MAC/segment 事实、LRW/LRD/LWR、WKC、ESM、DC、lookahead、mock/native HAL 事件和故障解释表。 | `@lockwire.core.Medium`、Fabric partition/heal 词汇、zenoh/profinet/canopen 的跨协议能力向量实现。 | MoonECAT 是 EtherCAT master；它应产出 EtherCAT medium 证据，而不是承载 Isochronon 的通用 Medium 抽象。 |
| ② 节点模型 | `VirtualBus`、`VirtualSlave`、`VirtualSlaveTemplate`、SII/ESI/ENI 派生配置、scan/configuration/topology fingerprint。 | Isochronon 全局 `Node`、跨协议 topology normalizer、fieldbus-core 设备族聚合模型。 | MoonECAT 最清楚从站、FMMU/SM、PDO、mailbox 与 ESI/SII；跨协议归一化应在消费层完成。 |
| ③ Object Contract / Binding | CoE/SDO/PDO 的 object evidence：index、subindex、channel、direction、source path、process image offset、DS402 profile hint。 | `mokomoking2501/isocontract.ObjectContract`、ObjectMonitor、Contract lint、CANopen/zenoh binding 规则。 | MoonECAT 可以导出可映射事实，但不应反向依赖 Isochronon 的对象契约核。 |
| ④ 包络实例化 | 原始 cycle/timeout/retry/WKC/DC drift/emergency/cycle perf/jitter 统计、runtime envelope metadata、raw verdict source。 | Isochronon `κ` 汇总判定、跨后端 E2 关系、随机包络置信口径的最终证明。 | MoonECAT 可以给测量事实；跨协议包络解释属于 Isochronon/spec 层。 |
| ⑤ Oracle / artifact | `RecordingNic`、`ReplayNic`、`NicEventLog`、NDJSON/pcapng 兼容原始帧 artifact、mock/replay 差分入口。 | Wireshark/tshark 强制依赖、外部 oracle runner、Isochronon `TraceArtifact` custom block、认证工具链 verdict。 | MoonECAT 应保持可离线、可测试、可选外部消费；外部工具和统一 trace schema 是上层集成。 |
| ⑥ Profile / Protocol Contract | ESM/DS402/CoE/PDO 的中立事件序列、startup mailbox command 轨迹、profile lifecycle label。 | `mokomoking2501/concord.GlobalProtocol`、ObserverBackend、moonchor backend、跨协议 session 编舞。 | MoonECAT 能描述已经发生的 EtherCAT/profile 事件；协议 AST 与 conformance monitor 应留在 Concord/Isochronon。 |

## 验证拆分计划

| 阶段 | 所属仓库 | 验证目标 | 主要落点 | 退出条件 |
| --- | --- | --- | --- | --- |
| MC1A | `MoonECAT/` | 先定义 MoonECAT 内部 `MediumSixpackEvidence` 风格 schema，并按 K2 形状明确 provider/companion/entry 三层调用链。 | `MoonECAT/runtime`、`MoonECAT/runtime/simulation`、`MoonECAT/docs`。 | `moon check`、目标包 `moon test`、`moon info` 通过；`.mbti` diff 明确；MoonECAT 核心 runtime 不 import `mokomoking2501/concord`、`mokomoking2501/isocontract` 或 `mokomoking2501/fieldbus_core` 高层判定包；若接入 Isochronon，只能通过窄 plugin slot/vocab/companion 包，并由最终入口显式 `overrides`。 |
| MC1B | `MoonECAT/` | 验证 EtherCAT medium 语义能由 MoonECAT 自身表达：segment traversal、WKC、ESM、DC、fault semantics、lookahead 边界。 | `MoonECAT/protocol`、`MoonECAT/hal/mock`、`MoonECAT/runtime/simulation`。 | mock 场景能导出 raw medium evidence；不引入 Isochronon `Medium` 类型；错误/故障分类有单元测试。 |
| MC1C | `MoonECAT/` | 验证节点模型与对象绑定 evidence：virtual slave、SII/ESI、PDO/CoE/DS402 object evidence 可归档。 | `MoonECAT/hal/mock`、`MoonECAT/mailbox`、`MoonECAT/runtime/configuration*`。 | evidence 含 index/subindex/channel/source path/process image 范围；不 import `isocontract`；后续 adapter 可只读映射。 |
| MC1D | `MoonECAT/` | 验证包络与 oracle artifact：record/replay 同源、runtime metrics 与 diagnostic surface 可对齐到 evidence。 | `MoonECAT/hal/mock/recording_nic.mbt`、`MoonECAT/hal/mock/replay_nic.mbt`、`MoonECAT/runtime/verification_report.mbt`。 | replay 后 evidence digest/summary 稳定；NDJSON 或 pcapng 兼容路径清晰；不声称 live NIC 或认证。 |
| MC1E | `Isochronon` 父仓库 | 在 MC1A-D 之后做只读消费 adapter，把 MoonECAT artifact 映射为 `TraceLog`、Object/Protocol monitor 输入。 | 后续 `fieldbus_core` 或独立 adapter 包。 | adapter 只读消费 artifact，不让 MoonECAT 反向 import Isochronon；单独审计 `.mbti` 与测试。 |
| MC1F | `MoonECAT/` + 实机环境 | 真实 NIC、真实从站、WKC/DC live、tshark/认证工具链验证。 | `MoonECAT/hal/native`、脚本、pcap/live evidence。 | Blocked：需要硬件、权限、pcap 和外部认证证据；不作为 MC1A-D 完成门槛。 |

当前状态：

- MC1A 已在 MoonECAT 分支 `isochronon-medium-sixpack` 完成并提交为 `6398c2c Add medium evidence schema smoke`；schema、virtual slot、simulation provider、companion vocab、smoke/cmd 与 generated `.mbti` 均已纳入 MoonECAT 提交。
- MC1B 已在 MoonECAT 分支完成并提交为 `4480291 Add medium semantics evidence`；`runtime/medium_semantics_evidence` 已输出 `MediumSemanticsReport`，覆盖 VirtualBus segment traversal、`LRD/LWR/LRW`、WKC、ESM、DC/fault/HAL/lookahead mock/offline 语义，并可挂回 MC1A `MediumTransport` section。
- MC1C 已在 MoonECAT 分支完成并提交为 `d7f4210 Add node object evidence`；`runtime/node_object_evidence` 已输出 `NodeObjectEvidenceReport`，覆盖 ESI/SII PDO object binding、`VirtualSlaveTemplate` node model、startup SDO、mock `VirtualMailbox.od` 和 MC1A `NodeModel`/`ObjectBinding` section interop。
- MC1D 已在 `TASKS.md` 解锁为下一项，目标从节点/Object evidence 转向 record/replay、runtime metrics、diagnostic/report artifact 与 oracle envelope 对齐。

硬性验收门槛：

- 核心包不得反向 import MoonECAT 或其他外部协议资产；协议资产只能作为 provider/companion/entry 层插件进入调用链。
- MoonECAT 核心 runtime 只产出 EtherCAT/profile 原始证据和中立报告，不产出 Isochronon 的最终 conformance verdict。
- 如果 MC1A 需要和 Isochronon 对齐，只允许依赖窄 plugin slot/vocab 或 companion evidence 包；不得直接依赖 `concord`、`isocontract`、`fieldbus_core` 的最终判定层。
- 父仓库只在 MC1E 之后做只读 adapter；adapter 不能改变 MoonECAT 分支的 evidence schema 方向。
- 任何 live、WKC/DC 实机、Wireshark/tshark、认证或发布结论必须有独立 evidence，不能由 mock/replay 推断。

## 风险与开放问题

- `MoonECAT/` 当前在父仓库中仍是未跟踪本地资产；MC1 的代码提交应发生在 MoonECAT 自身 git 分支，不应混入 Isochronon 父仓库提交。
- `MoonECAT/` 已从 `base` 的 `c60a5f7 fix warning` 创建并切换到 `isochronon-medium-sixpack`；分支切换后 `git status --short` 为空，MC1 后续改动可从干净分支基线审计。
- 大规模修改前需要先定义 MoonECAT 内部 evidence schema；否则后续 adapter 会再次退化成直接耦合。
- K2 已验证 `implement` 包不能直接 import、`overrides` 不会自动继承、extenum 应放 companion vocabulary 包；MC1A 应按此调用链组织 MoonECAT 插件面。
- 本阶段不声称真实设备、WKC/DC live、认证或发布可复现；这些需要独立硬件/pcap/认证证据。

## 实现目标

- `TASKS.md`：把 MC1 从单个大任务拆为 MC1A-D 的 MoonECAT 分支验证、MC1E 的 Isochronon 只读消费、MC1F 的实机 blocked gate。
- `lockwire/plugin_*`：K2 已完成最小插件化调用链验证，作为 MC1A 的依赖方向模板。
- `MoonECAT/runtime` 或 `MoonECAT/runtime/simulation`：MC1A 先新增或扩展 Medium 六件套 evidence/report schema。
- `MoonECAT/protocol`、`MoonECAT/hal/mock`、`MoonECAT/runtime/simulation`：MC1B 验证 EtherCAT medium 语义和 fault/lookahead/WKC/DC evidence。
- `MoonECAT/hal/mock`、`MoonECAT/mailbox`、`MoonECAT/runtime/configuration*`：MC1C 验证节点模型与 DS402/CoE/PDO object evidence。
- `MoonECAT/hal/mock`、`MoonECAT/runtime`：MC1D 验证 record/replay、runtime metrics、diagnostic/report artifact。
- 后续 Isochronon adapter：MC1E 在父仓库只读消费 MoonECAT artifact，不让 MoonECAT 反向依赖本仓库。

## 来源

- `TASKS.md`，访问日期 2026-06-29：当前协议扩展 backlog 与 K1 完成边界。
- `docs/Isochronon-architecture.md` §2、§4、§7，访问日期 2026-06-29：Medium 家族、六件套和路线顺序。
- `docs/research/protocol-stack-readiness-audit.md`，访问日期 2026-06-29：协议栈接入边界和直接 bridge 风险。
- `docs/research/k2-plugin-call-chain-smoke.md`，访问日期 2026-06-29：virtual package、`implement` / `overrides`、`extenum` companion vocabulary 的工具链验证。
- `lockwire/sim/fabric.mbt`，访问日期 2026-06-29：K1 minimal Fabric 已实现但不是完整 Medium 家族。
- `lockwire/plugin_vocab`、`lockwire/plugin_slot`、`lockwire/plugin_mock`、`lockwire/plugin_mock_vocab`、`lockwire/plugin_smoke`，访问日期 2026-06-29：插件化调用链最小验证包。
- `MoonECAT/hal/pkg.generated.mbti`、`MoonECAT/hal/mock/pkg.generated.mbti`，访问日期 2026-06-29：HAL/mock/replay/virtual NIC public API。
- `MoonECAT/runtime/pkg.generated.mbti`，访问日期 2026-06-29：runtime report、telemetry、diagnostic、verification public API。
