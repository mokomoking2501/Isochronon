# P0-CLOCK-KERNEL 时钟内核研究

## 范围
- 任务：建立 `lockwire/clock` 类型层、trait、纯算法核、VirtualClock 骨架，并验证 MoonBit 幽灵域参数表达力。
- 运行阶段：simulation/offline，clock P0。
- 证据类别：本地 / 设计文档 / 参考实现。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `docs/clock-layer.md` | §3.2 | 建议 `Instant[D]` 以 `D` 作为幽灵域标记，`Instant[D] - Instant[D] = Duration`，跨域转换只能经 `ClockRelation[A,B]`。 | 采纳并实测 | P0 用 `Instant[D]` + 私有 `D?` phantom 字段表达域；若编译失败才回退 `DomainId` + lint。 |
| `docs/clock-layer.md` | §3.3 | `MonotonicClock`、`TimerDriver`、`CrossStamper`、`WallClock` 分离，`ClockRelation[A,B]` 提供 `convert` 并带 `bound`。 | 部分采纳并回退 | `ClockRelation[A,B]` 纯转换保留泛型域；MoonBit 当前不接受 `trait Foo[D]` 语法，trait 层落为 `DomainInstant` / `DomainCrossStamp`，后续由 spec lint 约束跨域误用。 |
| `docs/clock-layer.md` | §3.6、§4 P0 | `VirtualClock` 需要确定性自检：同 seed 双跑 now/cross_stamp 序列逐点相等。 | 采纳 | 本轮 `VirtualClock[D]` 只按显式 advance/set 推进，并提供 deterministic sequence 测试。 |
| `docs/lockwire-plan.md` | §4、§7.7 | Lockwire 不读环境时间，`VTime` 与 clock domain 类型化，不暴露裸数字时间作为公共 API。 | 采纳 | clock 包提供类型化时间；现有 `core.VTime` 暂不破坏，后续可桥接。 |
| `lockwire/clock/clock.mbt` | 当前占位 | 仅有 `package_id()`。 | 替换 | P0 需要真实类型、trait 和 VirtualClock。 |
| 本地参考仓库 | `References/MoonECAT/runtime/simulation/timebase.mbt` | `ClockDomain` + `DomainTimestamp` + `Timebase` + `TimebaseSync`，VirtualTimebase 显式 set/advance。 | 采纳思路 | 采用显式域 ID、同步关系和虚拟时钟显式推进；不复制 EtherCAT runtime 细节。 |
| 本地参考仓库 | `References/MoonECAT/runtime/simulation/drift_compensation.mbt`、`runtime/analysis/dc_jitter.mbt` | 使用整数固定点做 drift/jitter 统计，避免浮点。 | 部分采纳 | P0 的 `rate_ppb` 转换使用整数 ppb；PI 伺服和 jitter histogram 留后续阶段。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 域内时间 | `Instant[D]` 保存 `DomainId`、`ns` 和私有 phantom。 | `Instant::new`、`ns`、`domain`、`add`、`duration_since`。 | 编译期阻止不同 `D` 的 duration 运算，运行时仍带 `DomainId` 供 trace/lint。 |
| 不确定时间 | `Uncertain[T]` 保存 value + bound。 | `ClockRelation::convert`。 | 对应 E2-conform 的 δ 包络入口。 |
| 时钟关系 | `ClockRelation[A,B]` 保存 source/target domain、offset、rate_ppb、bound、asof。 | `convert(Instant[A]) -> Uncertain[Instant[B]]`。 | P0 先用线性整数转换，后续可接 Allan/servo 老化。 |
| 能力 trait | `MonotonicClock`、`TimerDriver`、`CrossStamper` 使用 `DomainInstant` / `DomainCrossStamp`，类型化路径由 `VirtualClock[D]::now/sleep_until` 和 `VirtualCrossStamper::typed_cross_stamp` 保留。 | `VirtualClock[D]`、`VirtualCrossStamper[A,B]` impl。 | P0 实测 `Instant[D]` 泛型域可用，但 `trait Foo[D]` 不可用；采用 `DomainId` fallback 并记录给后续 lint。 |
| 虚拟时钟 | `VirtualClock[D]` 显式 `set` / `advance`，不读环境时间。 | `now`、`advance`、`set`、`deterministic_sequence`。 | 满足同 seed 双跑时间戳序列逐点相等。 |

## 风险与开放问题
- P0 不实现 native `clock_gettime`、timerfd、PHC/PTP、ThreadX/HPM HAL 或 browser clock。
- P0 不替换 `core.VTime` 和 `scenario.SimEnv` 的内部时间表示；只提供后续迁移所需的类型层和 VirtualClock。
- `ClockRelation` 的 `bound` 暂不随 Allan 参数老化；servo/Allan/HLC 细化留 P1+。
- P0 已确认当前 MoonBit trait 域绑定受限：`trait Foo[D]` 不能编译；本轮实现已回退到 `DomainId` 字段 + typed data path，后续 spec lint 需补跨域误用规则。

## 实现目标
- `lockwire/clock/moon.pkg`：引入 `mokomoking2501/lockwire/core`。
- `lockwire/clock/clock.mbt`：实现 `DomainId`、marker domain、`Instant[D]`、`DomainInstant`、`Uncertain[T]`、`ClockRelation[A,B]`、clock traits、`VirtualClock[D]` 和 deterministic sequence。
- `lockwire/clock/clock_test.mbt`：覆盖同域 duration、跨域 relation convert、VirtualClock deterministic sequence、typed path 与 trait fallback 编译路径。
- `lockwire/Lockwire.mbt`：按需 re-export clock 公共 API。
- `lockwire/clock/pkg.generated.mbti`、`lockwire/pkg.generated.mbti`：通过 `moon info` 刷新 public API 证据。

## 来源
- `docs/clock-layer.md`，访问日期 2026-06-26：P0 类型层、trait、VirtualClock、幽灵域参数试验和回退策略。
- `docs/lockwire-plan.md`，访问日期 2026-06-26：typed time、clock domain、Lockwire 不读环境时间的边界。
- `lockwire/core/core.mbt`，访问日期 2026-06-26：复用 `Duration` 和现有 `VTime` 兼容边界。
- `References/MoonECAT`，URL `https://github.com/Afate2023/MoonECAT`，commit `9054b8a3d4595a4e9c0305fce8faf7029c4d8751`，访问日期 2026-06-26：已检查 `runtime/simulation/timebase.mbt`、`runtime/simulation/drift_compensation.mbt`、`runtime/analysis/dc_jitter.mbt`。
