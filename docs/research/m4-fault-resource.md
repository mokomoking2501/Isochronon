# M4-FAULT-RESOURCE 故障与资源层研究

## 范围
- 任务：实现 delay/drop/corrupt/dup/reorder 基础故障注入，以及 `Resource` / `Container` / `Store` 最小资源竞争模型。
- 运行阶段：simulation/offline，Lockwire MVP `M4 Fault+Resource`。
- 证据类别：本地 / 设计文档 / 参考实现。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `docs/lockwire-plan.md` | §7.4 | `resource` 表达节点内部或调度资源竞争，不表达帧如何经过介质传播；capacity、queue length、preemption count 必须可观测，资源事件进入 trace，且不得调用真实时间或 OS 调度器。 | 采纳 | M4 的 `Resource` 只做显式 request/release 和 FIFO 等待队列，`Container` / `Store` 只表达容量，不替代 Medium。 |
| `docs/lockwire-plan.md` | §9.1-§9.4 | Fault 原语包括 drop、reorder、dup、corrupt、latency 等；具体语义由 Medium 解释，Lockwire 不判断协议语义；fault campaign 输出 seed、trace digest、fault hit map、失败 seed。 | 采纳到 MVP | 本轮只实现 payload/事件级 FaultPlan、FaultHit 和命中报告，协议含义留给未来介质包。 |
| `docs/lockwire-plan.md` | §14.2、§14.3 | M4 内容为 delay/drop/corrupt/dup/reorder + `Resource` / `Container` / `Store`；`PreemptiveResource` 可作为 stretch。 | 采纳 | 本轮提供 `Resource::preempt` 计数和 trace snapshot，不实现完整抢占调度器。 |
| `lockwire/fault/fault.mbt` | 当前占位 | 仅有 `package_id()`。 | 替换 | 需要真实 fault kind、schedule、plan、outcome、report。 |
| `lockwire/resource/resource.mbt` | 当前占位 | 仅有 `package_id()`。 | 替换 | 需要 `Resource`、`Container`、`Store` 的最小 API 和测试。 |
| `lockwire/scenario/scenario.mbt` | `SimEnv`、`Event[T]`、`succeed`、`any_of` | 已有可等待事件与 deterministic env。 | 采纳 | `Resource::request` 可返回 `Event[ResourceLease]`，等待资源能与 timeout/fault/cancel 组合。 |
| `lockwire/trace/trace.mbt` | `TraceEvent`、`TraceLog`、`TraceDirection::Fault` / `Resource` | 已有稳定 trace schema 和 digest。 | 采纳 | `FaultHit` 和 `ResourceSnapshot` 可转换成 trace event，满足事件可观测。 |
| 本地参考仓库 | `References/MoonECAT/hal/mock/fault_injection.mbt` | `FaultType`、`FaultSchedule`、`FaultRule`、`FaultInjector` 分离；规则跟踪 fired count，并按 send/recv 阶段命中。 | 采纳结构 | Lockwire M4 采用 rule + plan + hit map；去掉 EtherCAT/NIC 专用错误。 |
| 本地参考仓库 | `References/MoonECAT/hal/mock/fault_nic.mbt`、`fault_injection_test.mbt` | `FaultNic` 包装 `VirtualNic`，测试覆盖 timeout、drop、corrupt、WKC corrupt、CountDown、reset。 | 部分采纳 | 仅采纳可复现调度、命中计数和 frame 变换测试风格；不引入 NIC、WKC 或协议语义。 |
| 本地参考仓库 | `References/MoonECAT/hal/mock/scenario.mbt`、`scenario_test.mbt` | 场景把 FaultRule 与 expected verdict 绑定。 | 拒绝进入 M4 | Lockwire 不产出协议/运行时 verdict；M4 只报告 hit 和 seed，verdict 留后续 contract/protocol 层。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 故障原语 | `FaultKind`：`Delay(Duration)`、`Drop`、`Corrupt(offset,value)`、`Duplicate`、`Reorder`。 | `FaultRule::new(kind,schedule)`、`FaultPlan::add_rule`。 | 覆盖 M4 五类基础故障，保持协议无关。 |
| 命中调度 | `FaultSchedule`：`Always`、`Once`、`CountDown(n)`、`AfterStep(n)`、`AtStep(n)`。 | `FaultPlan::apply(payload)`、`apply_pair(first,second)`。 | 与 MoonECAT schedule 经验一致，但使用 step/fired_count 判定，避免真实时间。 |
| 命中报告 | `FaultHit` 与 `FaultReport` 记录 seed、step、kind、label。 | `plan.report()`、`FaultHit::to_trace_event(...)`。 | 满足失败 seed 可报告和 trace 可观测。 |
| 资源竞争 | `Resource` 管理 capacity、in_use、FIFO queue、max_queue_length、preemption_count。 | `request(env,amount)`、`release(lease)`、`snapshot()`、`preempt(amount)`。 | 直接复用 M2 `Event[T]`，等待资源可与 timeout 做 `AnyOf`。 |
| 容量池 | `Container` 管理整数 level。 | `get(amount)`、`put(amount)`、`level()`。 | 表达 FramePool/DMA token 这类数量资源，不涉及介质传播。 |
| 有界队列 | `Store[T]` 管理 bounded FIFO。 | `put(item)`、`get()`、`len()`。 | 表达 Tx/Rx queue 和日志缓冲的最小容量模型。 |

