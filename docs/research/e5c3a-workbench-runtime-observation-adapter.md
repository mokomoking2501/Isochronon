# E5C3A workbench runtime observation adapter 研究

## 范围
- 任务：在 E5C2 workbench 之上建立 runner-fed runtime observation seam，使外部 runner 能提交 typed task snapshot、diagnostic event 与 artifact fact，backend 保存当前态，browser 轮询展示。
- 运行阶段：engineering workbench runtime observation/control-plane；不进入 PROFINET Connect/PrmEnd/AppReady/RT exchange，也不执行 EtherCAT/Lockwire live I/O。
- 证据类别：本地模型 / 本地参考仓库 / native HTTP smoke / 浏览器交互。
- 非目标：本轮不绑定真实 Lockwire/MoonECAT/PROFINET runner，不实现 WebSocket/SSE，不测真实周期/jitter，不读 artifact 文件或 SHA256，不打开 NIC，不把 request 字段升级为 verified/live evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| IsoProject task model | `isoproject/IsoProject.mbt` | `TaskConfig` 已定义 task id、runtime profile、configured `period_ns`/`deadline_ns`、priority 与 clock domain；fixture `iso.demo.axis` 有 task `fast-cycle`。 | 采纳 | runtime observation 必须以工程 task inventory 为 authority，拒绝 unknown/duplicate/missing task。 |
| E3 run/test plan | `isoproject/plan/plan.mbt` | `RunProfilePlan` 记录 profile/task/artifact route 与 `live_io_required`，但 `may_execute_live_io=false`；plan 是 deterministic static artifact。 | 采纳边界 | observation 可引用 profile/task 配置，不能把 plan 当运行态。 |
| E4 commissioning | `isoproject/commissioning/commissioning.mbt` | `CommissioningEvidenceStatus` 用 `present`/`missing`/`blocked` 区分 artifact slot，并显式保存 live/pcap/device blocker。 | 采纳状态口径 | runtime evidence view 应区分 reported/missing/blocked 与 verified，不能用路径存在声明真实证据。 |
| E5C1 read model | `isoproject/workbench_view/view.mbt` | project/task JSON 只投影 configured model；task 固定 `runtime_status=not-observed`、`live_observed=false`。 | 保留并组合 | E5C3A 新 snapshot 独立于配置 resource，browser 按 task id 合并显示，避免修改配置事实。 |
| E5B/E5C2 backend/browser | `isoproject/workbench_backend/server.mbt`、`frontend.mbt` | localhost native server 提供 same-origin JSON、5 秒 fetch timeout、typed action response；没有可变 runtime state。 | 扩展 | 增加 package-owned store 与 GET/POST route，复用 no-store/timeout/error lifecycle。 |
| PROFINET oscilloscope backend | 本机 sibling Git workspace `C:\Users\afate\profinet`，HEAD `251be360bd33f37c5fdbb734555cde7ebdd9611a`；`profinet_master_backend/server/oscilloscope.mbt` | 全局单 session `Ref` slot；TaskGroup 启动 RT；`DiscardOldest(1024)` queue 防止慢 consumer 阻塞；status 只写一次；stop 幂等 teardown；WebSocket 在 queue close/disconnect 时结束。 | 部分采纳 | 采纳 single current snapshot、bounded data、单调 final/source status；拒绝在 E5C3A 搬入 `ArSession`、RT task 与 WebSocket。 |
| PROFINET oscilloscope frontend | 同一 sibling workspace/commit；`profinet_master_frontend/app/oscilloscope.mbt`、`main.mbt` | 浏览器侧 bounded ring buffer 1000、drop-oldest 计数、socket teardown、stream close/error 状态与 canvas 分离。 | 部分采纳 | 采纳 bounded diagnostics/history 与显式 disconnect/error；E5C3A 先用 polling，push/backpressure 留 E5C3B。 |
| PROFINET shared contract | 同一 sibling workspace/commit；`profinet_master_backend/shared/contract.mbt` | request/response 使用 `ToJson`/`FromJson`，validation/backend/invalid JSON 分层。 | 采纳 | runtime ingest 应固定 400 invalid JSON、422 validation、409 stale sequence、202 accepted typed response。 |

