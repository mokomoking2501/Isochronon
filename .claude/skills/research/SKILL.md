---
name: research
description: Research references for PROFINET or MoonBit project tasks before implementation. Use when a task needs local source analysis, specification lookup, upstream/reference implementation comparison, web or MCP research, and a Chinese Markdown output that separates concrete existing implementations from reusable abstraction/interface proposals.
---

# Research

> Paths: `TASKS.md`, `AGENTS.md`, `docs/`, `References/` live under `profinet_master/`. Research notes go to `profinet_master/docs/research/<task-slug>.md`.

Use this skill before implementing protocol, RT, CLI, or architecture work that depends on external behavior, specs, reference implementations, or non-obvious local precedent.

## Source Order

1. Read `TASKS.md`, `AGENTS.md`, relevant docs, and current code paths first.
2. Prefer existing repository references under `References/` when available. Do not create the misspelled `Refernces/` directory.
3. Use `moon ide outline`, `peek-def`, `find-references`, and `doc` for MoonBit symbols before broad text search.
4. Search the web, attached MCP sources, or external repositories only when local material is missing, stale, or insufficient.
5. During research recording, external reference repositories may be cloned under `References/<stable-slug>/` or a topic subdirectory when the reference implementation is central to the task. `git clone` requires approval/escalation because it uses network access; do not clone into the implementation package tree.
6. Record every adopted source with path or URL, date accessed, and the exact behavior or abstraction extracted. For cloned repositories, also record the clone URL, checked-out commit hash or tag, local `References/...` path, and concrete source file paths inspected.

## Required Output

Write the research note to `docs/research/<task-slug>.md` unless the user asks for a read-only answer. The file name may keep the stable ASCII task ID, such as `rt-008-monotonic-ms.md`, but the Markdown title, headings, table headers, and durable prose must be Chinese. Keep implementation facts and abstraction choices separate.

Use this shape:

```md
# <任务 ID> <中文标题> 研究

## 范围
- 任务：
- 运行阶段：
- 证据类别：本地 / 规范 / 参考实现 / Web / MCP / 实机

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |

## 风险与开放问题
- ...

## 实现目标
- `path/file.mbt`：预期修改
- `path/file_test.mbt`：预期覆盖

## 来源
- `path/or/url`，访问日期 YYYY-MM-DD：简短说明
- 克隆参考仓库时：`References/<stable-slug>`，URL `<clone-url>`，commit/tag `<hash-or-tag>`，访问日期 YYYY-MM-DD：已检查 `path/in/repo`
```

## Extraction Rules

- Use Chinese for generated task/research Markdown. Keep protocol constants, command names, file paths, symbol names, status fields, and exact packet terms in their original spelling.
- Separate "what existing implementations do" from "what abstraction this repo should expose".
- Classify PROFINET work by stage: DCP, Endpoint Mapper, Connect, PrmEnd, AppReady, RT exchange, alarm path, release.
- Do not treat offline fixtures, static parsing, or synthetic frames as live validation.
- When comparing source implementations, capture names, state machines, packet fields, timeout defaults, and error/status handling.
- Treat cloned reference repositories as research evidence only until their concrete source paths and behavior are inspected and cited in the note.
- When proposing an interface, name the package owner, public/private boundary, CLI impact, and generated `.mbti` impact.
- If a reference is rejected, keep the rejection reason. Rejections are useful audit evidence.
