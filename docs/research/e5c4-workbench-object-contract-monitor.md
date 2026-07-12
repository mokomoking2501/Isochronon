# E5C4 工程工作台对象契约监控研究

## 范围
- 任务：把 `isocontract.ObjectMonitor` 接入 IsoProject workbench，使工作台能读取工程登记的 Object Contract、接收 runner-reported trace batch，并展示对象覆盖、契约违规与 timeout action 合规结果。
- 运行阶段：engineering workbench / runtime observation control-plane；不进入 PROFINET DCP、Connect、PrmEnd、AppReady、RT、alarm 或 release 阶段，也不执行 EtherCAT/Lockwire live I/O。
- 证据类别：本地架构、本地 MoonBit 实现、unit/native HTTP/browser smoke。
- 非目标：本轮不绑定实际 runtime producer，不实现 SSE/WebSocket，不认证 source，不读取 pcap/tshark，不打开 NIC，不把 submitted trace 或 deterministic monitor verdict 升级为 live evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 架构 Object Contract 清单 | `docs/Isochronon-architecture.md` §4③、§5.1 | 要求 runtime monitor 从 trace 检查 `max_age`、deadline、authority、range、`timeout_action`；Object Contract 是独立于协议栈与工程模型的正式工件。 | 采纳 | E5C3A 只显示 task runtime 状态，尚未把对象契约 verdict 带入 workbench。 |
| 工程资产登记 | `isoproject/IsoProject.mbt` | fixture 通过 `axis-object-contracts` / `ObjectContractSet` / `axis_authority_contracts` 登记对象契约资产，但工程模型只保存 asset ref，不复制 contract 内容。 | 采纳 | workbench adapter 应显式解析该 asset 到实际 registry，不能从字符串临时重建一套平行契约。 |
| Object Contract registry | `isocontract/contract.mbt` 的 `axis_authority_contracts()` | 实际 registry 含 `axis.actual_position`、`axis.target_position`、`axis.statusword`、`axis.lifecycle`，公开 kind/schema/timing/safety/binding；target command 的 authority 为 `controller`、payload digest range 为 `0..1000000`、`timeout_action=hold_last`。 | 采纳 | 可直接投影稳定的 configured inventory，并覆盖架构要求的 Signal/Command/Lifecycle、freshness、authority、range 与 timeout action。 |
| 基础 ObjectMonitor | `ObjectMonitor::check_trace` | 按 binding label/medium/direction 匹配 trace；检查 authority、`max_age_ns`、`valid_for_ns`、`deadline_ns`、payload digest range 与 terminal fault 后 command。 | 采纳并修正 | 保留现有入口兼容调用者；新增分类 violation 与 timeout-action assessment。现有 deadline 将绝对 `raw_ns` 与 deadline 比较，真实长运行时间戳会误报，应改为事件 age。 |
| 基础 monitor 报告 | `ObjectMonitorReport` | 只有 `checked_events` 与 `violations`；零匹配事件也会 `passes()`。 | 部分采纳 | 基础 monitor 可用于 partial trace；workbench batch 不能把零覆盖或部分覆盖显示为完整 PASS，必须单独计算 object coverage。 |
| Lockwire trace | `lockwire/trace.TraceEvent`、`TraceLog` | event 携带 event/parent id、vtime/raw ns、clock/node/medium/channel、direction、payload digest、rng step、seed、backend、label。 | 采纳 | HTTP DTO 必须覆盖全部字段并以 decimal-string ns 避免 JavaScript 精度损失，再无损构造真实 `TraceEvent`。 |
| E5C3A runtime store | `isoproject/workbench_runtime/` | 保存 project/source/session/global sequence 的 runner-reported task snapshot；提供 atomic runtime bundle；所有输入保持 unverified/no-live。 | 采纳边界 | E5C4 POST 必须引用当前 runtime source/session/sequence，避免 contract report 与另一批 runtime observation 混用；contract monitor sequence 独立单调递增。 |
| E5C3A backend/browser | `isoproject/workbench_backend/server.mbt`、`frontend.mbt` | same-origin typed API、5 秒 timeout、2 秒 polling、Tasks/Diagnostics/Evidence tabs；动态 runner 文本只写 `textContent`。 | 扩展 | 增加 contract resource/POST 与 Objects tab，保持现有 task/runtime view 和 no-live controls。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Violation 分类 | `ObjectViolationKind` | `ObjectViolation.kind` | `authority`、`timing`、`payload-range`、`terminal-fault` 由 owner package 结构化分类，timeout action 逻辑不依赖 reason 字符串。 |
| Deadline 语义 | timing check 统一使用 `age_ns = max(raw_ns - vtime_ns, 0)` | `ObjectMonitor::check_trace` | deadline 是事件时效/延迟约束，不是绝对运行时钟上限；与 `max_age` / `valid_for` 使用同一事件 age，避免长运行 false positive。 |
| Timeout action 输入 | `ObjectTimeoutActionObservation{object_id, trigger_event_id, action}` | runner/workbench adapter → `ObjectMonitor` | action 与触发 timing violation 明确关联，不把补救动作伪装成普通 binding trace event。 |
| Timeout action 评估 | `ObjectTimeoutActionEvaluation` + status `matched/missing/mismatch/duplicate/orphan` | `ObjectMonitor::assess_trace` | 每个 `(object,event)` timing trigger 只要求一个 action；exact match 才 matched，多条为 duplicate，无 trigger 为 orphan。action match 不删除原 timing violation。 |
| 兼容报告 | 保留 `check_trace` / `ObjectMonitorReport`，新增 `ObjectMonitorAssessment` | 现有 fieldbus/concord 调用不改；workbench 使用 assessment | 现有协议测试继续消费基础报告，新功能获得 action counts/details 与 deterministic pass invariant。 |
| Package ownership | `mokomoking2501/isoproject/workbench_contract_monitor` | backend imports；target-independent tests | 工程 asset/source/sequence/JSON/UI 语义属于 workbench，不应塞入通用 `isocontract` 或 native server。 |
| Trace request | `WorkbenchContractTraceRequest` | `POST /api/runtime/contracts/observations` | 包含 project/asset/source/session/runtime sequence、monitor sequence、observed-at、非空且最大 256 的全字段 trace events、最大 64 条 timeout-action observations。 |
| Runtime binding | `Store::ingest(request, runtime_snapshot)` | backend 读取 E5C3A current snapshot 后调用 | 只接受当前 project/source/session/runtime sequence；runtime 未 observed、source disconnected 或 batch 混用均返回 validation error。 |
| Configured inventory | contract/binding projection DTO | initial/current resource | 直接投影实际 registry；所有 Int64 timing 以 decimal string 输出；authority/range/timeout action/binding direction 可审计。 |
| Coverage | 每 object matched-event count/status | current resource | accepted PASS 要求所有 binding-bearing configured objects至少被 trace 命中一次；零/部分覆盖保持 `not-observed`/`partial`，防止 vacuous PASS。 |
| Atomic resource | `WorkbenchContractMonitorResource` | `GET /api/runtime/contracts` | 单资源同时包含 inventory、coverage、violations、timeout-action evaluations、source/provenance 与 monitor/runtime sequence，不会发生内部撕裂。 |
| Typed response | `WorkbenchContractMonitorIngestResponse` | POST 400/422/409/202 | invalid JSON、validation、stale sequence、accepted 分层；accepted 只表示 batch 已评估，不表示 contract PASS 或 live evidence。 |
| Browser | Objects tab + contract boundary | 2 秒 polling | 显示 Objects/Covered/Violations/Actions、configured timing/safety、per-object status、violation 与 action 明细；runtime sequence mismatch 显示 stale，不当 transport error。 |