### 本地参考来源说明
- `C:\Users\afate\profinet` 是用户已有的本机 sibling Git workspace，不是本轮 clone 到 Isochronon `References/` 的外部依赖；`.git/config` 只有 `[core]`，没有 remote，因此 origin URL/remote tag 不可用，不能据此编造远端来源。
- 本轮固定检查 HEAD `251be360bd33f37c5fdbb734555cde7ebdd9611a`（`git describe --always --dirty` 为 `251be36`），访问日期 2026-07-10；具体文件仅为上表列出的 `oscilloscope.mbt`、`main.mbt`、`contract.mbt`。
- E5C3A 只采用状态/有界队列/typed response 设计模式；实现不 import、link、copy 或运行 sibling workspace，因此没有 `References/...` vendored 路径。若后续任务需要复制代码或 fixture，必须先建立 `References/<source>/` snapshot 并记录可追溯 remote/commit/license。

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Package ownership | `mokomoking2501/isoproject/workbench_runtime` | backend imports；target-independent unit tests | runtime observation 是工程工作台语义，不应塞入 native server 或 Lockwire driver。 |
| Batch contract | `WorkbenchRuntimeObservationRequest` | `POST /api/runtime/observations` | 一批携带 project/source/session/sequence/time、全量 task observation、diagnostics、artifacts；全量 snapshot 避免 patch 后残留旧 task 状态。 |
| Runtime task state | `WorkbenchRuntimeTaskStatus` + JSON label | request validation / snapshot | labels 固定 `not-observed`、`running`、`stopped`、`failed`；配置 period/deadline 来自 `IsoProject`，runner 指标独立保存。 |
| Source lifecycle | `source_kind`、`source_status`、`source_id`、`source_session_id` | request/snapshot/UI | `connected` 才可 running；`disconnected` 必须全 task `not-observed`；`failed` 不可 running；source/session/provenance 必须显式。 |
| Ordering | store current sequence + strict `request.sequence > current.sequence` | ingest response | stale/reordered update 返回 409，且不改变 snapshot/diagnostics/evidence。 |
| Metrics | decimal-string ns + Int counters | task observation | `observed_at_ns`、period/jitter/age 用 digits-only string，避免 browser JSON 精度损失；cycle/deadline miss 非负。 |
| Diagnostics | `WorkbenchRuntimeDiagnosticEvent`，最大 64 条 | snapshot diagnostics resource | severity 固定 info/warning/error；task id 为空或必须存在；bounded input 防止 UI/state 无界增长。 |
| Artifact facts | `WorkbenchRuntimeArtifactFact`，最大 32 条 | evidence resource | status 固定 reported/missing/blocked；request 可带 route/hash 文本，但 store 强制 `verified=false`，live claim 固定 false。 |
| Store | opaque `WorkbenchRuntimeStore` | `::new(project)`、`snapshot()`、`diagnostics()`、`evidence()`、`ingest()` | backend 持一个 store；初始从 project 生成 configured/not-observed；accepted update 原子替换三类 current resource。 |
| Consistent read | `WorkbenchRuntimeResourceBundle` | `Store::resources()`、`GET /api/runtime` | 一次同步复制三类 current resource 并固定 project/sequence，避免三个并发 GET 与 POST 交错时产生撕裂 snapshot。 |
| HTTP response | `WorkbenchRuntimeIngestResponse` | POST response | 固定 schema/status/http_status/current/applied sequence/issues 与 no-evidence boundary；invalid JSON 也返回同 schema。 |
| Browser views | Tasks / Diagnostics / Evidence tabs + 2 s polling | E5C1 center monitor | task table 合并 runtime snapshot；diagnostics/evidence 独立表；轮询聚合 bundle，显示 source/sequence/observed-at/age/trust，不把 runner-reported 写成 verified。 |