## 风险与开放问题
- `PreemptiveResource` 完整抢占、中断/cancel 事件、本地周期干扰和 resource timeline 可视化留后续 L4；本轮仅记录 `preemption_count`。
- `partition/heal`、`clock-skew`、`buggify`、`background-load` 和 swarm shrink 不进入 M4 MVP。
- Fault 语义由未来 Medium 解释；本轮的 `Corrupt` 只是 payload byte 变换，`Reorder` 只在 `apply_pair` 中交换两个 payload。
- Resource 使用 `@scenario.Event`，因此是 simulation/offline 能力，不声称 OS 调度或真实资源锁。

## 实现目标
- `lockwire/fault/moon.pkg`：引入 `mokomoking2501/lockwire/core` 与 `mokomoking2501/lockwire/trace`。
- `lockwire/fault/fault.mbt`：实现 `FaultKind`、`FaultSchedule`、`FaultRule`、`FaultPlan`、`FaultOutcome`、`FaultHit`、`FaultReport` 和 trace 转换。
- `lockwire/fault/fault_test.mbt`：覆盖 delay/drop/corrupt/dup/reorder、schedule、hit report、seed 证据。
- `lockwire/resource/moon.pkg`：引入 `mokomoking2501/lockwire/core`、`mokomoking2501/lockwire/scenario`、`mokomoking2501/lockwire/trace`。
- `lockwire/resource/resource.mbt`：实现 `Resource`、`ResourceLease`、`ResourceSnapshot`、`Container`、`Store[T]`。
- `lockwire/resource/resource_test.mbt`：覆盖 resource contention、queue length、release grant、preemption count、trace event、Container/Store 容量。
- `lockwire/Lockwire.mbt`：按需 re-export fault/resource 公共 API。
- `lockwire/*/pkg.generated.mbti`：通过 `moon info` 刷新 public API 证据。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-06-26：`Resource` / `Container` / `Store` 边界、Fault 原语、M4 完成判据和不做项。
- `lockwire/scenario/scenario.mbt`，访问日期 2026-06-26：`SimEnv`、`Event[T]`、`succeed`、`any_of` 可复用。
- `lockwire/trace/trace.mbt`，访问日期 2026-06-26：`TraceEvent`、`TraceDirection::Fault` / `Resource` 可复用。
- `References/MoonECAT`，URL `https://github.com/Afate2023/MoonECAT`，commit `9054b8a3d4595a4e9c0305fce8faf7029c4d8751`，访问日期 2026-06-26：已检查 `hal/mock/fault_injection.mbt`、`hal/mock/fault_nic.mbt`、`hal/mock/fault_injection_test.mbt`、`hal/mock/scenario.mbt`、`hal/mock/scenario_test.mbt`。
