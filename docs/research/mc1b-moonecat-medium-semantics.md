# MC1B-MOONECAT-MEDIUM-SEMANTICS MoonECAT medium 语义证据研究

## 范围

- 任务：在 MoonECAT 分支 `isochronon-medium-sixpack` 内验证 EtherCAT medium 语义 evidence，覆盖 frame kind、segment traversal、LRW/LRD/LWR、WKC、ESM、DC、fault semantics、lookahead 边界和 mock/native HAL 事件分类。
- 运行阶段：offline/static/smoke、mock/simulation；本轮不进入真实 NIC、实机 WKC/DC、pcap/tshark、认证或发布。
- 证据类别：本地源码、本地测试、MoonBit 工具链、MC1A schema 和已有 VirtualBus/FaultNic 测试。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| MC1A schema | `MoonECAT/runtime/medium_evidence/medium_evidence.mbt`、`docs/research/mc1a-moonecat-evidence-schema.md` | 已有 `MediumEvidenceStage::MediumTransport`、boundary、report section 和 generated `.mbti` 证据。 | 采纳 | MC1B 应复用 schema，把 EtherCAT medium 语义作为 `MediumTransport` 证据输出。 |
| 命令映射 | `MoonECAT/protocol/address.mbt` | `AddressType::Logical` 的 read/write/readwrite 分别映射到 `LRD`、`LWR`、`LRW`。 | 采纳 | 这是 frame kind 分类的直接事实来源。 |
| VirtualBus 逻辑访问 | `MoonECAT/hal/mock/virtual_bus.mbt`、`virtual_slave.mbt` | `LRD/LWR/LRW` 通过 active FMMU overlap 处理，`process_logical` 返回 read/write 命中，VirtualBus 由此累加 WKC。 | 采纳 | MC1B 的 WKC evidence 应表达 read-only=1、write-only=1、read+write=3、no FMMU=0 的现有行为。 |
| VirtualBus 测试 | `MoonECAT/hal/mock/virtual_bus_test.mbt` | 已覆盖 LWR 写过程数据、LRD 读过程数据、LRW 单从站 read+write WKC=3、多从站 WKC=2、无 matching FMMU WKC=0、ESM state transition 和 fault nic 场景。 | 采纳 | 新 evidence surface 可引用这些既有场景，不需要重写总线热路径。 |
| ESM | `MoonECAT/protocol/esm.mbt`、`hal/mock/virtual_slave.mbt` | `EsmState::can_transition` 定义合法迁移；AL Control 写入更新 AL Status，非法迁移设置 error bit 与 AL Status Code。 | 采纳 | MC1B 应输出合法/非法迁移分类，而不把 ESM 变成 Isochronon protocol verdict。 |
| DC | `MoonECAT/protocol/dc.mbt`、`protocol/discovery.mbt` | 已有 DC latch/read/configure/static sync/check sync window API 和 DC register 常量。 | 采纳为 offline evidence | 本轮只记录 DC 语义证据点和 register/API 边界，不声称实机 sync 达标。 |
| Fault injection | `MoonECAT/hal/mock/fault_injection.mbt`、`event.mbt` | mock fault 覆盖 recv timeout、send failure、frame corrupt/drop、WKC corrupt；NIC event log 记录 Sent/Received/RecvTimeout/RecvFailed/LinkDown/SendFailed。 | 采纳 | MC1B 应把这些映射为 medium/HAL 事件分类，服务后续 MC1D artifact。 |
| Isochronon bridge | `fieldbus_core/moonecat_cia402_adapter`、`mokomoking2501/lockwire` | 父仓库已有只读消费示例和通用 medium/fabric 词汇。 | 拒绝 | MC1B 仍是 MoonECAT 内部 evidence，不引入 `@lockwire.core.Medium`、Fabric partition/heal 或 `mokomoking2501/*` 判定层。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 命令语义 | `MediumCommandEvidence`、`MediumFrameKind`、`WkcContribution` | `MoonECAT/runtime/medium_semantics_evidence` | 直接引用 `@protocol.EcCommand` 分类，但输出为中立 evidence。 |
| ESM 语义 | `EsmTransitionEvidence` | `MoonECAT/runtime/medium_semantics_evidence` | 复用 `EsmState::can_transition`，记录状态机事实而非 conformance verdict。 |
| DC 语义 | `DcSemanticsEvidence` | `MoonECAT/runtime/medium_semantics_evidence` | 记录 DC register/API 证据点和 mock/offline 边界，避免 live 结论。 |
| Fault/HAL 事件 | `MediumFaultEvidence`、`MediumHalEventEvidence` | `MoonECAT/runtime/medium_semantics_evidence` | 把 `hal/mock` 的 fault 与 `NicEvent` 分类为可归档 evidence，后续 MC1D 可连接 `NicEventLog`。 |
| Lookahead 边界 | `LookaheadBoundaryEvidence` | `MoonECAT/runtime/medium_semantics_evidence` | 明确当前 VirtualBus/transact 是同步 request/response，`FrameBuilder` 只提供 frame 内 PDU 批处理，不声称 pipeline lookahead。 |
| Sixpack section | `MediumSemanticsReport::to_medium_evidence_section()` | `runtime/medium_evidence` interop | 让 MC1B 结果可挂回 MC1A schema 的 `MediumTransport` section。 |

