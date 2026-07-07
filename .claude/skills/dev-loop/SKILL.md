---
name: dev-loop
description: Run this repository's persistent task-breakdown, research, implementation, audit, validation, and TASKS.md backfill loop. Use when the user asks to continue project work, execute a workflow, process the next open task, or turn planning docs into work.
---

# Dev Loop

> Paths: `TASKS.md`, `AGENTS.md`, `docs/`, `References/` live under `profinet_master/` (the protocol-library member). The root `CLAUDE.md` covers the UI members (`profinet_master_backend/`, `profinet_master_frontend/`).
> Bare names like `research`, `impl-conventions`, `audit-checklist`, `task-breakdown` mean: invoke that skill by name.

Use this skill as the orchestrator. It composes `task-breakdown`, `research`, `impl-conventions`, and `audit-checklist`.

## Loop Invariants

- Read `TASKS.md` at the start of every loop.
- Do not mark an item done before implementation, audit, validation, and backfill are complete.
- Keep `TASKS.md` split into `Current Unfinished Tasks` and `Archived Tasks`: `Open` / `Blocked` / `Deferred` stay current; `Done` rows move to archive with evidence.
- Keep research output, implementation changes, audit findings, and task-state updates distinct.
- Write generated research notes to `docs/research/<task-slug>.md` and task placeholder Markdown in Chinese; keep stable ASCII file names, code symbols, commands, and protocol constants unchanged.
- During research recording, external reference repositories may be cloned under `References/` when existing local material is insufficient. Capture clone URL, commit/tag, local path, access date, inspected source paths, and adopted/rejected behavior before implementation.
- Treat task breakdown as Phase 0: convert architecture or planning docs into `TASKS.md` before selecting implementation work.
- Preserve blocked status when hardware, packet capture, or external evidence is missing.
- Prefer a real isolated audit subagent when available; otherwise run the audit checklist after rebuilding context from the diff and task text.

## Phase 0: Task Intake

Use `task-breakdown` before implementation selection when the user points at architecture, roadmap, plan, pitfalls, lessons, acceptance, or checklist docs; when `TASKS.md` has no suitable `Open` item; or when source docs imply work that is missing from the backlog.

1. Read `TASKS.md`.
2. Read the source docs, usually `docs/*plan*.md`, architecture docs, pitfalls/lessons, pending, acceptance, and checklist docs.
3. Add or update backlog rows with `Status / ID / Scope / Reference or Trigger / Target / Acceptance / Blocker`.
4. Create `docs/research/README.md` or `docs/research/<task-id>.md` placeholders only when they help the next implementation pass.
5. Audit with `audit-checklist`.
6. Validate with Markdown/schema checks such as `git diff --check`; `moon test` is not required for pure task-list changes.

## One Implementation Iteration

1. Select item:
   - Read `TASKS.md`.
   - Pick the user-specified item, or the next open item.
   - Select only from `Current Unfinished Tasks`; ignore `Archived Tasks` except as historical evidence.
   - If `TASKS.md` contains a named backlog such as `RT/AR Follow-up Backlog`, prefer the first `Open` item there over vague `Next` prose.
   - Identify affected docs and validation level.
2. Research:
   - Use `research`.
   - Write `docs/research/<task-slug>.md`.
   - Produce both `现有实现综述` and `抽象与接口提案`.
   - If a reference repository was cloned under `References/`, record its URL, commit/tag, local path, access date, and inspected files in the research note.
3. Plan:
   - List files to edit, tests to add, and docs/checklists to update.
   - State non-goals and live-validation limits.
4. Implement:
   - Use `impl-conventions`.
   - Keep edits scoped to the package and task.
5. Audit:
   - Use `audit-checklist`.
   - If `FAIL`, fix findings and repeat implementation plus audit.
6. Validate:
   - Run `moon check` or `moon check --output-json`.
   - Run targeted tests, then broader `moon test` when appropriate.
   - Run `moon info` and `moon fmt` before handoff when MoonBit code or public API surfaces changed.
7. Backfill:
   - Update `TASKS.md` with status, evidence, commands, and next tasks.
   - When a task reaches `Done`, move it from `Current Unfinished Tasks` to `Archived Tasks` and preserve audit plus validation evidence.
   - Update `docs/live-regression-checklist.md`, `docs/protocol-feature-acceptance.md`, or related docs when affected.
   - For RT/AR work, keep `docs/rt-pitfalls-and-lessons.md`, `docs/protocol-feature-pending.md`, and `docs/rt-clock-plan.md` aligned when the change alters diagnosis, acceptance, or clock semantics.
   - Add newly discovered tasks instead of silently dropping scope.
8. Handoff:
   - Report changed files, validation commands, audit result, and remaining blockers.

## Repeat Policy

After a `PASS`, return to step 1 only if the user asked to process multiple tasks or continue until the queue is empty. Otherwise stop with a concise handoff.
