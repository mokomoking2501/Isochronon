---
name: impl-conventions
description: Apply this repository's implementation conventions for MoonBit, PROFINET protocol stages, CLI surfaces, tests, generated interfaces, and docs. Use when implementing or refactoring code after research or when a task must stay aligned with AGENTS.md, TASKS.md, and live-regression checklist expectations.
---

# Implementation Conventions

> Paths: `AGENTS.md`, `TASKS.md`, checklists, and `docs/` live under `profinet_master/`. The protocol library, CLI, and FFI are all under `profinet_master/`; see its `CLAUDE.md` for layering details.

Use this skill when changing project code or docs after a task has been scoped.

## Before Editing

1. Read `AGENTS.md`, `TASKS.md`, and the relevant checklist or research note under `docs/`.
2. Identify the package boundary by locating the nearest `moon.pkg`.
3. Use `moon ide` navigation before adding new public names:
   - `moon ide outline <dir-or-file>`
   - `moon ide peek-def <symbol>`
   - `moon ide find-references <symbol>`
   - `moon ide doc <query>`
4. State whether the change is offline/static, simulation/replay, native live I/O, or live hardware validation.

## Code Rules

- Keep MoonBit source in `///|` blocks.
- Prefer package-local edits and existing local helpers over new abstractions.
- Put public concrete types in the package that owns the user-facing API.
- Keep native I/O in native-gated files and C stubs; keep pure protocol logic target-agnostic.
- Use `derive(Debug)` and `to_repr(...)` for diagnostics; avoid new `derive(Show)` unless display text is the API.
- For stable behavior, prefer `assert_eq` or `assert_true(pattern is Pattern(...))`; use snapshots for broad structured output.

## CLI Change Surface

When adding or changing a CLI command, update all matching surfaces:

- Implementation, usually `cmd/main/rpc_connect.mbt` or `cmd/main/main.mbt`.
- Help text.
- Dispatch `match`.
- White-box or black-box coverage.
- README/docs/checklist examples when behavior is user-facing.

## PROFINET Runtime Rules

- Classify failures by stage before editing: Endpoint Mapper, Connect, PrmEnd, AppReady, RT exchange, alarm path, release.
- If Connect fails, do not first blame RT write logic.
- Do not mark alarm, RT, or multi-device behavior done without observed device or on-wire evidence.
- Keep blocked hardware validation explicitly blocked in docs.

## Validation

Use the smallest useful loop while editing, then finish with:

```powershell
moon check
moon test
moon info
moon fmt
```

For warning work, use `moon check --output-json`; `moon test` can pass while warnings remain. Inspect `.mbti` diffs after `moon info` and report whether public API changed.
