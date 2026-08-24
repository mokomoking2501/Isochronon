# ECAT2-R2A LinkSession 绝对时间等待研究

## Scope

本任务只补齐 Lockwire 协议无关运行接口的绝对时间推进能力，供后续
MoonECAT 周期调度消费。它不实现 EtherCAT cycle、PDO、WKC、DC，也不创建
新的 host sleep、timer、reactor 或 virtual clock。

## Existing Implementation Survey

- `lockwire/runtime/runtime.mbt` 的 `BackendDriver` 已持有唯一 `delay_fn` 和
  `now_fn`，`LinkBackend::delay` 负责 open-state 与非负 duration 检查。
- `LinkSession::now` 暴露当前 run clock，但没有与同一 backend 绑定的绝对
  deadline wait。协议栈若直接调用 host sleep，会绕过 simulation/replay/fault
  的时间所有权和 canonical trace。
- `LinkSession::poll_rx` 已使用绝对 `DomainInstant`，而 delay fault 也已经只经
  `LinkBackend::delay` 推进，说明新能力应深化现有 session，而不是增加
  MoonECAT-specific adapter。
- `RunTrace` 已有 `ClockMeasurement`，无需增加第二类 journal 或时间证据格式。

## Abstraction And Interface Proposal

在 `LinkSession` 增加一个深接口：

```text
wait_until(deadline: DomainInstant) -> DomainInstant
```

接口在 `SessionRunning` 状态下：

1. 将 caller deadline 的跨域归类为 capability error，将 active backend
   observation 的 domain 漂移归类为 driver contract failure；
2. 对过去 deadline 返回 typed `WaitDeadlineElapsed`；
3. 仅以 `deadline - now` 调用当前 selected backend 的 `delay_fn`；
4. 再次读取 backend clock，拒绝 domain 漂移或提前返回；
5. 返回实际 observed instant，并在同一 `RunTrace` 的 canonical detail 与 typed
   `observed_ns` 记录 scheduled/observed `ClockMeasurement`；measurement 的 `at`
   直接使用这次已验证 observation，不为记录动作第三次读取 backend clock。

该接口同时覆盖 simulation virtual time、replay time 和 native wait 的组合纵切；
上层协议栈不需要知道 backend 如何推进时间。

## Risks

- 仅调用 `delay_fn` 不足以证明 deadline 已到，因此必须进行 post-delay clock
  observation。
- domain 漂移后再次读取坏时钟会使 terminal trace 自身失败；`LinkSession` 必须
  缓存最后一个已验证、同域且单调的 trace instant，并且只允许 abort cleanup
  使用该 fallback。正常运行事件仍对坏时钟 fail closed。
- 允许过去 deadline 会掩盖周期 overrun；必须 fail closed，由协议栈决定如何
  形成 terminal/incomplete 结果。
- `ClockMeasurement` 是运行事实，不是 hardware timestamp、wire timing、DC lock
  或 IEEE 802.1AS 证据。
- 本任务不改变 backend selection；active session 仍不得热切换。

## Implementation Targets

- `lockwire/runtime/runtime.mbt`
- `lockwire/runtime/runtime_test.mbt`
- `lockwire/runtime/pkg.generated.mbti`
- `lockwire/README.mbt.md`
- `TASKS.md`

## Validation Plan

- 四目标 `moon check` / `moon test`；
- `moon fmt`、`moon info` 与 public `.mbti` diff review；
- cross-domain、elapsed、successful advancement、early-return black-box tests；
- fresh-eyes audit 和 package-boundary oracle；
- 确认没有 NIC、capture、frame、device 或 live-evidence side effect。

## Sources

- `docs/lockwire-plan.md`：Lockwire 时间推进、记录与 backend replacement 边界。
- `lockwire/README.mbt.md`：canonical runtime chain 与唯一 trace。
- `lockwire/runtime/runtime.mbt`：当前 `BackendDriver`、`LinkBackend::delay`、
  `LinkSession` 和 `RunConfiguration::clock_domain` 实现。
- `lockwire/trace/run_trace.mbt`：`ClockMeasurement` canonical event。

## Implementation Result

`LinkSession::wait_until` 现已成为唯一公开绝对等待入口。caller deadline 跨域、
过去 deadline、backend domain 漂移和 early return 均 fail closed；成功 measurement
将同一个已验证 observation 原子地写为 event `at`、typed `observed_ns` 和 bounded
canonical detail。`LinkSession` 只缓存最后一个已验证 trace instant，且只允许
abort cleanup 在坏时钟或同域回退时使用该 fallback；普通运行事件仍拒绝坏时钟。

## Audit

fresh-eyes audit 共三轮：

- 首轮发现 backend domain 漂移误归类为 caller capability error、缺 domain/typed
  trace/lifecycle 负例，共 2 Medium、1 Low；已修复。
- 第二轮发现成功 observation 后第三次读 clock 可把 `at` 回退到 observation 之前，
  共 1 Medium；已改为原子复用已验证 observation，并增加 `10 → 100 → 50`
  回归。
- 终轮 `PASS`，Critical/High/Medium/Low 均为 0。

## Validation

- `moon fmt --check lockwire/runtime`：PASS；
- `moon check lockwire/runtime --target all`：PASS；
- `moon test lockwire/runtime --target all`：wasm/wasm-gc/JS/native 均
  `19/19`；
- `moon info` 与 `lockwire/runtime/pkg.generated.mbti` review：只新增 public
  `WaitDeadlineElapsed` 和 `LinkSession::wait_until`；
- `moon check --target all`：PASS（85 个既有 warnings，0 errors）；
- full workspace tests：wasm `3008/3008`、wasm-gc `3008/3008`、JS
  `3009/3009`、native `3163/3163`；
- PowerShell 7 package-boundary oracle：PASS（92 packages、222
  source/interface facts，所有违规计数为 0）；
- `git diff --check`：PASS。

Hurl/lifecycle 不适用：本任务未改变 server/frontend route，也未打开 NIC/capture、
发送 frame、连接设备或生成 hardware/timing/live evidence。
