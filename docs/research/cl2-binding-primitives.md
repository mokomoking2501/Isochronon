# CL2 Binding Primitives 研究

## 范围
- 任务：扩展 `isocontract` binding AST，使 CoE/PDO/SDO/key expression binding 具备 `index`、`subindex`、`channel`、`key` 等结构字段，并把对象类型、direction、authority、freshness、deadline lint 接进契约层。
- 运行阶段：offline/static contract lint + synthetic trace monitor；不进入 native/live I/O、真实设备或发布阶段。
- 证据类别：本地架构文档、本地 W0/CL1 研究记录、当前 MoonBit 源码与 generated `.mbti`。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| CL2 backlog | `TASKS.md` `CL2-BINDING-PRIMITIVES` | 要求 CoE/PDO/SDO/key expression binding 有结构字段，并把能力向量/对象类型 lint 接进契约层。 | 采纳 | 这是本轮验收来源。 |
| 架构 Object Contract | `docs/Isochronon-architecture.md` §1.2、§6 | `binding` 示例明确需要 `ethercat.type/index/subindex` 与 `zenoh.key`；binding 合法性应由能力向量和对象语义判定。 | 采纳 | 本轮先落字段和本地 lint，不实现完整能力向量表。 |
| W0 风险项 | `docs/research/w0-cia402-profile.md` | `ObjectBinding` 没有 `index/subindex`，所以 W0 同时维护 `Cia402CoeBinding` 数据表和 trace label binding。 | 采纳 | CL2 应减少这种双重表达，让 profile 直接生成结构化 `ObjectBinding`。 |
| CL1 ingest | `isocontract/ingest.mbt`、`docs/research/cl1-contract-ingest.md` | JSON/YAML fixture 子集已能生成 `ObjectBinding`，但只覆盖 label、direction、kind、authority 和 parent object override。 | 采纳并扩展 | 新字段应进入 JSON/YAML fixture 子集，保持 typed builder 与 fixture 等价测试。 |
| 当前 lint | `isocontract/contract.mbt` | 已覆盖重复 object id、未知 binding object、空 label、负 timing、read_only command、payload digest range。 | 采纳并扩展 | 继续放在 `ContractRegistry::lint`，避免新增 validator 包。 |
| MoonBit IDE 工具 | `moon ide outline isocontract`、`moon ide outline fieldbus_core\profile_cia402` | 当前 workspace 下 `moon ide outline isocontract` 报 IDE JSON metadata 解析错误；`fieldbus_core\profile_cia402` 报找不到 package。 | 记录限制 | 本轮改用源码和 `.mbti` 审计；不把 IDE 工具失败当作代码失败。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Binding 结构字段 | 在 `ObjectBinding` 直接新增 `index : UInt?`、`subindex : Byte?`、`channel : String`、`key : String` | `mokomoking2501/isocontract` public struct + `ObjectBinding::make` optional 参数 | 保持现有 `ObjectBinding` 所有权和构造入口，旧 trace label binding 默认字段为空，不破坏 W-1/CL1。 |
| Fieldbus binding lint | `lint_binding_shape` 按 `BindingKind` 校验结构字段 | `ContractRegistry::lint` | `CoeSdo` 要求 `index/subindex`；`EtherCatPdo` / `CanopenPdo` 要求 `index/subindex/channel`；`ZenohKey` 要求 `key`。 |
| 对象类型 lint | `lint_object_shape` 校验 Command/Signal/Event 的 direction、authority、freshness/deadline | `ContractRegistry::lint` | 先以本地对象语义落地：Command 要显式 authority 且有 `valid_for_ns` 或 `deadline_ns`；Signal/Event 要有 freshness/deadline；Command/Signal/Event binding 方向受限。 |
| CiA 402 profile | 移除 `Cia402CoeBinding` 到 trace label binding 的字段丢失，直接生成带 `index/subindex/channel` 的 `ObjectBinding` | `fieldbus_core/profile_cia402` | `cia402_coe_bindings()` 不再需要和 `ObjectBinding` 分裂表达 index/subindex。 |
| Ingest 扩展 | JSON 支持 `index/subindex/channel/key`；YAML row 支持 `index=...`、`subindex=...`、`channel=...`、`key=...` 命名 token | `isocontract/ingest.mbt` | 保持 CL1 fixture 子集，不实现完整 YAML，同时让结构化 binding 可从文本装载。 |

## 风险与开放问题
- 本轮只实现最小本地能力 lint，不建立完整 `CapabilityVector` 类型或跨协议路径选择；完整能力向量仍留给后续总线接入和 fabric 任务。
- `channel` 先采用稳定文本值，如 `sdo`、`rxpdo`、`txpdo`、`canopen-rpdo`；不提前枚举所有协议通道。
- `key` 只作为 key expression 文本字段并做非空 lint，不实现 zenoh key grammar parser。
- 本轮不读取或提交 `MoonECAT/`、`profinet_master/` 子仓库内容；真实协议适配包仍留给后续 `CL4`。

## 实现目标
- `isocontract/contract.mbt`：扩展 `ObjectBinding` 字段和 `ObjectBinding::make`，新增 binding shape 与对象类型/timing/authority lint。
- `isocontract/ingest.mbt`：解析 JSON/YAML fixture 中的 `index`、`subindex`、`channel`、`key`。
- `isocontract/contract_test.mbt`：覆盖 CoE/PDO/key binding 正例和缺字段负例，以及 Command/Signal/Event direction、authority、freshness、deadline 负例。
- `fieldbus_core/profile_cia402/profile_cia402.mbt`：让 `cia402_coe_bindings()` 直接返回结构化 `ObjectBinding`，消除 profile 内部重复 binding AST。
- `fieldbus_core/profile_cia402/profile_cia402_test.mbt`：更新 CiA 402 fixture 等价测试，审计 index/subindex/channel。
- `pkg.generated.mbti`、`TASKS.md`：更新 public API 证据与 CL2 归档证据。

## 来源
- `TASKS.md`，访问日期 2026-06-27：`CL2-BINDING-PRIMITIVES` 验收。
- `docs/Isochronon-architecture.md`，访问日期 2026-06-27：§1.2 Object Contract binding 字段与 §6 包布局中的 `binding_ast`。
- `docs/research/w0-cia402-profile.md`，访问日期 2026-06-27：W0 风险项记录 `ObjectBinding` 缺少 `index/subindex`。
- `docs/research/cl1-contract-ingest.md`，访问日期 2026-06-27：CL1 文本 fixture 子集边界。
- `isocontract/contract.mbt`，访问日期 2026-06-27：当前 Object Contract、binding 与 lint 实现。
- `fieldbus_core/profile_cia402/profile_cia402.mbt`，访问日期 2026-06-27：当前 `Cia402CoeBinding` 与 `to_object_binding` 双重表达。