## Timeout Action 判定规则
- 先运行基础 `ObjectMonitor`；`max_age_ns`、`valid_for_ns` 或 `deadline_ns` 违规形成 timing trigger，原 violation 永久保留。
- 同一 object/event 同时违反多个 timing 字段时只形成一个 required action trigger，避免要求重复执行同一补救动作。
- required trigger 无 observation → `missing`；恰好一条且 action exact match contract `timeout_action` → `matched`；恰好一条但不同 → `mismatch`；同一 trigger 多条 → `duplicate`。
- observation 找不到对应 timing trigger → `orphan`；unknown object 也属于 orphan，不可静默丢弃。
- `ObjectMonitorAssessment::passes()` 要求基础 violations 为空且不存在 non-matched action evaluation；因此 timing violation 即使 action matched，整体仍是 FAIL，只能单独证明补救动作合规。

## Trace 与状态校验规则
- `events` 必须非空且不超过 256；event id 正数、唯一，parent 只能为空或引用本批更早 event；vtime/raw ns 是可解析的非负 decimal Int64；node/clock/medium/label/backend/direction 有界且合法。
- `runtime_sequence`、source id、source session 必须等于当前 E5C3A snapshot；当前 source 必须 runner-reported 且 connected。
- `monitor_sequence` 正数并严格大于 current；invalid/validation/stale 均不得改变 current resource。
- accepted resource 的 `evaluation_performed=true` 只说明真实 `ObjectMonitor` 已运行；`runner_reported=true`、`trace_source_verified=false`、`live_evidence_claim=false` 固定不可由 request 覆盖。
- contract PASS 还要求所有 configured binding-bearing objects covered；unmatched extra trace 可保留 event count，但不增加 checked/covered count。