## 风险与开放问题

- MC1B 不证明真实 NIC、真实 DC sync、WKC live、pcap/tshark 或认证，只验证 MoonECAT 内部 mock/offline evidence surface。
- 现有 `VirtualBus` 的 LRW 语义是 mock/ESC 级行为，不能等同于完整 EtherCAT segment timing 或 cable-level propagation。
- `FrameBuilder` 支持 frame 内多 PDU，但本轮不实现跨周期 lookahead scheduler 或并行 outstanding frame。
- MC1B 输出的是 evidence，后续 MC1C/D 仍需把节点模型、对象绑定、record/replay artifact 补完整。

## 实现目标

- `MoonECAT/runtime/medium_semantics_evidence/moon.pkg`：新增 runtime evidence 子包，import `protocol`、`hal/mock`、`runtime/medium_evidence`。
- `MoonECAT/runtime/medium_semantics_evidence/evidence.mbt`：新增命令/WKC/ESM/DC/fault/HAL/lookahead evidence 类型和 report helper。
- `MoonECAT/runtime/medium_semantics_evidence/evidence_wbtest.mbt`：覆盖 LRD/LWR/LRW 分类、WKC 贡献、ESM 合法/非法迁移、DC/fault/HAL 分类、sixpack section 互通。
- `MoonECAT/docs/ARCHITECTURE.md`：登记 medium semantics evidence 包和边界。
- `TASKS.md`：MC1B 完成后归档，解锁 MC1C。

## 实现与验证记录

- MoonECAT 分支：`isochronon-medium-sixpack`。
- MoonECAT 提交：`4480291 Add medium semantics evidence`。
- 新增包：`MoonECAT/runtime/medium_semantics_evidence/`。
- Public API：`MediumSemanticsReport` 聚合 `SegmentTraversalEvidence`、`MediumCommandEvidence`、`EsmTransitionEvidence`、`DcSemanticsEvidence`、`MediumFaultEvidence`、`MediumHalEventEvidence`、`LookaheadBoundaryEvidence`；`MediumSemanticsReport::to_medium_evidence_section()` 输出 MC1A schema 的 `MediumTransport` section。
- 语义覆盖：`VirtualBus` per-PDU slave-chain traversal、response MAC swap、PDU WKC accumulation；`LRD/LWR/LRW` 分别映射 logical read/write/readwrite，WKC 单匹配贡献为 `1/1/3`；`Init->PreOp` 为合法 ESM 迁移，`Init->Op` 为非法迁移；DC 只记录 register/API evidence，`live_claimed=false`；fault/HAL 分类覆盖 recv timeout、send failure、frame drop/corrupt、WKC corrupt 和 mock `NicEvent`；lookahead 只声明 frame 内 PDU batching，不声明 cross-cycle pipeline。
- 验证通过：`moon check runtime\medium_semantics_evidence --target all`、`moon test runtime\medium_semantics_evidence --target wasm-gc`、`cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test runtime\medium_semantics_evidence --target native'`、`moon info runtime\medium_semantics_evidence`、`moon fmt --check runtime\medium_semantics_evidence`、`moon check runtime --target all`、`git -C MoonECAT diff --cached --check`。
- Native 说明：普通 PowerShell/native 未作为验收环境；成功 native 验证使用 `vcvars64.bat` 加载 MSVC include/lib。

## 审计结论

- audit/review PASS。
- `.mbti` diff 为预期 public API 新增，已随 MoonECAT 提交纳入审计。
- 未引入 `@lockwire.core.Medium`、Fabric partition/heal、`mokomoking2501/isocontract`、ObjectMonitor 或父仓 conformance verdict。
- 未声称真实 NIC、WKC/DC live、pcap/tshark、认证或发布结论。
- MC1B 只完成 EtherCAT medium 语义 evidence；节点模型/Object binding 留给 MC1C，record/replay/oracle artifact 留给 MC1D。

## 来源

- `TASKS.md`，访问日期 2026-06-29：MC1B 验收条件和 MC1C/D/E/F 顺序。
- `docs/research/mc1a-moonecat-evidence-schema.md`，访问日期 2026-06-29：MC1A schema 与插件调用链边界。
- `MoonECAT/protocol/address.mbt`，访问日期 2026-06-29：Logical read/write/readwrite 到 `LRD/LWR/LRW` 的映射。
- `MoonECAT/hal/mock/virtual_bus.mbt`，访问日期 2026-06-29：VirtualBus 对 LRD/LWR/LRW 的 WKC 累加逻辑。
- `MoonECAT/hal/mock/virtual_slave.mbt`，访问日期 2026-06-29：active FMMU overlap 和 `process_logical` read/write 命中。
- `MoonECAT/hal/mock/virtual_bus_test.mbt`，访问日期 2026-06-29：LRD/LWR/LRW、WKC、ESM、fault 场景覆盖。
- `MoonECAT/protocol/dc.mbt`，访问日期 2026-06-29：DC latch/read/configure/static sync/check sync window API。
- `MoonECAT/hal/mock/fault_injection.mbt`、`MoonECAT/hal/mock/event.mbt`，访问日期 2026-06-29：mock fault 与 NIC event 分类来源。
