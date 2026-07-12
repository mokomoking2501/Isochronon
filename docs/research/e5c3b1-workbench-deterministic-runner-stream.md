# E5C3B1 工程工作台确定性 Runner 流研究

## 范围
- 任务：把实际执行的 `fieldbus_core/cia402_scenario_loop.run_cia402_scenario` 接入 workbench，形成可启动、停止、重启、监控、续传的本地 deterministic runner session，并把结果写入 E5C3A runtime observation 与 E5C4 Object Contract monitor。
- 运行阶段：engineering workbench / local simulation runtime control-plane；不进入 PROFINET Connect/PrmEnd/AppReady/RT、EtherCAT live NIC、Npcap capture 或板级运行阶段。
- 证据类别：本地架构、本地 MoonBit 实现、本机 sibling 参考实现、native HTTP/WebSocket/browser smoke。
- 非目标：本轮不绑定真实 Lockwire/MoonECAT/PROFINET provider，不测真实 task timing，不认证 source，不打开 NIC，不生成 pcap/tshark、设备互操作或板级 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E5C3A runtime store | `isoproject/workbench_runtime/runtime.mbt` | 要求 observation 覆盖当前 project 全量 task inventory，绑定 source/session，sequence 严格递增；connected source 可上报 running/stopped/failed；resource 始终 unverified/no-live。 | 采纳 | runner 必须走 owner store 的合法 transition，不能直接改 UI read model。当前 fixture 只有 `fast-cycle`，适合第一条实际 adapter。 |
| E5C4 contract monitor | `isoproject/workbench_contract_monitor/` | contract trace 必须绑定 final runtime source/session/sequence，monitor sequence 独立递增；投影 `axis_authority_contracts()`，输出 coverage/violation/action，固定 trace unverified/no-live。 | 采纳 | runner completion 先提交 final runtime observation，再提交同 session/sequence 的 contract projection，防止跨批混用。 |
| 实际 deterministic runner | `fieldbus_core/cia402_scenario_loop/scenario_loop.mbt` | `run_cia402_scenario` 真实构造 `SimEnv`、Recording/Replay、FaultPlan、8/9 event trace、scenario/recording/replay/portable digest 与 combined conformance；variants 为 nominal/stale/out-of-order/injected-fault。 | 采纳 | start 后后台 task 必须实际调用该函数；不能用手写 trace PASS fixture 冒充 runner execution。 |
| Scenario label space | `fieldbus_core/moonecat_cia402_adapter/adapter.mbt`、`profile_cia402/profile_cia402.mbt` | scenario 使用 `cia402.*` profile label；工程 E5C4 asset 使用 `axis.lifecycle.enable/statusword.ack/target_position.command/actual_position.signal`。 | 显式投影 | runner adapter 建立可审计 label projection；原 scenario conformance 与 project contract verdict 分开保留，不能因投影 PASS 覆盖 scenario FAIL。 |
| Async/WebSocket 能力 | `.mooncakes/moonbitlang/async/src/{task_group,websocket,aqueue}`（`moonbitlang/async@0.16.8`） | `TaskGroup::spawn(no_wait,allow_failure)` 可让 runner task 与 HTTP server 同组；WebSocket 可从 HTTP upgrade；`DiscardOldest` queue 可避免 producer 阻塞。 | 部分采纳 | 采纳 task-group/WebSocket；拒绝把单一 queue 作为共享 stream，因为多个 consumer 会竞争消费且断线无法 cursor replay。改用 package-owned bounded journal。 |
| 本机 PROFINET oscilloscope | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，`profinet_master_backend/server/oscilloscope.mbt`、`main.mbt` | start 创建 session/queue/task，RT loop async pacing，WebSocket forward，stop cancel/queue close/session close；`DiscardOldest(1024)` 保护 producer。 | 采纳 lifecycle，拒绝单消费者队列 | 复用 start/task-group/stop/cleanup 形状；本仓库需要多 consumer 独立 cursor、断线续传与 gap/drop 可观测，因此 journal 比 queue 更合适。 |
| 当前 browser workbench | `isoproject/workbench_backend/frontend.mbt` | 每 2 秒读取 runtime/contract atomic resource，已有 Tasks/Objects/Diagnostics/Evidence 与 5 秒 fetch timeout；动态文本用 `textContent`。 | 扩展 | 增加 Runner tab、start/stop controls、WebSocket client、cursor reconnect；保留 polling 作为 resource truth，不从 stream 拼装 runtime resource。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Package ownership | `mokomoking2501/isoproject/workbench_runner` | backend imports；target-independent store/adapter tests | request/session/journal/runtime/contract projection 属于 workbench orchestration，不应侵入通用 scenario 或 async 库。 |
| Start request | `WorkbenchRunnerStartRequest{project_id,seed,variant,pace_ms}` | `POST /api/runtime/runner/start` | seed/variant 决定真实 scenario；pace 只决定 UI stream replay 节奏，不改 scenario vtime/raw/digest。 |
| Session context | opaque `WorkbenchRunnerSession` | start outcome → backend task | 固定 session id/source id/seed/variant/pace，防止后台 task 与后续 restart 混用 current session。 |
| Actual execution | opaque `WorkbenchRunnerExecution` | `workbench_runner_execute(session)` | 函数内部唯一调用 `run_cia402_scenario`；公开 event count/record/finalize 方法，避免 backend 复制领域映射。 |
| Runtime integration | `Store::mark_running` / `Store::complete` / `Store::stop` | backend task/stop handler | 通过 E5C3A `Store::ingest` 产生 starting running/final stopped-or-failed/disconnected transitions；任何 ingest 失败转 runner failed event。 |
| Contract projection | profile trace → project axis trace | completion → E5C4 `Store::ingest` | shutdown→lifecycle enable、statusword→statusword ack、target/actual→command/signal、profile/injected fault→lifecycle fault；其余 event 保留原 label 作为 unmatched，保证输入全 trace 可审计。 |
| Verdict separation | `scenario_conformance_status` 与 `project_contract_status` | resource/event/UI | stale/out-of-order/injected-fault 可使 scenario conformance FAIL，而 project object contract 仍可能 PASS；两者不是同一结论。 |
| Bounded journal | capacity 64、global stream sequence、per-session first/oldest/newest/dropped | store append / `events_after(session,cursor)` | producer 只追加内存 ring，不等待 consumer；多 WebSocket consumer 独立读同一 retained slice；cursor 落后时返回 gap count。 |
| Stream transport | `/api/runtime/runner/stream?after=N` WebSocket | browser `WebSocket` | server 从 journal 按 cursor 推送 JSON event；断线重连沿用 last sequence，terminal 且 backlog drained 后正常 close。 |
| Lifecycle | `idle/starting/running/completed/failed/stopped` | resource、event、start/stop response | concurrent start 返回 409 且 current 不变；stop cancel task 并提交 disconnected/not-observed observation；terminal session 可 restart，新 session id 严格前进。 |
| Browser truth | resource polling + stream event journal | Runner tab/inspector | runtime/contract verdict 继续来自 owner resource；stream 只提供低延迟 lifecycle/trace log，不成为第二份状态真源。 |
| Trust boundary | `actual_runner_executed` 与三项 evidence flag 分离 | resource/event/response | actual 只说明本地 deterministic function 已运行；所有 output 固定 runtime/trace unverified、live claim false。 |

