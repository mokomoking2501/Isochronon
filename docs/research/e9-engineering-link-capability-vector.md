# E9 工程链路能力向量研究

## 范围
- 任务：把架构 v3.3/v3.5 的五分量能力向量落实到 `IsoProject.DeviceNode`，贯穿 ingest、lint、canonical document、E3 plan 和 workbench inspection。
- 运行阶段：target-independent engineering declaration/offline inspection；不探测 NIC、provider 或设备，不把声明当成真实能力证据。
- 证据类别：本地架构文档、本地 MoonBit 模型与现有 capability skeleton、本地 workbench shared/backend/Hurl 构架。
- 非目标：不修改 Lockwire 介质实现，不运行 PROFINET/MoonECAT/zenoh，不完成 Object Contract registry 的跨包能力 lint，不生成 pcap/tshark 或时序实测。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon 架构 | `docs/Isochronon-architecture.md` §1.1 | 能力向量固定为 single initiator、bounded delay、total order delivery、partition possible、clock sync guarantee；E2 强度、包络、分区故障和绝对时间分支均读取分量，不读取协议名。 | 采纳 | 这是 E9 的领域 owner；工程模型必须显式携带五分量。 |
| Object Contract 绑定规则 | `docs/Isochronon-architecture.md` §1.2、§4③ | hard deadline/bounded freshness 需要 bounded path；physical clock/absolute branch 需要 physical sync 或显式 clock bridge。 | 部分采纳 | 本轮可对 `Application → TaskConfig → DeviceNode` 的 hard deadline 与 `clock_domain=physical` 做真实工程 lint；Object Contract registry 解析仍留后续 owner。 |
| 当前工程模型 | `isoproject/IsoProject.mbt` | `DeviceNode` 只有 family/provider/runtime target/parent；`IsoProject::lint()` 不知道链路能力，E3 plan digest 也不会随能力变化。 | 扩展 | 当前状态与“能力向量驱动”架构不一致。 |
| E2 ingest | `isoproject/ingest/ingest.mbt` | JSON device object 和 YAML-like `device:` row 均可解析；缺字段可在 parse 或 lint 阶段区分；duplicate lint 在 ingest owner 聚合。 | 采纳并扩展 | JSON 使用 nested `capabilities`；YAML row 追加五个 optional column，缺失向量进入 lint，不按 family 推断。 |
| project document lifecycle | `isoproject/workbench_project_document/` | active/preview/import 使用 canonical JSON 和 digest，成功 activation 绑定 revision 并重置 project-dependent stores。 | 采纳并扩展 | canonical JSON 必须完整序列化向量，detached import roundtrip 才不会丢语义。 |
| E3 run plan | `isoproject/plan/plan.mbt` | plan canonicalize profiles/tasks/apps/providers，但不保留 device capability；能力变化不会改变 text/digest。 | 扩展 | 新增 canonical `RunDeviceCapabilityPlan`，让运行计划记录声明而不执行它。 |
| Lockwire fabric skeleton | `lockwire/sim/fabric.mbt` | `FabricCapabilities` 已有五个 Bool 加 background-load，其中 clock sync 只有 Bool。 | 拒绝直接复用，采纳命名 | Bool 无法区分 none、HLC causal、SYNC window、physical；且工程模型不能依赖具体介质包。 |
| zenoh mirror skeleton | `fieldbus_core/zenoh_mirror/zenoh_mirror.mbt` | 声明 partitionable、unbounded、unordered、not hard realtime，但缺 single initiator 和 clock tier。 | 作为对照，不直接依赖 | 证明现有协议局部 capability 形状分散；E9 先建立工程级统一类型，后续 adapter 可显式映射。 |
| E8/shared/Hurl | `isoproject/workbench_project_validation/`、`workbench_shared/`、`workbench_backend/api.hurl` | feature-owned DTO、typed canonical gate、revision-bound GET、frontend state write 和 lifecycle 已形成稳定模式。 | 采纳 | E9 workbench 继续使用同一 shared/backend/Hurl 构架，不复制 raw JSON schema。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 时钟同步档位 | `ClockSyncGuarantee::{NoSync,Causal,Windowed,Physical}` | `mokomoking2501/isoproject` | 保留架构表的无同步、HLC 因果、SYNC 窗口和 DC/物理钟差异；稳定 `label()` 用于 ingest/document/plan/API。 |
| 五分量声明 | `LinkCapabilityVector` | `DeviceNode.capabilities : LinkCapabilityVector?` | `None` 明确表示缺失声明；不引入猜测性默认值，现有构造器仍可创建供 lint 检查的 invalid project。 |
| 派生义务 | `e2_strength()`、`envelope_kind()`、`partition_faults_required()`、`absolute_time_allowed()` | model/plan/workbench | 所有派生只读分量，避免 UI/plan 再按协议字符串 match。 |
| 工程 lint | capability counts/issues + task/device compatibility | `IsoProject::lint()` | 缺向量、deadline task 绑定 unbounded device、physical clock task 绑定非 physical sync 均进入稳定 issue/code/count。 |
| 文档 ingest | nested JSON + appended YAML columns | `isoproject/ingest`、`workbench_project_document` | canonical JSON 始终写全；YAML-like 保持旧 row 前六列并在其后追加五分量和 clock tier。 |
| 运行计划 | `RunDeviceCapabilityPlan` | `isoproject/plan` | plan text/digest 显式绑定 device vector 和 derived obligations，但保持 `no_live_io=true`。 |
| 工作台资源 | `WorkbenchCapabilityMatrixResource` | `isoproject/workbench_capability_matrix` | 按 device 展示五分量、derived E2/envelope/partition/clock、task/app bindings 和 lint issues；typed predicate 重算派生值与计数。 |
| HTTP/UI | `GET /api/project/capabilities` + Capabilities tab | shared/response/backend/frontend | 与 active project id/revision 原子绑定；不读取 provider/NIC，不声称 observed/verified。 |

