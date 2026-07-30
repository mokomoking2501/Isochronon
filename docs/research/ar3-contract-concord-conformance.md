# AR3 Contract、Concord 与 Conformance 重置研究

## Scope

- Task: `AR3-CONTRACT-CONCORD-CONFORMANCE`
- Runtime stage: 静态 contract/protocol 编译、global-to-local projection、terminal/incomplete run 后纯一致性判定
- Evidence class: local code、normative architecture、ADR、generated `.mbti`
- 目标：以一次 breaking migration 分离 Object Contract、角色协议与运行事实判定；迁移全部 workspace consumer 和 workspace 外 fixture。
- 非目标：不实现 provider wire binding、runner、project activation、Workbench release split、moonchor runtime、真实 NIC/device、fault execution、pcap/tshark 或 live evidence。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| 规范领域边界 | `docs/architecture/conformance.md` | `isocontract` 管单对象语义，Concord 管多角色 control flow，`isoconformance` 消费 normalized facts 与 Lockwire trace | Adopt | 是 AR3 的 owner 与依赖方向基线 |
| 模块 DAG | `docs/architecture/module-dag.md` | contract/protocol/conformance 保持纯，provider 负责 observation normalization | Adopt | 阻止 wire address、provider identity 和执行能力回流纯模块 |
| 迁移计划 | `docs/migration/architecture-reset.md` Phase 3 | 删除 `ObserverBackend`、重复 choreography steps、trace matcher object contract | Adopt | 实验阶段要求 replacement、全 consumer 迁移和旧接口同提交删除 |
| 当前 Object Contract | `isocontract/contract.mbt`、`pkg.generated.mbti` | `ObjectContract` 同时含 schema/timing/authority、`ObjectBinding`、协议地址、trace label、payload digest range，并由 `ObjectMonitor` 直接遍历 `RunTraceArtifact` | Reject | 单对象语义、provider binding 和动态判定混成浅接口；直接依赖 Lockwire |
| 当前 Contract ingest | `isocontract/ingest.mbt` | JSON/YAML 可构造含 binding 与 digest range 的 mutable `ContractRegistry` | Partial | 保留严格 typed decode 意图；删除 binding/payload matcher 字段和 mutable post-validation registry |
| 当前 Concord | `concord/protocol_ast/` | `GlobalProtocol.messages` 是线性数组；projection 只过滤 send/receive；`ProtocolMonitor` 以 trace label 顺序匹配 | Reject | 无 Choice/Rec/Timeout/Fault/Parallel；AST 与动态 checker 混合 |
| 重复 choreography contract | `concord/choreo_contract/` | 第二份 location/step 序列与 GlobalProtocol 做 alignment | Reject | 与唯一持久 `GlobalProtocol` 重复；moonchor 只能是后续执行 Adapter |
| 当前 combined observer | `ObserverBackend` | 在 Concord 中组合 ObjectMonitor 和每角色 ProtocolMonitor | Reject | 名称和 owner 都错误；判定应由独立纯 `isoconformance` 拥有 |
| provider/profile consumer | `fieldbus_core/{profile_cia402,canopen,modbus,zenoh_mirror,...}` | provider binding 借用 `isocontract.ObjectBinding`；fixture 直接创建 Observer/Monitor | Partial | contract/profile fixtures保留；binding/normalization 移到过渡 provider owner，判定改走 isoconformance |
| Workbench consumer | `isoproject/workbench_{contract,protocol}_monitor/` | endpoint store 重新执行 ObjectMonitor/ProtocolMonitor 并保存平行报告 | Partial | AR6 前保留 read-model shell；内部改为投影同一 `ConformanceVerdict`，不再拥有 checker 真相 |
| Lockwire terminal trace | `lockwire/trace/pkg.generated.mbti` | `RunTraceArtifact` 有 strict event id、clock domain、terminal kind/loss 和 blob provenance | Adopt | normalized fact 必须引用存在的 trace event id；terminal/incomplete 直接来自 artifact |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| typed object identity | validated `ContractId` | `ContractId::new`、`value` | Concord interaction 和 normalized fact 不再用裸 object string |
| logical value shape | `ValueSchema` + typed `ValueConstraint` | `ObjectContract::new` | 表达值域而不依赖 payload digest、frame layout 或 codec |
| authority/lifetime | `AuthorityPolicy`、`TemporalPolicy`、`TimeoutPolicy`、`ValidityPolicy` | ObjectContract accessors | freshness、timeout、validity 和 command/query/event 语义集中在单对象模块 |
| immutable contract set | validated `ContractSet` | `ContractSet::new`、`resolve`、`contracts` | duplicate/invalid contract 在构造时 fail closed；defensive copy |
| persistent protocol truth | closed `ProtocolNode` rooted by `GlobalProtocol` | `GlobalProtocol::new`、node factories/builders、`lint` | Send/Choice/Rec/Continue/Timeout/Fault/Parallel 只有一份真相 |
| local view | derived `LocalProtocol`/`LocalNode` | `GlobalProtocol::project(role)` | 禁止调用者手写第二份 local/choreography step |
| static rejection | typed `ProtocolIssueKind`/`ProtocolLintReport` | `GlobalProtocol::lint(contracts)` | 可稳定覆盖 role、choice knowledge、recursion、recovery、parallel independence |
| normalized execution facts | `ObjectObservation`、`InteractionObservation`、`TimeoutActionObservation`、`NormalizedRun` | provider/workbench Adapter 构造，fact 引用 trace event id | provider 独占 wire-to-logical translation，checker 不解析 frame/label/address；timeout action 不留在 Workbench 二次判定 |
| pure verdict | `ConformanceChecker::evaluate` -> `ConformanceVerdict` | 一个深判定 interface | 同时检查 trace provenance、object authority/value/time 和 LocalProtocol control flow |
| terminal distinction | `ConformanceStatus::{Pass,Fail,Incomplete}` | verdict status/accessors | incomplete/aborted/loss 不冒充 pass，也不与 execution failure/fault outcome混淆 |

