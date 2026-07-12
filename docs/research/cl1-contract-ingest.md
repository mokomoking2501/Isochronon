# CL1 Contract Ingest 研究

## 范围
- 任务：为 Object Contract / Protocol Contract 增加本地文本摄取入口，先支持仓库内 JSON/YAML fixture 到 typed builder 的确定性转换。
- 运行阶段：offline/static contract ingest + synthetic trace monitor；不进入 native/live I/O、真实设备或发布阶段。
- 证据类别：本地 `TASKS.md`、架构文档、W-1/W0 代码与研究记录、本地 MoonBit JSON API 先例。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| CL1 backlog | `TASKS.md` `CL1-CONTRACT-INGEST` | 要求 `axis` / `cia402` 对象契约和协议流程可从文本 fixture 装载，并与 typed builder 等价；坏 schema、重复 object id、未知 binding、非法 role 需负例测试。 | 采纳 | 这是本轮验收来源。 |
| Object Contract builder | `isocontract/contract.mbt` | `ObjectContract::make`、`ObjectBinding::make`、`ContractRegistry`、`lint`、`ObjectMonitor` 已可组合出 W-1 示例。 | 采纳 | 文本摄取应落到现有 builder，不重写契约模型。 |
| Protocol AST builder | `concord/protocol_ast/protocol_ast.mbt` | `GlobalProtocol::new().send().with_terminal_label()`、`lint`、`project`、`ProtocolMonitor` 已可覆盖线性流程。 | 采纳 | 文本摄取只负责确定性构造 `GlobalProtocol`。 |
| MoonBit JSON 先例 | `MoonECAT/runtime/esi_json.mbt` | 使用 `moonbitlang/core/json` 的 `@json.parse`、`@json.from_json` 与 `Json` pattern 解码结构化 JSON。 | 采纳 | 本轮可复用 core JSON，不引入外部依赖。 |
| W-1 风险项 | `docs/research/w-1-contract-kernel.md` | YAML/JSON ingest 未进入 W-1 MVP；真实 payload schema/range 与完整 Protocol AST 留后续。 | 采纳边界 | CL1 只补文本摄取，不实现 payload 解码、Choice/Rec/Timeout/Fault。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Object Contract JSON ingest | `parse_contract_registry_json(text)` | `mokomoking2501/isocontract` | JSON fixture 能表达对象数组和 binding 数组，适合审计 `.mbti` 公共 API。 |
| Object Contract YAML ingest | `parse_contract_registry_yaml(text)` | `mokomoking2501/isocontract` | 只支持仓库 fixture 子集：`key: value` 行、`---` 分隔、重复 `binding:` 行。 |
| Protocol JSON ingest | `parse_global_protocol_json(text)` | `mokomoking2501/concord/protocol_ast` | 将 `protocol_id`、`messages[]`、`terminal_labels[]` 转为现有 builder。 |
| Protocol YAML ingest | `parse_global_protocol_yaml(text)` | `mokomoking2501/concord/protocol_ast` | 只支持 `protocol_id:`、重复 `message:` 与 `terminal_label:` 行，避免提前实现完整 YAML。 |
| 自动入口 | `parse_*_text(text)` | 两个包各自提供 | 根据首个非空字符选择 JSON 或 YAML，方便 fixture 使用。 |

## 风险与开放问题
- YAML parser 是仓库 fixture 子集，不是通用 YAML；若后续需要完整 YAML schema，应单独立任务或引入审计过的解析器。
- `ObjectBinding` 尚未具备 index/subindex/channel/key 字段；CL1 不提前解决，继续留给 `CL2-BINDING-PRIMITIVES`。
- Protocol AST 仍是线性消息序列；`Choice` / `Rec` / `Timeout` / `Fault` 不在本轮范围。
- 本轮不读取 `MoonECAT/` 或 `profinet_master/` 子仓库文件，不提交本地协议资产目录。

## 实现目标
- `isocontract/ingest.mbt`：新增 JSON/YAML/text 摄取函数、局部错误类型和 fixture 子集解析 helper。
- `isocontract/contract_test.mbt`：覆盖 axis JSON/YAML 等价、坏 schema、重复 object id、未知 binding。
- `concord/protocol_ast/ingest.mbt`：新增 JSON/YAML/text 摄取函数和局部错误类型。
- `concord/protocol_ast/protocol_ast_test.mbt`：覆盖 protocol JSON/YAML 等价、非法 role/self-send、未知 object lint。
- `moon.pkg` / `pkg.generated.mbti`：为 JSON import 与 public API 变更更新。
- `TASKS.md`：完成后归档 CL1，保留后续 CL2/CL3/CL4 等 Open 顺序。

## 来源
- `TASKS.md`，访问日期 2026-06-27：`CL1-CONTRACT-INGEST` 验收。
- `docs/Isochronon-architecture.md`，访问日期 2026-06-27：§4 清单③与 §7 W-1 对 YAML/JSON ingest 的要求。
- `docs/research/w-1-contract-kernel.md`，访问日期 2026-06-27：W-1 builder、lint、monitor 现状与 ingest 风险项。
- `docs/research/w0-cia402-profile.md`，访问日期 2026-06-27：W0 profile 对 Object Contract / Protocol AST 的复用边界。
- `MoonECAT/runtime/esi_json.mbt`，访问日期 2026-06-27：MoonBit core JSON 解析先例。