## 校验与状态规则
- request `project_id` 必须等于 store project；`tasks` 必须覆盖所有 project task，且无 unknown/duplicate/missing id。
- `sequence` 必须为正且严格大于当前 sequence；新 `source_session_id` 也不能倒退全局 sequence。
- `source_kind` 只接受 `simulation`、`replay`、`external-runner`、`live-runtime`；`source_status` 只接受 `connected`、`disconnected`、`failed`。
- `connected` task 只可 `running`/`stopped`/`failed`；`disconnected` task 必须全部 `not-observed`；`failed` source 不可包含 `running`。
- 从已 `running` snapshot 到下一批 `not-observed` 只允许 source 变为 `disconnected`；stale/invalid update 不修改任何 current resource。
- ns 文本必须非空且仅含 ASCII digits；counter 必须非负。`not-observed` task 的 runner metrics 必须为空且 counters 为 0。
- diagnostics 最大 64，artifact facts 最大 32；id/code/message/kind 等必填文本不得为空；diagnostic task id 非空时必须属于 project。
- artifact `reported` 只表示 runner 报告了引用；E5C3A 不读文件、不验 hash，因此 resource 始终 `verified_count=0`、`runtime_observation_verified=false`、`live_evidence_claim=false`。

## 风险与开放问题
- backend store 是当前进程内 single current snapshot；重启即回到 configured/not-observed。持久化与多 project/session 留后续任务。
- polling 能证明 read model 与 UI lifecycle，不证明 bounded push stream/backpressure/disconnect recovery；这些属于 E5C3B。
- `live-runtime` 只是 source vocabulary，不能授权 live execution，也不能证明 source 真来自设备；真实 producer 身份、task timing、pcap/tshark 与设备证据仍由 E5V 锁定。
- artifact route/hash 均为 runner-reported text；本轮不访问文件系统，不执行 SHA256，不信任 `verified` request 字段。
- diagnostics message 必须通过 JSON/textContent 展示，不能作为 HTML 或 shell command。

## 实现目标
- `isoproject/workbench_runtime/moon.pkg`、`runtime.mbt`：typed request/resource/store、validation、JSON helpers 与 no-evidence invariant。
- `isoproject/workbench_runtime/runtime_test.mbt`：覆盖初始态、accepted connected snapshot、stale、unknown/duplicate/missing task、source/status/metrics/diagnostic/artifact invalid、disconnect 与 no-evidence boundary。
- `isoproject/workbench_backend/server.mbt`：持有 store，增加一致读取 bundle 与 runtime snapshot/diagnostics/evidence GET、observation POST；typed 400/409/422/202。
- `isoproject/workbench_backend/frontend.mbt`：Tasks/Diagnostics/Evidence tabs、runtime polling、source/freshness/trust 状态与表格。
- `isoproject/workbench_backend/server_wbtest.mbt`、`scripts/workbench-backend-api-smoke.ps1`：handler mapping、state persistence、stale/invalid/no-evidence API smoke。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 E5C3A 使用方式、验证与 E5C3B/E5V 边界。

## 来源
- `TASKS.md`，访问日期 2026-07-10：E5C3A acceptance、E5C3B/E5V blocker。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-10：runtime monitor、trace/diagnostics 与工程/runtime 分层。
- `docs/research/e1-engineering-framework-design.md`、`e3-run-profile-plan-artifact.md`、`e4-commissioning-report-skeleton.md`，访问日期 2026-07-10：task/profile、artifact 与 missing/blocked live evidence 边界。
- `isoproject/IsoProject.mbt`、`isoproject/plan/plan.mbt`、`isoproject/commissioning/commissioning.mbt`、`isoproject/workbench_view/view.mbt`、`isoproject/workbench_backend/server.mbt`、`frontend.mbt`，访问日期 2026-07-10：当前工程、计划、证据与 HTTP/UI shape。
- 本机 sibling Git workspace `C:\Users\afate\profinet`，HEAD `251be360bd33f37c5fdbb734555cde7ebdd9611a`，无 remote，访问日期 2026-07-10；`profinet_master_backend/server/oscilloscope.mbt`、`shared/contract.mbt`：single runtime slot、bounded queue、TaskGroup/teardown、typed response 分层。
- 同一 sibling workspace/commit；`profinet_master_frontend/app/oscilloscope.mbt`、`main.mbt`：bounded frontend buffer、stream close/error 与运行状态 UI。
- `moon ide outline isoproject\workbench_view`、`moon ide outline isoproject\commissioning`、`moon ide find-references WorkbenchTaskResource`、`moon ide doc FromJson`、`moon ide doc Ref`，访问日期 2026-07-10：public API、JSON decode 与 mutable slot 形状。