## 风险与开放问题
- `DeviceNode.capabilities` 是有意的 public API 变化；所有 fixture/constructor/copy/canonical writer 必须审查，`moon info` 作为证据。
- `ClockSyncGuarantee::Windowed` 不等于 physical absolute clock；本轮 `absolute_time_allowed()` 只接受 `Physical`，显式 clock bridge 尚未建模。
- task deadline 是当前工程模型可用的 hard timing proxy；完整 Object Contract max-age/deadline/source-clock 与路径能力 lint 需要在可解析 asset registry owner 中另拆后续任务，不能在 E9 伪造。
- capability declaration 是 contract，不是现场事实；workbench 固定 `capability_observed=false`、`capability_verified=false`、`live_evidence_claim=false`。
- schema 变化会改变 canonical project digest、run plan digest 和 frontend gzip；Hurl/lifecycle 必须覆盖 preview→activate、detached import 和 revision 1→2→3→4。
- browser runtime 若仍不可用，只报告 Node/Hurl/lifecycle 与静态 responsive gate，不声称截图、像素或交互验收 PASS。

## 实现目标
- `isoproject/IsoProject.mbt`、`IsoProject_test.mbt`：新增能力类型、fixture、derived methods、lint counts/issues 和 task/device compatibility。
- `isoproject/ingest/`：解析 nested JSON/YAML-like capability，补 roundtrip、缺失、unbounded deadline、physical clock tests。
- `isoproject/workbench_project_document/`：canonical JSON/copy/summary 保留能力向量。
- `isoproject/plan/`：新增 canonical device capability plan、text/digest 和顺序/变化回归。
- `isoproject/workbench_project_validation/`：接纳新增 lint code/count，保持 E8 resource boundary。
- `isoproject/workbench_capability_matrix/`：新增 revision-bound capability resource、typed predicate 与 white-box tests。
- `isoproject/workbench_shared/`、`workbench_response_boundary/`、`workbench_backend/`、frontend：新增 shared endpoint、typed decode、backend projection、Capabilities tab 和一致性校验。
- `scripts/check-workbench-frontend-bundle.ps1`、`scripts/workbench-backend-api-smoke.ps1`、`workbench_backend/api.hurl`：扩展 deterministic bundle 和完整 lifecycle gate。
- `isoproject/README.mbt.md`、`TASKS.md`：记录能力声明边界、验证和后续 Object Contract/live blocker。

## 来源
- `docs/Isochronon-architecture.md` §1.1、§1.2、§4③、§6.2，访问日期 2026-07-11：五分量定义、派生机制和绑定合法性。
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-11：DeviceTree、TaskConfig、RuntimeProfile 工程编排边界。
- `isoproject/IsoProject.mbt`、`isoproject/ingest/ingest.mbt`、`isoproject/workbench_project_document/`、`isoproject/plan/plan.mbt`，访问日期 2026-07-11：当前模型、ingest、canonical document 和 plan 缺口。
- `lockwire/sim/fabric.mbt`，访问日期 2026-07-11：本地 Bool capability skeleton 和命名参考。
- `fieldbus_core/zenoh_mirror/zenoh_mirror.mbt`，访问日期 2026-07-11：本地 zenoh capability 对照及 hard-realtime 禁止语义。
- `isoproject/workbench_project_validation/`、`isoproject/workbench_shared/`、`isoproject/workbench_backend/api.hurl`，访问日期 2026-07-11：feature-owned typed resource/shared/Hurl/lifecycle 模式。
