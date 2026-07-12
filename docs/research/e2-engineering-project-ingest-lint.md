# E2 Engineering Project Ingest Lint 研究

## 范围
- 任务：为 E1 `IsoProject` typed model 增加仓库 fixture 子集文本摄取与 lint。
- 运行阶段：headless/offline 工程模型；不替代 `moon.work`、`moon.mod` 或 live commissioning。
- 证据类别：本地代码先例与本地测试；不包含真实 I/O、协议栈 live run 或外部格式生态。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E1 工程模型 | `isoproject/IsoProject.mbt` | 已提供 `IsoProject`、`DeviceTree`、`Application`、`TaskConfig`、`LibraryRegistry`、`RuntimeProfile` 和静态 lint。 | 采纳 | E2 应只把文本 fixture 映射到 typed model，不复制工程语义。 |
| Object Contract ingest | `isocontract/ingest.mbt` | 支持 JSON 与 YAML-like key/value 子集，错误用 `suberror`，测试验证 typed builder 等价与 lint 负例。 | 采纳 | 这是当前仓库最接近的轻量 fixture 摄取模式。 |
| Protocol AST ingest | `concord/protocol_ast/ingest.mbt` | 支持自动识别 JSON/YAML-like 文本，避免完整 YAML 依赖。 | 采纳 | E2 同样只需要稳定 fixture 子集，不需要通用配置语言。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 子包边界 | `mokomoking2501/isoproject/ingest` | `parse_iso_project_text/json/yaml` | root package 保持 typed model，解析细节放在工具子包。 |
| 格式范围 | JSON object + YAML-like repeated rows | fixture / tests | 覆盖工程树、runtime profile、task、application、asset、provider slot，不引入完整 YAML 生态。 |
| lint 扩展 | `lint_ingested_project` | ingest tests / 后续 plan | E1 lint 已覆盖 binding；E2 只补重复 id 这类文本摄取常见错误。 |
| no-live 边界 | 文本只生成 model | README / tests | 不解析 NIC、不开设备、不替代 provider harness evidence。 |

## 风险与开放问题
- YAML-like 子集不是完整 YAML；多值字段使用 `|` 分隔，行字段使用逗号分隔。
- `lint_ingested_project` 是 E2 子包 wrapper，不改变 E1 `IsoProject::lint()` 的 public 语义。
- 当前不做文件 I/O、schema version negotiation 或 IDE 工程导入。

## 实现目标
- `isoproject/ingest/moon.pkg`：新增子包依赖 root `mokomoking2501/isoproject`、`json`、`string`。
- `isoproject/ingest/ingest.mbt`：新增 JSON/YAML-like parser 与 ingest lint wrapper。
- `isoproject/ingest/ingest_test.mbt`：覆盖 typed builder 等价、JSON/YAML auto-detect、重复 id、缺 task、缺 runtime profile、未知 library/provider、非法 binding。
- `isoproject/README.mbt.md`：记录 ingest 子包边界。
- `TASKS.md`：归档 E2 并记录验证命令。

## 来源
- `TASKS.md`，访问日期 2026-07-02：E2 验收项。
- `isoproject/IsoProject.mbt`，访问日期 2026-07-02：E1 typed model 与 lint 行为。
- `isocontract/ingest.mbt`，访问日期 2026-07-02：JSON/YAML-like ingest 先例。
- `concord/protocol_ast/ingest.mbt`，访问日期 2026-07-02：文本自动识别与轻量 key/value 先例。
