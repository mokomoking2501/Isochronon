# AR0 架构文档基线研究

## Scope

本研究把 2026-07-30 全局架构审查中逐项接受的裁决整理为可执行的文档基线。范围仅包括：

- 划清 Isochronon、Lockwire、isocontract、Concord、isoconformance、IsoProject、provider、Workbench 的职责；
- 固定 project revision 到 activation、composition、execution、trace、artifact 的单一真相链；
- 明确当前代码能力、目标架构和迁移阶段的文档分层；
- 记录 IEEE 802.1AS/gPTP 在 Lockwire 中的合法位置；
- 为后续 breaking migration 建立顺序和验收规则。

本任务不迁移 MoonBit 包、不删除 `fieldbus_core`、不实现 gPTP、不连接 NIC 或设备，也不提升任何 live evidence 等级。

## Existing Implementation Survey

### 文档状态

- `docs/Isochronon-architecture.md` 同时包含 v2/v3.x 历史推导、目标布局、MoonBit 特性假设、路线图和 2026-07-29 工程组合裁决，无法作为单一规范入口。
- `docs/lockwire-plan.md` 是早期计划快照；其中 `Reactor`、多 Medium family trait、`observe`、资源语义和部分“当前缺口”已与现有实现或新裁决冲突。
- `CONTEXT.md` 混合领域术语与实现期术语，例如 `Provider Harness`、`Transcript`、`Run Epoch`，没有覆盖 `ActivatedProjectRevision`、`BackendComposition`、`ExecutionSession` 等新的核心概念。
- `docs/adr/0001-lockwire-link-session-seam.md` 已接受 Frame-first Link Session，但其 provider harness、Run Epoch 及旧组合表达应由新 ADR 继续演进，而不是改写历史 ADR。
- `TASKS.md` 的当前任务仍以既有包边界为前提；它们不能直接等同于架构重置后的迁移任务。

### 代码状态

- `moon.work` 当前仍包含 `fieldbus_core`，同时包含 `lockwire`、`isocontract`、`concord`、`isoproject`、Workbench frontend 及两个 provider worktree。
- `lockwire/link_session` 已有 `LinkSession`、fault binding 和 recording authority；`lockwire/link_session/adapters` 已有 `RecordingAdapter`。
- `lockwire/trace`、`lockwire/fault`、`lockwire/clock`、`lockwire/sim`、`lockwire/replay`、`lockwire/live_transport`、`lockwire/os`、`lockwire/hal`、`lockwire/observe` 同时存在，说明当前实现尚未收敛到新裁决的 `LinkBackend`、`SimulationKernel`、单一 `RunTrace` 和 target-owned backend registration。
- `fieldbus_core` 仍持有 CIA 402、CANopen、Modbus、MoonECAT/PROFINET adapter、provider harness/evidence 等跨域实现；代码仍广泛返回 `ObserverBackend`。
- provider manifest 仍存在 canonical text 和 `source_package_id` / `source_symbol` 形状；这与目标的 typed-first manifest 和 canonical bytes/digest 派生不同。
- 当前 `count_slaves` 纵切已经覆盖 sim/replay/fault 的同一 runner，但它位于 `fieldbus_core/moonecat_link_session_adapter`，不能证明最终 `RunnerAdapter`、native backend 或真实设备闭环。
- IsoProject/Workbench 已有 project document、run plan、runtime、report、artifact bundle、shared contract 和 server 等包，但仍是迁移前实现，不能把目标 `ActivatedProjectRevision`、统一 `ProjectInspection` 或三个 storage port 视为已完成。

## Abstraction And Interface Proposal

采用五层文档真相：

1. `docs/architecture/`：目标架构的规范定义；
2. `docs/adr/`：为什么作出关键 breaking decision；
3. `docs/status/`：固定到当前提交的能力事实；
4. `docs/migration/`：从当前代码到目标架构的有序变更；
5. `docs/research/`：调研证据与方案推导。