## 风险与开放问题
- IsoProject 当前只保存 asset symbol，没有通用动态 registry loader；E5C4 backend 对 fixture asset 使用显式 resolver。多 asset/provider registry composition 应另拆任务，不能用字符串反射假装通用。
- timeout action observation 是 control-plane evidence shape，不执行 `hold_last`、stop 或 safe-state 命令；实际执行者绑定属于 E5C3B/真实 runtime。
- HTTP polling 能验证资源生命周期，不证明 push stream、backpressure 或 disconnect recovery；这些仍属于 E5C3B。
- submitted `real-linux`/`real-embedded` backend label 只是 runner 字段；未认证 source 时不能形成真实 OS/board evidence。

## 实现目标
- `isocontract/contract.mbt`、`contract_test.mbt`：violation kind、age-based deadline、timeout action observation/evaluation/assessment 与 matched/missing/mismatch/duplicate/orphan tests。
- `isoproject/workbench_contract_monitor/moon.pkg`、`monitor.mbt`、`monitor_test.mbt`：typed DTO、registry projection、trace conversion、validation、coverage、store/resource/response 与 no-live invariant。
- `isoproject/workbench_backend/server.mbt`、`server_wbtest.mbt`：contract store、GET/POST route、runtime snapshot binding 与 HTTP mapping。
- `isoproject/workbench_backend/frontend.mbt`：Objects tab、contract summary/inventory、violations/actions、source/runtime/monitor sequence 与 provenance UI。
- `scripts/workbench-backend-api-smoke.ps1`：initial、invalid、runtime mismatch、accepted pass、stale、accepted violation/action 的 localhost smoke。
- `isoproject/README.mbt.md`、`TASKS.md`：API、边界、验证与 E5C3B/E5V blocker 回填。

## 来源
- `docs/Isochronon-architecture.md` §4③、§5.1，访问日期 2026-07-10：Object Contract runtime monitor 验收、typed builder/registry/monitor 落点。
- `isocontract/contract.mbt`、`contract_test.mbt`，访问日期 2026-07-10：registry、binding matcher、基础 monitor、axis authority fixture 与当前 timing/safety 行为。
- `lockwire/core/core.mbt`、`lockwire/trace/trace.mbt`，访问日期 2026-07-10：`VTime`、`BackendProfile`、`TraceEvent`、`TraceLog` 结构。
- `isoproject/IsoProject.mbt`、`workbench_runtime/runtime.mbt`、`workbench_backend/server.mbt`、`frontend.mbt`，访问日期 2026-07-10：工程 asset、runtime provenance/sequence、same-origin API 与浏览器 polling shape。
