# TASK-ARCHIVE-WORKFLOW 任务归档与 skill 循环研究

## 范围
- 任务：将 `TASKS.md` 拆成当前未完成任务与归档任务，并补齐 dev-loop 相关 skill 的选择、回填和审计规则。
- 运行阶段：docs/workflow，tooling。
- 证据类别：本地 / workflow / skill。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `Lockwire MVP Backlog` | `Done` 的 `M0-SKELETON` 与 `Open` / `Deferred` / `Blocked` 行在同一个活动 backlog 表中。 | 拒绝原状 | dev-loop 选择下一项时容易把归档证据和当前候选混在一起，用户要求拆成归档或当前未完成任务。 |
| `.codex/skills/dev-loop/SKILL.md` | `One Implementation Iteration` | 只说明读取 `TASKS.md` 并选择下一项，没有要求忽略归档任务，也没有说明 Done 后移动到归档。 | 需要补充 | dev-loop 是本仓库循环入口，必须知道只从 `Current Unfinished Tasks` 选项。 |
| `.codex/skills/task-breakdown/SKILL.md` | `Output Contract`、`Audit And Validation` | 定义了行列和状态语义，但没有规定 `Done` 与未完成任务的物理分区。 | 需要补充 | task-breakdown 负责生成和维护 backlog 结构，必须维护 current/archive 分区。 |
| `.codex/skills/audit-checklist/SKILL.md` | `Review Order`、`PASS/FAIL Rules` | 审计检查状态、证据和列，但没有把 `Done` 留在活动 backlog 视为失败。 | 需要补充 | 防止后续回填时只改状态、不移动归档。 |
| `.codex/workflows/dev-loop.md` | 步骤 2 与 invariant | 保存的工作流说明没有 current/archive 规则。 | 需要补充 | 用户从 workflow 入口调用时应得到同样行为。 |
| `.codex/skills/*/agents/openai.yaml` | `default_prompt` | skill 可见提示未提 archive-aware 行为。 | 需要补充 | `.codex/skills/*.md` 改动后，audit-checklist 要求同步 agent 可见入口，避免 prompt 与技能本体不一致。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 活动任务 | `Current Unfinished Tasks` 只包含 `Open`、`Blocked`、`Deferred`。 | `TASKS.md`、`dev-loop` 选择逻辑。 | 下一轮实现只需扫描一个活动区域，避免 `Done` 干扰。 |
| 归档任务 | `Archived Tasks` 只包含 `Done`，并保留 audit、validation、evidence。 | `TASKS.md`、`audit-checklist`。 | 完成证据仍可追溯，但不再是候选 backlog。 |
| skill 同步 | `dev-loop`、`task-breakdown`、`audit-checklist`、`.codex/workflows/dev-loop.md` 和相关 `agents/openai.yaml` 同步规则。 | `$dev-loop`、`$task-breakdown`、`$audit-checklist`。 | 用户明确要求查看 skill 是否实现并补充；只改 `TASKS.md` 不足以固化循环。 |

## 风险与开放问题
- 本轮是 workflow/docs 变更，不进入 `M1-CORE-P2P` 实现；后续 dev-loop 应从 `Current Unfinished Tasks` 的第一个 `Open` 项继续。
- `.codex/hooks.json` 和 hook 脚本未改动；不需要 hook smoke test，仍需 Markdown/schema 与 skill frontmatter/agents 同步检查。
- `TASKS.md` 的归档表列名使用 `Evidence` 而非 `Acceptance / Blocker`，因为归档行保存完成证据，不再表达待验收条件。

## 实现目标
- `TASKS.md`：新增 `Current Unfinished Tasks` 与 `Archived Tasks`，移动 `M0-SKELETON` 到归档。
- `.codex/skills/dev-loop/SKILL.md`：只从当前未完成任务选项，Done 后移动到归档。
- `.codex/skills/task-breakdown/SKILL.md`：生成和维护 current/archive 分区。
- `.codex/skills/audit-checklist/SKILL.md`：把状态错区作为 FAIL 条件。
- `.codex/workflows/dev-loop.md` 与 `.codex/skills/*/agents/openai.yaml`：同步可见工作流说明。

## 来源
- `TASKS.md`，访问日期 2026-06-26：当前 backlog 结构与 M0 完成证据。
- `.codex/skills/dev-loop/SKILL.md`，访问日期 2026-06-26：dev-loop 入口与回填要求。
- `.codex/skills/task-breakdown/SKILL.md`，访问日期 2026-06-26：任务拆解输出契约。
- `.codex/skills/audit-checklist/SKILL.md`，访问日期 2026-06-26：skill 和 task-breakdown 审计规则。
- `.codex/workflows/dev-loop.md`，访问日期 2026-06-26：保存的 dev-loop playbook。

