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
| `fieldbus_core/moonecat_master_harness/harness.mbt` | MoonECAT provider harness | 暴露 provider-owned descriptor、session binding、live command handoff 与 ownership report，默认不允许 live open，且不依赖 Lockwire 协议语义。 | 采纳 | 这是 D77 MoonBit policy test 的直接数据源。 |
| `fieldbus_core/profinet_master_harness/harness.mbt` | PROFINET provider harness | 暴露 DCP/helper/RT-pcap/root facade handoff，AR 会话语义由上位机分支托管，本分支只保留底层 I/O ownership/handoff。 | 采纳 | 覆盖 Windows/Linux/raw/UDP/pcap provider seam，同时不把 AR 会话拉回本分支。 |
| `fieldbus_core/cmd/main/main.mbt` | `harness-handoffs` | 已把 handoff 输出成 no-live 文本清单，wbtest 只检查关键字符串。 | 采纳 | 新 package 复用同一 canonical line 形状，但把 policy 结果做成 MoonBit report。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| package 边界 | `fieldbus_core/provider_handoff_evidence` | 消费 `fieldbus_core/*_harness` provider-owned 数据 | 组合发生在 `fieldbus_core` provider seam，不把协议栈耦合进 `lockwire/driver`。 |
| schema/policy | `ProviderHandoffEvidenceReport` | `provider_handoff_evidence_report().passes()` | 把 ps1 checker 中不依赖文件系统的 schema、no-live、boundary、count、evidence slot policy 迁入 `.mbt` test。 |
| digest | `stable_lines_digest(...)` | 对 canonical handoff lines 做确定性 digest | 先证明本地 policy 的稳定输出；不声称替代文件 SHA256 或 artifact SHA256。 |
| shell 边界 | `replaces_shell_execution=false`、`replaces_file_sha256=false` | tests 明确断言 | 防止第一轮迁移误删仍需要外部命令、权限、tshark/pcap、实机 I/O 的 ps1 wrapper。 |

## 风险与开放问题
- 第一轮只迁移 provider handoff policy，不解析 JSON 文件，也不计算 SHA256；后续需要为 manifest JSON parser/hash checker 继续拆分。
- `fieldbus_core/cmd/main` 与新 package 暂时各自生成 canonical lines，后续可让 CLI 复用 evidence package，减少重复。
- Windows/Npcap、Linux raw、STM32/ThreadX 的实机动作仍必须保持 `Blocked` 或 shell wrapper，不得由 `.mbt` tests 冒充 live evidence。

## 实现目标
- `fieldbus_core/provider_handoff_evidence/evidence.mbt`：新增 provider handoff evidence report、canonical lines 与 deterministic digest。
- `fieldbus_core/provider_handoff_evidence/evidence_test.mbt`：覆盖 schema/policy、双 provider handoff、digest 稳定性与 no-live 边界。
- `TASKS.md`：回填 D77 第一轮完成证据与剩余边界。

## 来源
- `TASKS.md`，访问日期 2026-07-03：D77 任务描述和用户裁决。
- `scripts/check-provider-harness-handoff-manifest.ps1`，访问日期 2026-07-03：provider manifest checker 的本地 policy 规则。
- `fieldbus_core/moonecat_master_harness/harness.mbt`，访问日期 2026-07-03：MoonECAT provider-owned handoff 数据。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-03：PROFINET provider-owned handoff 数据。
- `fieldbus_core/cmd/main/main.mbt`，访问日期 2026-07-03：`harness-handoffs` no-live 输出形状。