## Label 投影规则
- 第一个 payload 为 `0x0006` 的 `cia402.controlword.write` → `axis.lifecycle.enable`；后续 reset controlword 保留原 label，避免把 reset 伪装成第二次 enable。
- `cia402.statusword.read` → `axis.statusword.ack`；`cia402.target_position.write` → `axis.target_position.command`；`cia402.actual_position.read` → `axis.actual_position.signal`。
- `cia402.fault.detected` 或任意原始 `direction=fault` event → `axis.lifecycle.fault` 且 direction 为 `fault`。
- mode 与其他未声明 profile event 保留原 label，作为 E5C4 unmatched trace；不丢 event，不增加 project coverage。
- projection 保留 event id、parent、vtime/raw、clock/node/medium/channel、payload、rng/seed/backend；只改明确定义的 label/direction。

## 状态与流规则
- `start` 只在 idle/terminal 接受；先登记 starting session，再由 `TaskGroup` task 提交 running observation、执行 scenario、按 `pace_ms` 发布 trace、提交 final runtime 与 contract verdict。
- journal stream sequence 跨 session 单调；resource 记录当前 session first/oldest/newest、retained、dropped。eviction 只丢最旧 journal event，不阻塞 runner。
- consumer cursor 小于当前 session retained oldest 时先收到 gap frame；两个 consumer 使用同一 cursor 必须得到同一 event slice，不发生 queue-style 竞争消费。
- `stop` 对 running/starting session 执行 task cancel + disconnected/not-observed runtime transition + stopped event；对 idle/terminal 返回幂等状态，不伪造新 execution。
- task cancellation后的 catch 只有在 session 仍 active 时才写 failed，避免 stop 后被覆盖成 failed。

