# Dev Loop Workflow (reference playbook)

> This file is a human-readable playbook, not an executable Claude Code `Workflow` script
> (those are JS). The runnable form of this loop is the `dev-loop` skill in
> `.claude/skills/dev-loop/SKILL.md`. Keep the two in sync when the loop changes.

Use this playbook when the user asks for the persistent project loop.

0. Phase 0 task intake: if the user points at architecture/plan/pitfalls/lessons/acceptance/checklist docs, or if `profinet_master/TASKS.md` has no suitable `Open` item, use the `task-breakdown` skill to convert source docs into `TASKS.md` backlog rows before implementation selection.
1. Read `profinet_master/TASKS.md`.
2. Select the explicit user task or the next open item from `Current Unfinished Tasks`; treat `Archived Tasks` as historical evidence only.
3. Use the `research` skill and write `profinet_master/docs/research/<task-slug>.md`. If existing local material is insufficient, approved reference repositories may be cloned under `profinet_master/References/`; record clone URL, commit/tag, access date, local path, inspected files, and adopted/rejected behavior in the research note.
4. Implement with the `impl-conventions` skill.
5. Audit with the `audit-checklist` skill; prefer an isolated subagent using the `auditor` agent (`.claude/agents/auditor.md`) when available.
6. On audit `FAIL`, fix findings and repeat implementation plus audit.
7. On audit `PASS`, run validation and update `TASKS.md` plus affected docs/checklists.
8. Stop after one item unless the user asked to continue through the queue.

Task-breakdown output rows must include `Status / ID / Scope / Reference or Trigger / Target / Acceptance / Blocker`. Split tasks to one dev-loop iteration, order by dependency/stage, and mark missing hardware or packet evidence as `Blocked`.

Keep `TASKS.md` split into `Current Unfinished Tasks` and `Archived Tasks`. `Open`, `Blocked`, and `Deferred` rows stay current; `Done` rows move to archive with audit and validation evidence.

Generated task and research Markdown must use Chinese titles, headings, table headers, and durable prose. Keep stable ASCII file names such as `rt-008-monotonic-ms.md`, command names, symbol names, and protocol constants unchanged. Reference clones stay under `References/` and should remain research evidence, not hidden implementation inputs.

Invariant: no `Done` status without research evidence when needed, implementation, audit `PASS`, validation, and backfill. For pure task-breakdown changes, validation means Markdown/schema checks and a no-dropped-source-bullets audit; `moon test` is not required unless MoonBit code changed.

Hooks: `.claude/settings.json` registers `SessionStart`, `PostToolUse`, and `Stop` hooks (PowerShell scripts under `.claude/hooks/`). If Stop is blocked, either perform the missing audit/validation/backfill or explicitly state why `TASKS.md` is not needed for that turn; the next Stop attempt passes via `stop_hook_active`.
