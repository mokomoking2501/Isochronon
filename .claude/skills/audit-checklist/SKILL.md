---
name: audit-checklist
description: Review implementation diffs for this PROFINET MoonBit repository with fresh eyes. Use after any code or docs change and before marking TASKS.md items done, especially for protocol stage correctness, tests, generated interface churn, live-validation claims, and checklist backfill.
---

# Audit Checklist

> Paths: `TASKS.md`, `AGENTS.md`, `docs/`, `References/` live under `profinet_master/`. The auditor subagent is defined at `.claude/agents/auditor.md`.

Use this skill after implementation and before any task is marked done.

## Fresh-Eyes Mode

When subagent tools are available, delegate this audit to an isolated reviewer (see the `auditor` agent at `.claude/agents/auditor.md`) with only:

- The task/spec or research note.
- The diff.
- Relevant validation output.
- Relevant checklist entries.

Do not pass the implementer's intended rationale unless the audit explicitly needs it. If subagents are not available, re-read the diff from scratch and lead with findings.

## Review Order

1. Task fit: Does the diff actually solve the requested task and avoid unrelated refactors?
2. Stage fit: Is the PROFINET stage correctly classified?
3. Protocol shape: Are packet fields, status words, lengths, byte order, timeouts, and state transitions defensible?
4. Package/API boundary: Are public types and functions in the right package, and are `.mbti` changes intended?
5. CLI surface: If command behavior changed, were help text, dispatch, parser, examples, and tests updated?
6. Tests: Is coverage at the right level: unit, white-box, fixture/replay, native, or live?
7. Validation: Were `moon check`, targeted tests, `moon info`, and `moon fmt` run as appropriate?
8. Docs/state: Were `TASKS.md` and relevant docs/checklists updated with evidence and blockers?
   - Are `Open` / `Blocked` / `Deferred` rows under `Current Unfinished Tasks`, and are `Done` rows moved to `Archived Tasks` with evidence?
   - If research cloned or used an external reference repository under `References/`, does the note record URL, commit/tag, access date, local path, concrete inspected source files, and adopted/rejected behavior?
9. Hook/skill surface: If `.claude/` files changed, were `.claude/settings.json` hooks, hook scripts, skill frontmatter, and workflow docs validated or explicitly marked not runnable?
10. Task breakdown: If backlog rows were added or reordered, does each row preserve source coverage, required columns, dependency order, and correct `Open` / `Blocked` / `Deferred` / `Done` status?
11. Generated Markdown language: Are new task/research Markdown titles, headings, table headers, and durable prose written in Chinese, while preserving stable ASCII file names, code symbols, commands, and protocol constants?

## PASS/FAIL Rules

Return `FAIL` if any of these are true:

- A task is marked done without audit, validation, or backfill.
- A live behavior claim lacks live device or packet evidence.
- A Connect/PrmEnd/AppReady/RT failure is diagnosed at the wrong stage.
- A CLI command changed without matching help, dispatch, and tests.
- A public API changed but `.mbti` impact was not reviewed.
- `moon test` passed but warning cleanup was requested and `moon check` was not inspected.
- `.claude/settings.json` hooks or hook scripts changed without at least JSON/script smoke tests.
- A project skill changed with invalid frontmatter.
- An implementation relies on an external cloned reference repository without research evidence naming the clone URL, commit/tag, local `References/...` path, inspected files, and adopted/rejected behavior.
- Task-breakdown changes add or reorder backlog rows without required columns, source-to-task coverage, blocker wording for missing physical evidence, or an explicit no-dropped-source-bullets explanation.
- A generated backlog item is marked `Done` without existing implementation, audit, validation, and checklist evidence.
- `TASKS.md` leaves a `Done` row in `Current Unfinished Tasks` or leaves an `Open` / `Blocked` / `Deferred` row only in `Archived Tasks`.
- New generated `docs/research/<task-slug>.md` or task placeholder Markdown uses English section headings instead of the Chinese project template.

Return `PASS` only when no blocking findings remain.

## Task-Breakdown Validation

For pure `TASKS.md`, Markdown, workflow, or skill-instruction changes, do not require `moon test`. Review documentation/schema evidence instead:

- `git diff --check`
- skill frontmatter validation when `.claude/skills/` changed
- required backlog columns: `Status / ID / Scope / Reference or Trigger / Target / Acceptance / Blocker`
- active/archive split: `Current Unfinished Tasks` contains unfinished rows, `Archived Tasks` contains `Done` rows with evidence
- source bullets mapped, merged, marked duplicate, or rejected with reason
- missing hardware, packet capture, long-run soak, credentials, or external references kept `Blocked`
- generated task/research Markdown uses Chinese headings and table headers such as `范围`, `现有实现综述`, `抽象与接口提案`, `实现目标`, and `来源`
- cloned-reference evidence when applicable: URL, commit/tag, access date, local `References/...` path, concrete inspected source paths, and adoption/rejection reasons

Run MoonBit validation only when `.mbt`, `.mbtx`, `moon.pkg`, `moon.mod`, C stubs, or generated interfaces changed.

## Output Format

```md
## Audit Result: PASS|FAIL

### Findings
- Severity: file:line - issue and impact

### Required Fixes
- ...

### Validation Reviewed
- Command: result summary

### Backfill Reviewed
- `TASKS.md`: updated / not needed / missing
- docs checklist: updated / blocked / missing
```
