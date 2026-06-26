# RESEARCH-REFERENCE-CLONE-SKILL 研究参考仓库与 docs 目录流程研究

## 范围
- 任务：补充 research/dev-loop/audit skill，使研究记录阶段允许在 `References/` 下克隆参考仓库，并要求留下可审计证据。
- 任务补充：统一仓库文档根目录为 `docs/`，研究记录固定写入 `docs/research/`。
- 运行阶段：研究记录、审计、任务回填、额外 skill 提交。
- 证据类别：本地 / skill / 工作流 / 任务状态。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 本仓库 research skill | `.codex/skills/research/SKILL.md` | 要求先读 `TASKS.md`、`AGENTS.md`、相关 docs 与代码，偏好本地 references，并记录来源。 | 采纳并扩展 | 研究阶段已有来源优先级，只缺少外部 reference clone 的落点、审批和证据格式。 |
| 本仓库 dev-loop skill | `.codex/skills/dev-loop/SKILL.md` | 将任务拆解、研究、实现、审计、验证、`TASKS.md` 回填串成循环。 | 采纳并扩展 | reference clone 属于 research 证据，应在循环入口和 research 子步骤中显式要求。 |
| 本仓库 audit checklist | `.codex/skills/audit-checklist/SKILL.md` | 对 `.codex/` skill 变更、`agents/openai.yaml`、任务 current/archive 规则做审计。 | 采纳并扩展 | 需要把缺少 URL、commit/tag、本地路径、检查文件和采纳/拒绝理由列为 FAIL 条件。 |
| 本仓库忽略规则 | `.gitignore` | `References/` 已被忽略。 | 采纳 | 参考仓库可留在工作区作为研究材料，但不进入提交。 |
| 本仓库文档目录 | `docs/` | 设计文档和研究记录统一放在 `docs/` 下。 | 采纳 | 避免旧单数目录与 `docs/` 双路径导致后续 skill 写错位置。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 参考仓库落点 | 固定使用 `References/<stable-slug>/`，避免 `Refernces/` 拼写漂移。 | `$research` Source Order。 | 与 `.gitignore` 一致，避免把外部仓库混入 MoonBit workspace。 |
| 网络与 git clone | 只有本地材料不足时才 clone，并在执行 `git clone` 前申请网络/权限审批。 | `$research` 与 dev-loop research 阶段。 | 当前环境网络受限，必须把审批要求写入流程。 |
| 研究证据 | 记录 URL、commit/tag、访问日期、本地路径、具体检查文件、采纳/拒绝行为。 | 研究 note 的 `来源` 和 `现有实现综述`。 | 让后续 audit 能复现参考依据，而不是只看到“参考了某仓库”。 |
| 审计规则 | 实现依赖 cloned reference 但缺少证据时 `FAIL`。 | `$audit-checklist` PASS/FAIL Rules。 | 防止外部代码成为不可追踪的隐藏输入。 |
| 文档根目录 | 固定使用 `docs/`，研究记录使用 `docs/research/`。 | `$research`、`$dev-loop`、`$task-breakdown`、auditor prompt。 | 与用户要求一致，降低路径漂移风险。 |

## 风险与开放问题
- `git clone` 可能需要网络和凭据；流程只允许在需要时申请审批，不把 clone 作为默认动作。
- `References/` 被 `.gitignore` 忽略，提交中只能保存研究记录和 skill 规则，不能依赖未提交目录作为唯一证据。
- 克隆仓库可能更新；研究记录必须固定 commit hash 或 tag，避免后续引用漂移。

## 实现目标
- `.codex/skills/research/SKILL.md`：补充 `References/` clone 允许条件、审批要求和证据格式。
- `.codex/skills/dev-loop/SKILL.md`：在循环不变量和 research 子步骤中要求记录 cloned reference 证据。
- `.codex/skills/audit-checklist/SKILL.md`：加入 cloned reference 审计项和 FAIL 条件。
- `.codex/skills/impl-conventions/SKILL.md`：同步 `docs/` 文档根目录，避免后续实现阶段读取旧目录。
- `.codex/agents/auditor.md`：补充 cloned reference 证据检查，避免 isolated audit 漏掉 `References/` 来源。
- `docs/`：承载旧单数目录下的设计文档与研究记录。
- `.codex/skills/*/agents/openai.yaml`：同步 agent 默认提示，避免 skill 改动后提示过期。
- `.codex/workflows/dev-loop.md`：同步 saved workflow 中的 research 路径和 reference clone 规则。
- `TASKS.md`：将本次流程补丁作为归档完成项记录 audit 与校验证据。

## 来源
- `.codex/skills/research/SKILL.md`，访问日期 2026-06-26：研究来源优先级和输出模板。
- `.codex/skills/dev-loop/SKILL.md`，访问日期 2026-06-26：dev-loop research/audit/backfill 流程。
- `.codex/skills/audit-checklist/SKILL.md`，访问日期 2026-06-26：skill 变更与任务状态审计规则。
- `.gitignore`，访问日期 2026-06-26：确认 `References/` 已被忽略。
- `AGENTS.md`，访问日期 2026-06-26：确认本仓库文档目录约定已统一为 `docs/`。