## Static Rules

- 所有 identity 非空且有界；contract/protocol/role/recursion/branch identity 均拒绝 duplicate 或 ambiguous。
- `Send` 拒绝 self-send、unknown contract 和空 label。
- `Choice` 的 selector 必须在每个 branch 首次向其他参与者发送不同 label；否则产生 mixed/unknown-choice issue。
- `Rec` body 中同 target 的 `Continue` 前必须经过至少一次 `Send`；拒绝 undefined、shadowed 或 unguarded recursion。
- `Timeout`/`Fault` 必须有非空 main/recovery path；绝对 timeout 只表达 logical duration，不声称 physical clock guarantee。
- `Parallel` branch 的角色集合必须互不相交；需要共享角色的并发必须在外层显式协调。
- projection 只能由 global AST 派生；不公开可独立构造的 mutable local step list。

## Dynamic Rules

- `isoconformance` 不读取 wire payload，不从 `RunEvent.detail` 猜 object/interaction。
- 每个 normalized fact 必须引用 exact trace event id；object/interaction 的 time/domain 与引用 event 一致，object observed time 也必须一致。
- object observation 检查 schema/constraint、producer authority、freshness/timeout/validity 和 lifecycle kind。
- timeout-action observation 以 trigger event/contract 精确关联 temporal violation；matched/missing/mismatch/orphan 由同一 verdict 判定，重复 fact 在 normalization 阶段拒绝。
- interaction observation 按 projected local protocol/control-flow 消费；额外、错序、缺失事实产生 typed violation。
- `Committed` 且无 loss、事实完整、所有检查通过才可 `Pass`。
- `Incomplete` terminal 必须得到 `Incomplete` verdict；`Aborted`、loss 或语义违反得到 `Fail`，但不改写为 `ExecutionFailure`。

## Risks And Open Questions

- 现有 fieldbus/profile 包大量借用 `ObjectBinding`。AR3 必须把这些 DTO 下沉到各过渡 owner 或统一 transitional provider normalization helper；不得把它们迁进 isoconformance。
- 当前 Workbench 有 object/protocol 两个 monitor store。AR3 只迁移其 checker owner 和 verdict provenance；四 read model 与 application reset 继续由 AR6 完成。
- AR3 删除 CH1A 的重复 choreography artifact 并吸收 CH2 的静态 AST目标，但不解除 moonchor executable/backend/live 依赖；CH1B/CH3-CH5 仍按后续阶段处理。
- persistent ProjectDocument/ProjectInspection 的单次编译属于 AR4；AR3 不借机重写工程 schema。

## Implementation Targets

- `isocontract/`: 重写 typed contract kernel、strict codec 和黑盒测试；删除 Lockwire imports、binding/monitor。
- `concord/protocol_ast/`: 重写 closed global/local AST、lint/projection/codec；删除 monitor/observer。
- `concord/choreo_contract/`: 删除。
- `isoconformance/`: 新 module，加入 normalized facts、checker、terminal/incomplete tests。
- `fieldbus_core/*`: 将 binding/normalization 留在 provider/profile 过渡 owner，消费新 checker。
- `isoproject/workbench_*`: 改为消费/投影新 verdict，不复制 checker。
- `compat/contract_conformance_consumer/`: workspace 外 `.mbti`、SemVer、interface version fixture。
- `moon.work`、package-boundary oracle、README/current capability/TASKS：更新依赖和状态。

## Sources

- `docs/architecture/conformance.md`, accessed 2026-07-30: normative ownership and static/dynamic/conformance split.
- `docs/architecture/module-dag.md`, accessed 2026-07-30: target dependencies and deleted modules.
- `docs/architecture/domain-model.md`, accessed 2026-07-30: typed state/result and identity/revision/pin rules.
- `docs/migration/architecture-reset.md`, accessed 2026-07-30: Phase 3 scope and breaking migration rule.
- `docs/adr/0003-module-ownership-and-fieldbus-core-removal.md`, accessed 2026-07-30: delete Observer and duplicate choreography contract.
- `isocontract/pkg.generated.mbti`, accessed 2026-07-30: current public binding/monitor leakage.
- `concord/protocol_ast/pkg.generated.mbti`, accessed 2026-07-30: current linear AST and Observer surface.
- `lockwire/trace/pkg.generated.mbti`, accessed 2026-07-30: terminal RunTrace and exact provenance surface.
