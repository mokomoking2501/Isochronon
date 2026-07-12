# E5C8 工程工作台调试报告生成与导出研究

## 范围

- 任务：把 E3 `report_route` 与 E4 offline `CommissioningReport` 接入现有 workbench，在 deterministic runner 终态后生成 project revision / source session 绑定的 immutable report，提供 process-local 有界历史和文本下载。
- 运行阶段：engineering/workbench report control plane；消费本地 deterministic runner、runtime observation、Object Contract monitor 与 E4 commissioning skeleton，不进入 DCP、Connect、PrmEnd、AppReady、RT、alarm 或 release 协议阶段。
- 证据类别：本地架构、本地 MoonBit 实现、本机 sibling `profinet` 参考、native localhost HTTP/Hurl；不需要外部网络资料。
- 非目标：不执行 provider command，不打开 NIC，不读取或写入真实 artifact package，不生成 pcap/tshark、真实 timing、设备互操作、认证或板级 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E3 run plan | `isoproject/plan/plan.mbt` | 每个 profile 已声明 `report_route`、observer report 与 run report artifact，计划 digest 可确定复现。 | 采纳 | report owner 应消费当前工程生成的 E3 plan，而不是在 workbench 另造 plan 元数据。 |
| E4 commissioning skeleton | `isoproject/commissioning/commissioning.mbt` | `CommissioningReport` 聚合 plan/evidence slots，`passes_offline_acceptance()` 固定 no-live 边界，`to_text()` 生成稳定文本；当前没有 JSON、runtime verdict、history 或 HTTP export。 | 采纳离线基线并扩展 workbench snapshot | E4 继续拥有计划/evidence slot 语义；E5C8 只绑定实际本地 runner/runtime/contract 状态，不修改 E4 的完成定义。 |
| E5C3A runtime | `isoproject/workbench_runtime/` | 当前 snapshot/evidence 记录 project/source/session/sequence、task verdict、artifact counts 与 unverified provenance。 | 采纳 | report 必须校验这些字段与 runner 一致，不能只看到 terminal runner 就生成撕裂快照。 |
| E5C3B1 runner | `isoproject/workbench_runner/` | runner resource 记录 project revision、source session、实际执行、scenario/project contract verdict、runtime/monitor sequence 和 no-live flags。 | 采纳 | 它是 report generation 的 lifecycle anchor；只接受已形成正 runtime/monitor sequence 与完整 contract evaluation 的 `completed` / `failed` 且 `actual_runner_executed=true`；内部 task failure 若缺终态 snapshot，保持 not-ready。 |
| E5C4 contract monitor | `isoproject/workbench_contract_monitor/` | resource 记录 source/session/runtime/monitor sequence、coverage、violations、timeout actions 与 `trace_source_verified=false`。 | 采纳 | report 应保存 Object Contract verdict，但不得把 runner-reported trace 升格为 verified。 |
| E5C6 project state | `isoproject/workbench_backend/server.mbt` | project activation 原子重建 runtime/contract/runner store；revision 防止旧 stream/request 污染新工程。 | 采纳并加入 report store reset | report history 属于当前 project revision；activation 后旧 history 不应继续出现在 active workbench。 |
| E5C7 shared/Hurl | `isoproject/workbench_shared/`、`isoproject_workbench_frontend/`、`isoproject/workbench_backend/api.hurl` | 25 endpoint contract、typed write DTO、JS-target builder、backend status gate 与 stateful Hurl 已有单一 owner。 | 采纳 | 新 report GET/POST/export 必须进入同一编译期 contract，不回退到 browser/backend 手写 route/status。 |
| 本机 PROFINET workspace | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a` 的 `profinet_master_backend/shared/contract.mbt`、`server/main.mbt` | `BaselineReport` 是 shared 枚举驱动的静态 offline analyze resource，没有 project revision、runtime session、bounded history 或 download lifecycle。 | 采纳 shared operation owner，拒绝静态 report 直接复用 | 可复用其 shared/backend/frontend 分层；E5C8 必须补 IsoProject 特有的状态一致性与 immutable history。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Report owner | `mokomoking2501/isoproject/workbench_report` | backend composition root、unit tests | target-independent store 依赖 E4/runner/runtime/contract typed resources，不依赖 native HTTP 或 DOM。 |
| Generation request | `WorkbenchCommissioningReportGenerateRequest` | shared JS builder、backend parser、report store | 显式携带 `project_id`、`project_revision`、`source_session_id`，避免按钮对 stale UI state 生成报告。 |
| Snapshot | `WorkbenchCommissioningReport` | collection JSON、export text、Reports UI | 保存 E4 plan/evidence slots及 runner/runtime/contract verdict；所有 trust/live flags原样保持 false。 |
| Consistency gate | project/revision/session/source/runtime/monitor 全字段校验 | `WorkbenchCommissioningReportStore::generate` | 防止从不同 polling 时刻拼出资源撕裂的报告；not-ready 与 stale-context 必须区分 422/409。 |
| Idempotency/history | 同一 session + runtime/monitor sequence 返回既有 report；16-entry FIFO | POST generate、GET collection | 浏览器重试不增加 report；多 runner session 可审计，慢 UI consumer 不影响 store。 |
| Export | `GET /api/commissioning/reports/export?project_revision=R&sequence=N&source_session_id=S` | backend text response、browser download、PowerShell smoke | 三元上下文先匹配 retained report，再返回 deterministic `isoproject.workbench.commissioning-report-export.v1` 文本和 attachment header；revision/session 不匹配返回 409，避免 activation 后相同 sequence 串报告，不写服务器文件。 |
| Shared API | collection GET、generate POST、export GET | 28-entry endpoint manifest、backend typed dispatch、browser `apiFetch`、Hurl | method/path/media/schema/status 继续只有一个编译期 owner。 |
| UI | Reports monitor tab + Generate/Download | existing workbench shell | 复用现有 project/runner refresh state；显示 offline verdict、session/revision/digest/evidence counts 和 unverified boundary。 |

## 风险与开放问题

- `actual_runner_executed=true` 只证明本地 deterministic scenario function 运行；报告必须使用 `offline-pass` / `offline-fail`，不得命名为 live commissioning complete。
- E4 `CommissioningReport` 的 plan seed 使用当前 runner seed，使 plan digest 与具体 report session 可复现；报告不得引入 wall clock，否则相同输入无法幂等。
- runtime、evidence、contract 与 runner resource 需在 backend 单次调用内读取并全字段交叉校验；若 producer 正在变化，应返回 `stale-context` 或 `not-ready`，不能生成部分报告。
- history 是 backend process-local 且 project activation reset；本轮不承诺磁盘持久化、跨重启恢复或真实 artifact package。
- export endpoint 的 query 不进入 shared path 常量；shared lookup 继续剥离 query，browser 只通过 contract path 加结构化 query。

## 实现目标

- `isoproject/workbench_report/`：report/evidence projection、generation outcome、16-entry store、idempotency、deep-copy collection 与 deterministic export tests。
- `isoproject/workbench_shared/{contract,requests}.mbt`：3 个 report endpoints 与 generate DTO/parser/validator；JS frontend 安装 typed builder。
- `isoproject/workbench_backend/{server,frontend}.mbt`：composition/reset、typed handlers/status/download、Reports tab/generate/download lifecycle。
- `isoproject/workbench_backend/api.hurl`：empty collection、invalid/validation/stale/not-ready、missing export 与 no-live contract gate。
- `scripts/workbench-backend-api-smoke.ps1`：actual runner completion 后 201 generate、200 idempotent、download header/text、history 与 activation reset。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 process-local offline report 语义、验证与剩余 live blockers。

## 来源

- `docs/Isochronon-architecture.md` §1、§4、§5.1、§7，访问日期 2026-07-11：engineering/runtime 分层、trace/diagnostics/project management 与 commissioning artifact。
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-11：`CommissioningFlow`、`EvidenceSlot`、`RunArtifact` 与 headless/workbench 边界。
- `isoproject/plan/plan.mbt`、`isoproject/commissioning/commissioning.mbt`，访问日期 2026-07-11：E3 report route、plan digest、E4 evidence slot 与 deterministic text owner。
- `isoproject/workbench_{runtime,runner,contract_monitor,project_document}/`、`isoproject/workbench_backend/`，访问日期 2026-07-11：当前 project revision、source session、sequence、verdict、reset 与 HTTP/UI lifecycle。
- `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，访问日期 2026-07-11：检查 `profinet_master_backend/shared/contract.mbt`、`profinet_master_backend/server/main.mbt`、`profinet_master_frontend/app/main.mbt` 的 shared offline report operation；该 checkout 无 `origin` remote。
