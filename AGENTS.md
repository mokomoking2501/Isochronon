# Isochronon Agent Notes

## Workflow

- Start implementation turns with `TASKS.md`.
- Use `.codex/skills/dev-loop` for task intake, research, implementation, audit, validation, and backfill.
- Do not mark a task `Done` without research evidence when needed, implementation, audit `PASS`, validation commands, and `TASKS.md` backfill.

## Project Shape

- Existing design docs live under `docs/`.
- Generated research notes for this repository live under `docs/research/` and use Chinese headings/prose while preserving file names, commands, package paths, and code symbols.
- Isochronon is the MoonBit workspace/framework root, represented by `moon.work`.
- `lockwire/` is the first workspace member module, named `mokomoking2501/lockwire`; package paths below it are `mokomoking2501/lockwire/core`, `mokomoking2501/lockwire/clock`, and so on.

## MoonBit

- Keep top-level MoonBit declarations in `///|` blocks.
- Prefer small package-local files.
- Run `moon check`, targeted `moon test` where possible, `moon fmt`, and `moon info` after code or public API changes.
- Treat `pkg.generated.mbti` diffs as public API evidence.
