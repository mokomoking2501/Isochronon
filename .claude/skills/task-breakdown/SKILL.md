---
name: task-breakdown
description: Decompose project architecture, plan, pitfalls, lessons, acceptance, or checklist Markdown into durable Chinese TASKS.md backlog items. Use when design docs need to be turned into implementation-sized tasks before the dev loop selects work.
---

# Task Breakdown

> Paths: `TASKS.md`, `AGENTS.md`, `docs/` live under `profinet_master/`. Bare names like `dev-loop`, `audit-checklist` mean: invoke that skill by name.

Use this skill before `dev-loop` selects an implementation item when the user points at an architecture/plan document, when `TASKS.md` has no suitable `Open` item, or when new docs imply work that is not represented in the tracked backlog.

## Inputs

Read `TASKS.md` first, then inspect the user-specified source docs. If none are specified, scan likely planning sources:

- `docs/*plan*.md`
- architecture, roadmap, pitfalls, lessons, pending, acceptance, and checklist docs
- relevant `docs/research/*.md` notes when they contain unresolved risks or implementation targets

Do not infer live-device completion from static docs. Treat hardware, packet capture, multi-device, or long-run soak requirements as blockers unless the source doc includes concrete evidence.

## Output Contract

Update `TASKS.md` with backlog rows that include at least:

| Status | ID | Scope | Reference / Trigger | Target | Acceptance / Blocker |
| --- | --- | --- | --- | --- | --- |

Use the existing table names and column style when possible. In this repository, write new backlog scopes, references, acceptance notes, blockers, and durable task prose in Chinese. Keep status words, IDs, commands, file paths, symbols, and protocol constants in their original spelling. If a new backlog is needed, add a short Chinese source note above it that names the input docs and date.

Maintain the `TASKS.md` split:

- `Current Unfinished Tasks`: all `Open`, `Blocked`, and `Deferred` rows. The dev loop selects the next implementation item only from this section.
- `Archived Tasks`: all `Done` rows, with audit result, validation commands, and evidence preserved in the row.
- When converting an `Open` item to `Done`, move the row into `Archived Tasks` instead of leaving it in the active backlog.

Statuses:

- `Open`: implementation-sized work that can start now with local/static evidence.
- `Blocked`: work whose next acceptance step needs hardware, packet capture, credentials, external services, or missing source material.
- `Deferred`: future-path work whose owning feature does not exist yet.
- `Done`: only for work already implemented, audited, validated, and backed by existing checklist evidence.

## Decomposition Rules

1. Classify each item by runtime or project stage before assigning priority:
   DCP, Endpoint Mapper, Connect, PrmEnd, AppReady, RT exchange, alarm path, release, docs/workflow, or tooling.
2. Split tasks so one dev-loop iteration can produce a reviewable diff, focused tests, and specific docs backfill.
3. Preserve dependencies explicitly. Earlier protocol stages and shared abstractions come before later RT/alarm behavior.
4. Keep acceptance concrete: name expected fields, commands, tests, packet evidence, or checklist rows.
5. Keep blockers concrete: name the missing device, pcap, live run, external reference, or future implementation path.
6. Do not silently drop source bullets. Either create a task, merge it into a named task, mark it duplicate/already covered, or explain why it is not actionable.
7. Avoid broad bucket tasks such as "finish RT". Prefer scoped rows like "decode DataStatus bits in RT summaries".

## Research Placeholders

When a task is non-trivial and no research note exists, create one of these:

- `docs/research/README.md` if the repo lacks a research index.
- `docs/research/<task-id>.md` as a lightweight placeholder for the future implementation pass.

Placeholder notes should contain only durable Chinese scaffolding:

```md
# <任务 ID> <中文标题> 研究

## 范围
- 来源文档：
- 阶段：
- 所需证据：

## 开放问题
- ...
```

Do not fill implementation claims into placeholders without actually researching the code/spec/reference material.

## Audit And Validation

Run `audit-checklist` after adding or reordering backlog items. For pure task-breakdown changes, validation is documentation validation, not MoonBit runtime validation:

- `git diff --check`
- confirm every new row has the required columns
- confirm active rows are under `Current Unfinished Tasks` and `Done` rows are under `Archived Tasks`
- confirm source bullets were mapped, merged, marked duplicate, or explicitly rejected
- confirm `Blocked` is used when physical evidence is missing
- confirm no row is marked `Done` without existing audit, validation, and checklist evidence

`moon test` is not required for pure `TASKS.md` / Markdown / skill workflow changes. Run MoonBit validation only if code, package metadata, or generated interfaces changed.