## 风险与开放问题
- `run_cia402_scenario` 当前是同步 finite runner；后台 task 真实执行后对已生成 trace 做 async pacing。`pace_ms` 是 workbench stream 节奏，不是实时 task period，也不能作为 jitter/deadline evidence。
- 当前 IsoProject fixture 只有 `fast-cycle`；adapter 应显式拒绝不兼容的多 task project，而不是把未运行 task 虚报为 observed。多 task producer composition 留 E5C3B2。
- WebSocket stream 是 process-local，backend restart 会丢 journal；E5C3B1 不引入持久化或跨进程 resume。
- project axis contract 与 profile scenario contract 不同；UI 必须并列显示两种 verdict。未来 asset resolver/composed registry 可另拆，不在本轮偷偷替换 E5C4 registry。
- 真实 provider disconnect/reconnect、NIC cleanup、真实 task timing 与 pcap/evidence 仍依赖 E5C3B2/E5V。

## 实现目标
- `isoproject/workbench_runner/moon.pkg`、`types.mbt`、`runner.mbt`、`runner_wbtest.mbt`：typed request/resource/event/page/response、bounded journal、session lifecycle、actual scenario execution、runtime/contract projection 与 invariants。
- `isoproject/workbench_backend/moon.pkg`、`server.mbt`、`server_wbtest.mbt`：task-group、runner task slot、GET/start/stop/WebSocket routes、HTTP mapping 与 asset tests。
- `isoproject/workbench_backend/frontend.mbt`：Runner tab、seed/variant/pace controls、start/stop、WebSocket cursor reconnect、separate scenario/project verdict 与 no-live provenance。
- `scripts/workbench-backend-api-smoke.ps1`：runner initial/invalid/start/conflict/completion/stop/restart/resource 与 WebSocket smoke；强制 cleanup。
- `isoproject/README.mbt.md`、`TASKS.md`：API、状态、stream/backpressure、证据边界与 E5C3B2/E5V blocker 回填。

## 来源
- `docs/Isochronon-architecture.md` §4、§5.1，访问日期 2026-07-10：协议横切验收、event queue、ObserverBackend 与 runtime monitor 边界。
- `fieldbus_core/cia402_scenario_loop/scenario_loop.mbt`、`fieldbus_core/moonecat_cia402_adapter/adapter.mbt`、`fieldbus_core/profile_cia402/profile_cia402.mbt`，访问日期 2026-07-10：实际 deterministic scenario、trace/conformance 与 label/binding 语义。
- `isoproject/workbench_runtime/runtime.mbt`、`isoproject/workbench_contract_monitor/{monitor,types}.mbt`、`isoproject/workbench_backend/{server,frontend}.mbt`，访问日期 2026-07-10：current resource、source/sequence、contract 与 browser truth boundaries。
- `.mooncakes/moonbitlang/async/src/{task_group.mbt,websocket/server.mbt,aqueue/aqueue.mbt}`，`moonbitlang/async@0.16.8`，访问日期 2026-07-10：task-group、WebSocket upgrade 与 non-blocking bounded queue 语义。
- 本机参考仓库 `C:\Users\afate\profinet`，commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，访问日期 2026-07-10：已检查 `profinet_master_backend/server/oscilloscope.mbt`、`server/main.mbt`，采纳 task-group/start-stop-cleanup/async pacing，拒绝单消费者 queue 作为可续传共享 stream。
