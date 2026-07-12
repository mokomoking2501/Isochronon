# E11 Protocol Session 角色能力绑定 lint 研究

## 范围
- 任务：把 `Application.protocol_session_assets` 引用的真实 Concord `GlobalProtocol` 解析为工程级 session，并以显式 `ProtocolRoleBinding` 将协议角色绑定到 project device；结合 E10 Object Contract 与 E9 capability 校验每条消息边。
- 运行阶段：target-independent engineering declaration/static analysis；不执行编舞、ProtocolMonitor、provider、runner、source symbol 或 NIC。
- 证据类别：本地架构文档、本地 Concord AST/Object Contract/engineering model、现有 E8-E10 workbench typed/Hurl/lifecycle 模式。
- 非目标：不扩展 GlobalProtocol 为完整 choice/timeout/fault AST；不按 role 名、device family、protocol 名或 source path 猜设备；不证明运行时 session、链路 capability 或 live evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon 架构 | `docs/Isochronon-architecture.md` §1.2、§1.3、§4 | Protocol Contract 负责角色顺序，Object Contract 负责 payload/timing/safety，跨能力边的合法性必须 lint；接入清单要求协议流程、projection、monitor 与对象绑定同时可审计。 | 采纳 | E11 的角色、消息对象和 capability 验收直接来自该边界。 |
| Concord owner | `concord/protocol_ast/protocol_ast.mbt` | `GlobalProtocol` 保存 ordered messages/terminal labels，可 project/lint/monitor；`axis_authority_protocol()` 有 controller/drive 四条消息，但无工程 role→device mapping。 | 扩展 copy，不扩 AST 语法 | 静态 catalog 需要 defensive copy；E11 不借机实现架构尚未落地的 choice/timeout。 |
| Protocol ingest | `concord/protocol_ast/ingest.mbt` | JSON/YAML 可摄取 protocol/message/terminal label，role 为空时 parse 拒绝。 | 保留 | E11 消费 typed protocol，不另造文本 parser。 |
| 工程模型 | `isoproject/IsoProject.mbt` | Application 只有 protocol asset id 数组；full lint 只检查 asset 是否存在，无法验证真实 protocol、roles 或 edge。 | 扩展 | role binding 属于 application engineering declaration。 |
| E10 Object Contract assessment | `isoproject/object_contract_binding/assessment.mbt` | package/symbol catalog defensive copy、asset/device multiplicity、object timing/clock→device capability、canonical typed gate 已闭合。 | 复用模式并暴露唯一 registry copy | Protocol lint 必须用 application 的真实 object registries解析 message.object_id，不能复制默认 fixture 或猜 source。 |
| E3/E7 plan | `isoproject/plan/plan.mbt`、`workbench_run_plan/resource.mbt` | plan/digest 与 typed run-plan 已携带 object assessment，保持 offline/no-live。 | 扩展 | protocol assessment 必须进入同一 plan identity 与 declaration validity。 |
| Workbench wire | `workbench_shared`、`workbench_response_boundary`、backend/frontend/Hurl/lifecycle | 38 endpoints、18 served state resources、feature-owned DTO/FromJson、revision/project epoch gate 与 deterministic bundle 已稳定。 | 完整复用 | E11 新增第 39 个 endpoint 与第 19 个 state resource，不走 raw JSON 旁路。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| role declaration | `ProtocolRoleBinding { protocol_asset_id, role, device_id }` | `Application.protocol_role_bindings`、JSON nested array、YAML-like `protocol_role` row | application/session 是 role binding owner；单独 YAML row 避免继续膨胀七列 application row。 |
| defensive protocol copy | `GlobalProtocol::copy()` | protocol catalog/tests | messages/terminal arrays 是 mutable；catalog 必须不泄漏调用方数组。 |
| explicit protocol catalog | `ProtocolContractAssetCatalog` | 新 `isoproject/protocol_session_binding` | exact `package_id+symbol` 注册 typed GlobalProtocol；default 仅登记现有 `mokomoking2501/concord|axis_authority_protocol`。 |
| object registry composition | `ObjectContractAssetCatalog::registry_for` + combined registry | protocol assessment | 只从 application 已声明 object-set assets 中组合 lint 输入；unknown/ambiguous catalog 继续由 E10 issue owner 报告。 |
| session assessment | `ProtocolSessionCapabilityAssessment` | full lint/E3/workbench | 展平 session、role 与 message edge，输出稳定 counts/status/issues；所有 composite key 长度前缀编码。 |
| edge legality | message→object + role devices | assessment | object `Authority::Role` 约束 sender；bounded/physical requirement 同时检查 sender/receiver device vectors，不按协议标签推断。 |
| activation gate | full `lint_ingested_project` 合并 E11 issues | preview/activate/project validation | invalid role/session/edge 必须在 exact digest activation 前被阻断。 |
| workbench | `WorkbenchProtocolSessionResource` / `GET /api/project/protocol-sessions` | shared/backend/typed frontend Protocols tab | revision-bound 静态 inspection；显示 sessions、roles、edges、issues，不执行 monitor。 |

