# ADR-0007：Headless Application 与 Workbench

## Status

Accepted — 2026-07-30

## Context

Workbench 已覆盖 project、runner、stream、report、artifact 和 host interface UI，但部分领域逻辑、provider handoff 和 response decode 分散在 server/frontend/feature package。把 Workbench 当作 owner 会阻止 CLI、自动化和其他 host 复用同一生命周期。

## Decision

activation、execution、conformance、reporting、artifact 和 project lifecycle 都由 headless application package 提供。Workbench server 是 composition/transport adapter，frontend 使用 typed `workbench_api` client。

Host discovery、commissioning、runner 分离。顶层 read model 只有 Project、Run、Artifact、Host。composition root 移出 IsoProject，并由 server/executable 显式导入 provider。

## Consequences

- 禁止 runtime endpoint manifest、schema string dispatch 和 generic decode switch；
- frontend 不导入 provider；
- read model 必须携带一致 pin，不能重新编译或判定；
- release unit 分为 isoproject、provider、workbench_api/server/frontend；
- Hurl、lifecycle 和 browser tests 验证 adapter，不定义领域真相。
