# M2-SCENARIO-EVENT 场景事件层研究

## 范围
- 任务：实现 `SimEnv`、`Event[T]`、`Timeout`、`ProcessHandle`、`AnyOf` / `AllOf`、`run/step/peek/checkpoint` 的最小闭环。
- 运行阶段：simulation/offline，Lockwire MVP `M2 Scenario/Event`。
- 证据类别：本地 / 设计文档 / 现有 MoonBit 包。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `docs/lockwire-plan.md` | §7.2 | `lockwire/scenario` 应提供 `SimEnv`、`Event[T]`、`Timeout`、`ProcessHandle[T]`、`AnyOf` / `AllOf` 与 `run/step/peek/checkpoint`。 | 采纳 | 这是 M2 的直接接口边界。 |
| `docs/lockwire-plan.md` | §7.2 语义要求 | `Event` 需要 stable `event_id`、`cause_id`，`AnyOf` 保留先触发事件和仍 pending 的结构，`AllOf` 结果顺序稳定。 | 采纳到 MVP | `rng_step` 和 trace 细节保留为字段/摘要输入，完整 trace 进入 M3。 |
| `docs/lockwire-plan.md` | §13.2 | 场景层验收要求 `run_until_time / run_until_event / step / peek / checkpoint` 输出稳定，事件组合可用。 | 采纳 | 本轮用单包测试覆盖稳定运行、单步、checkpoint 和组合事件。 |
| `docs/lockwire-plan.md` | §14.3 | `M2 Scenario/Event` 完成判据是复杂场景能 `run_until_event`、单步、checkpoint。 | 采纳 | 本轮不实现 resource/probe/native-wasm diff，它们分别属于 M3-M5。 |
| `lockwire/core/core.mbt` | `Duration`、`VTime`、`SimDigest` | 已有 typed time 和 deterministic digest。 | 采纳 | `scenario` 复用 `@core` 类型，避免另建时间和摘要表示。 |
| `lockwire/scenario/scenario.mbt` | 当前占位 | 仅有 `package_id()`。 | 替换 | M2 需要真正公共 API 和测试。 |
| 本地参考仓库 | `References/MoonECAT/Reference_Project/async/src/timer.mbt`、`References/MoonECAT/Reference_Project/async/src/aqueue/aqueue.mbt` | async 参考实现使用 `priv enum`、`priv struct` 和 `priv` 字段隐藏内部状态。 | 采纳字段隐藏写法 | M2 的 `Event`、`SimEnv`、`ProcessHandle` 需要公开类型但隐藏 `Ref` / queue 内部结构。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 环境状态 | `SimEnv` 持有当前 `VTime`、seed、next event id、scheduled queue、已完成事件。 | `SimEnv::new(seed~)`、`run`、`run_until_time`、`step`、`peek`、`checkpoint`。 | 单包内即可表达确定性事件队列，不依赖 OS、协议包或随机环境。 |
| 事件句柄 | `Event[T]` 保存 event id；具体值存入 `SimEnv` 的内部 slot。 | `event[T](env)`、`timeout(env,d)`、`succeed(env,ev,value)`、`cancel(env,ev,reason)`。 | MoonBit 中先用显式 env 参数管理可变状态，避免跨包隐藏可变引用。 |
| 事件组合 | `AnyResult[T]` 与 `AllOf` 聚合事件 id。 | `any_of(env, events)`、`all_of(env, events)`。 | `AnyOf` 保留 winner/pending，`AllOf` 按输入顺序产出结果，满足稳定性要求。 |
| Process MVP | `Process[T]` 是 `SimEnv -> T` 的同步计算，`ProcessHandle[T]` 包装完成事件。 | `spawn(env,name,f)`。 | 先证明 process 可被等待，yield/async-style process 留给后续 builder DSL。 |
| checkpoint | 使用 `@core.SimDigest` 混入 seed、now、事件 id、状态和值摘要占位。 | `checkpoint(env)`。 | 与 M1 digest 形态保持一致，后续 M3 可接 trace digest。 |

## 风险与开放问题
- MoonBit 泛型事件值需要在内部表中保存；MVP 可用 package-local `EventCell[T]` 引用而不做跨类型全局 value map。
- `fail[T]` 涉及通用 `Error` 类型与 checked error 策略，当前仓库尚无统一错误模型；M2 先实现 `cancel` 和完成路径，失败路径留后续错误模型任务。
- `Process` 先做同步完成，不表达 generator/yield；真正复杂 process builder 可在 M2 之后增量扩展。
- `AnyOf` / `AllOf` 的 trace 输出不在 M2 完成，M3 再把事件生命周期写入 trace/replay。

## 实现目标
- `lockwire/scenario/moon.pkg`：引入 `mokomoking2501/lockwire/core`。
- `lockwire/scenario/scenario.mbt`：实现 `SimEnv`、事件状态、timeout/manual event、组合事件、process handle、run/step/peek/checkpoint。
- `lockwire/scenario/scenario_test.mbt`：覆盖复杂场景 `run_until_event`、单步、checkpoint 稳定、`AnyOf` winner/pending 和 `AllOf` 顺序。
- `lockwire/Lockwire.mbt`：按需 re-export scenario 公共 API。
- `lockwire/scenario/pkg.generated.mbti`、`lockwire/pkg.generated.mbti`：通过 `moon info` 刷新 public API 证据。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-06-26：Scenario/Event 接口、S1 验收和 M2 MVP 完成判据。
- `lockwire/core/core.mbt`，访问日期 2026-06-26：`Duration`、`VTime`、`SimDigest` 复用边界。
- `lockwire/sim/sim.mbt`，访问日期 2026-06-26：M1  deterministic digest 与 seed tie-break 现有风格。
- `lockwire/scenario/scenario.mbt`，访问日期 2026-06-26：当前占位实现。
- `References/MoonECAT`，URL `https://github.com/Afate2023/MoonECAT`，commit `9054b8a3d4595a4e9c0305fce8faf7029c4d8751`，访问日期 2026-06-26：已检查 `Reference_Project/async/src/timer.mbt` 与 `Reference_Project/async/src/aqueue/aqueue.mbt` 的 `priv` 状态隐藏写法。