## 风险与开放问题
- 当前 `GlobalProtocol` 是线性 ordered-message MVP，没有 choice/timeout/fault edge contract；E11 只检查当前真实 AST，不伪造绝对时间 branch 语义。后续 AST 扩展可沿同一 assessment 增加 branch capability lint。
- E9 capability 是 device/path declaration，不是观测值；message edge 同时检查两个 role device 是保守工程门禁，不证明真实端到端网络。
- `ReadOnly` Object Contract 允许 source role 发送 Signal/Event；只有 `Authority::Role(name)` 强制 sender role 等于 name，避免把只读 telemetry 错判为无人可发送。
- application 可引用多个 object registries；message object id 必须在组合 registry 中唯一。missing/duplicate object id 稳定拒绝，不按 binding label 猜 object。
- role binding target key 必须长度前缀编码，避免合法 `|` 字符造成 application/session/role/device 复合键碰撞。
- Browser runtime 若不可用，只报告 Node/bundle/Hurl/lifecycle 与静态 responsive gate，不声称截图、像素或点击 PASS。
- 所有 source/provider/capability observed/verified/execution/NIC/evidence 字段保持 false；真实 provider session 仍由 E5C3B2/E5V 承接。

## 实现目标
- `concord/protocol_ast/protocol_ast.mbt`、tests：新增 defensive `GlobalProtocol::copy()`。
- `isoproject/IsoProject.mbt`、ingest/document/tests：新增 `ProtocolRoleBinding`、JSON/YAML-like 摄取、canonical/copy 与 fixture。
- `isoproject/object_contract_binding/assessment.mbt`：公开唯一 registry defensive lookup。
- `isoproject/protocol_session_binding/`：protocol catalog、session/role/edge assessment、stable issue、canonical/no-live predicate 与反例测试。
- full lint/project validation/document/plan/run-plan：接入 counts/issues、activation gate、text/digest 与 typed nested assessment。
- `isoproject/workbench_protocol_sessions/`、shared/response/backend/frontend：新增 revision-bound resource、39th endpoint 与 Protocols view。
- Hurl/lifecycle/bundle/README/TASKS：覆盖 weak/missing/authority mismatch、revision 1→4、19 state resources、cleanup 与 residual。

## 来源
- `docs/Isochronon-architecture.md` §1.2、§1.3、§4，访问日期 2026-07-11：Object/Protocol Contract 职责、role/session、能力边 lint 与六件套验收。
- `concord/protocol_ast/protocol_ast.mbt`、`ingest.mbt`，访问日期 2026-07-11：真实 GlobalProtocol、projection、lint、monitor 与文本摄取 owner。
- `isocontract/contract.mbt`，访问日期 2026-07-11：axis Object Contract timing/clock/authority 与 registry lint。
- `isoproject/IsoProject.mbt`、`ingest/ingest.mbt`、`workbench_project_document/document.mbt`，访问日期 2026-07-11：Application/asset/full-lint/activation/canonical document 边界。
- `docs/research/e10-object-contract-capability-binding-lint.md`、`isoproject/object_contract_binding/`，访问日期 2026-07-11：显式 catalog、capability assessment、typed no-live gate 与 collision-safe key precedent。
- `isoproject/workbench_shared/`、`workbench_response_boundary/`、`workbench_backend/api.hurl`，访问日期 2026-07-11：shared endpoint、typed browser state 与 localhost black-box gate。
