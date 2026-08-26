# ECAT2-R3B2F：Current Boundary 文档同步研究

## Scope

- Task：在R3B2提交后复核所有现时架构/状态文档，修正仍把Workbench verification launch列为缺口的
  stale current-boundary声明；保留R3/R3B1历史研究和完成记录中的阶段事实。
- Runtime stage：文档与任务状态收口；不改变application、HTTP、provider或hardware runtime。
- Evidence class：当前tracked code、R3B2 commit `e78de54`、browser/Hurl/lifecycle/validation记录。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| R3B2 implementation | `workbench_api`、`workbench_server`、frontend | 第15个`EtherCatVerifyRun`、pre-listen exact registration、server-owned launch与terminal read model已提交 | Adopt | current boundary必须反映已提交代码 |
| R3B2 acceptance | `docs/research/ecat2-r3b2-workbench-verification-action.md`、`TASKS.md` | Hurl/lifecycle与Edge extension browser click均PASS，5个Incomplete、0 claim | Adopt | 区分已闭合Workbench seam与未闭合live evidence |
| current status | `docs/status/current-capabilities.md` | 仍写十四个action、R3B2 launch尚缺 | Replace | 与HEAD和TASKS直接矛盾 |
| decision ledger | `docs/architecture/decision-ledger.md` E09 | 仍把active-project/server authority/HTTP/UI交给未来R3B2 | Replace | 裁决实现状态过期 |
| R3/R3B1 research and task rows | `docs/research/ecat2-r3-*`、`TASKS.md` R3/R3B1 | 记录各自完成时只有14 actions或R3B2仍是后续 | Preserve | 这是阶段快照，不是current capability声明 |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| current Workbench fact | default disabled + explicit special selector | current capabilities/architecture | 同时表达安全默认值与已闭合launch seam |
| verification evidence | deterministic no-live terminal bundle | status/decision text | 不把5个Incomplete和0 claim升级为live proof |
| remaining V1 boundary | fresh live permit/capture/output oracle/device run | current gap column | 保持R3B2与实机evidence分层 |
| history | immutable stage snapshot | research/old task completion prose | 避免机械重写历史验收语境 |

## Risks And Open Questions

- “R3B2完成”只表示Workbench application/HTTP/UI/browser纵切闭合；不能把no-live Native fixture称为
  Npcap live producer、physical-output verification或Class B evidence。
- `backend matrix`中的“full-run live producer/evidence尚缺”仍正确，不应因Workbench launch而删除。
- browser后端现在可用不自动解除E5VBV等其他独立visual task；它们需要各自fresh页面/viewport/screenshot验收。

## Implementation Targets

- `docs/status/current-capabilities.md`：更新current project/workbench与终局缺口。
- `docs/architecture/decision-ledger.md`：E09 implementation status纳入R3B2。
- `docs/architecture/real-backend-and-assurance.md`：把R3B2从未来职责改为已闭合no-live seam。
- `TASKS.md`：记录docs-only follow-up、审计与验证。

## Sources

- root commit `e78de54`，访问日期2026-08-26：R3B2 implementation与docs/TASKS closure。
- `docs/research/ecat2-r3b2-workbench-verification-action.md`，访问日期2026-08-26：audit、all-target、
  Hurl/lifecycle与browser evidence。
- `docs/status/current-capabilities.md`、`docs/architecture/decision-ledger.md`、
  `docs/architecture/real-backend-and-assurance.md`，访问日期2026-08-26：stale current declarations。