运行真相链固定为：

```text
ProjectDocument + ProjectRevision
  -> ProjectInspection
  -> ActivatedProjectRevision
  -> RunnableRevision + OperationPermit
  -> ExecutionSession
  -> RunTraceArtifact
  -> RunArtifactBundle
```

模块依赖采用以下方向：

```text
isocontent
  <- isocontract
  <- concord
  <- isoconformance <- lockwire

isoproject  (不依赖 provider)
providers   (依赖契约、项目接口和 Lockwire)
composition root / workbench server
  -> isoproject + providers + workbench_api
```

Lockwire 只负责“怎么跑”：帧/字节传输、时间推进、事件排序、故障注入、场景执行、记录回放和 backend 替换。协议对象含义、PDO/SDO/WKC、CiA 402、PROFINET 状态机、寄存器、MPST、Object Contract 和工程模型均在 Lockwire 外。

## Risks And Open Questions

- 当前代码和目标架构差异很大；Phase 0 文档不能被误读为能力完成声明。
- `fieldbus_core` 删除会影响 provider、profile、evidence 和命令入口，必须采用逐消费者迁移并在同一任务删除旧入口。
- `GlobalProtocol` 重建为封闭 AST 后，moonchor 兼容性仍受上游和工具链约束；文档只固定所有权，不伪造可执行证据。
- typed-first manifest、统一 canonical JSON 和 `isocontent` 尚未实现；在 Phase 1 前仍存在多种 digest/canonicalization 逻辑。
- 真实 Windows/Npcap、Linux raw socket、STM32/ThreadX 与设备验证仍需明确设备、权限和运行窗口。
- IEEE 802.1AS/gPTP 是 Ethernet time-sync protocol，不应被简化为通用 clock primitive；首个实现切片必须先固定 BMCA、port state、measurement、servo 和 trace 边界。

## Implementation Targets

- 新建规范架构入口、边界、领域模型、激活、运行与链路、组合、时间与 TSN、一致性、工件与证据、Workbench、模块 DAG、术语索引和裁决台账。
- 新建 ADR，覆盖不可变激活真相、模块拆分、Lockwire backend/trace、composition、artifact/evidence、Workbench ports、802.1AS/gPTP。
- 将 `docs/Isochronon-architecture.md` 改为短索引；为 `docs/lockwire-plan.md` 增加历史计划警告。
- 重写 `CONTEXT.md` 为规范领域词汇表。
- 新建 current capabilities 和 architecture reset migration 文档。
- 回填 `TASKS.md`，并用自动检查证明 62 项裁决完整、内部链接有效、Markdown 无明显格式错误。

## Sources

- `moon.work`
- `CONTEXT.md`
- `TASKS.md`
- `docs/Isochronon-architecture.md`
- `docs/lockwire-plan.md`
- `docs/adr/0001-lockwire-link-session-seam.md`
- `lockwire/link_session/session.mbt`
- `lockwire/link_session/adapters/adapters.mbt`
- `lockwire/trace/trace.mbt`
- `lockwire/fault/fault.mbt`
- `fieldbus_core/moonecat_link_session_adapter/count_slaves_runner.mbt`
- `fieldbus_core/cia402_scenario_loop/runtime_adapter_manifest.mbt`
- `fieldbus_core/protocol_adapter_manifest_asset/asset.mbt`
- `isoproject/workbench_project_document/`
- `isoproject/workbench_run_plan/`
- `isoproject/workbench_runtime/`
- IEEE 802.1 TSN Task Group, <https://1.ieee802.org/tsn/>，访问于 2026-07-30。
- IEEE Std 802.1AS-2025, <https://standards.ieee.org/ieee/802.1AS/11968/>，访问于 2026-07-30。
- IEC/IEEE 60802 TSN Profile for Industrial Automation, <https://1.ieee802.org/tsn/iec-ieee-60802/>，访问于 2026-07-30。
