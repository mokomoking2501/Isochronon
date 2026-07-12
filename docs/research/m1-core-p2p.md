# M1-CORE-P2P Core 与 P2P 内核研究

## 范围
- 任务：实现 `lockwire/core` 的 Frame/Endpoint/Medium/Reactor 最小契约、Channel 线性化骨架、PDES MVP 和 P2P medium。
- 运行阶段：simulation/offline，Lockwire MVP `M1 Core+P2P`。
- 证据类别：本地文档 / 本地参考实现 / 本地代码。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `docs/lockwire-plan.md` | §5.1 | `Medium` 的最小义务是把 `TxEvent` 转为 0..n 个 `RxEvent`，并声明保守 `lookahead`。 | 采纳 | M1 的 P2P medium 可直接返回一个或零个 `RxEvent`，不需要协议语义。 |
| `docs/lockwire-plan.md` | §5.2 | 介质有家族特化，`PointToPointMedium` 是最薄 MVP 候选。 | 采纳 | P2P 最适合先证明 seed、事件队列和 digest。 |
| `docs/lockwire-plan.md` | §5.3 | `Endpoint` 是节点暴露给介质的形态，具体状态机不进入 Lockwire。 | 部分采纳 | M1 定义 trait，但不做动态 endpoint dispatch；实际节点行为留给 M2/M3 场景层。 |
| `docs/lockwire-plan.md` | §5.4 | 同刻线性化遵守因果序、物理 FIFO、程序序。 | 采纳 | M1 提供可测试的 `linearization_key`、`tx_event_precedes` 和 `check_rx_invariants`。 |
| `docs/lockwire-plan.md` | §5.5 | `FrameState` 生命周期包含 `Free -> Acquired -> Filled -> Sending -> Sent -> Receiving -> Received -> Released`。 | 采纳 | M1 先以不可变 `Frame` 转换方法表达合法路径；FramePool 与零拷贝留后续。 |
| `docs/lockwire-plan.md` | §6.1 | 事件按 `VTime` 分桶，同刻桶内由 seeded PRNG 抽取合法 linear extension，并把 RNG 步数写入 digest。 | 部分采纳 | M1 的 runner 使用 seed 奇偶做确定性 tie-break，保留 `rng_steps` 计数；完整 PRNG/swarm 留后续。 |
| `docs/lockwire-plan.md` | §10.1 | P2P 语义是字节/帧流、延迟、丢损、损坏；MVP 首选 P2P。 | 部分采纳 | M1 只实现固定延迟的无故障 P2P，drop/corrupt/reorder 留给 M4。 |
| `References/MoonECAT/hal` | `hal.mbt`、`error.mbt` | 参考项目用 `Duration(Int64)`、`pub(open) trait` 和 `pub(all) suberror` 表达 HAL 契约。 | 采纳 | 本仓库沿用 `pub(open) trait`、`suberror`、wrapper enum 的 MoonBit 形态。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 公共类型所有权 | `lockwire/core` 拥有 `Duration`、`VTime`、`EndpointId`、`ChannelId`、`Frame`、`TxEvent`、`RxEvent`、`SimDigest`。 | `@core` 与根包 re-export。 | 这些是协议无关运行接缝，后续 sim/trace/fault 均会复用。 |
| Frame 生命周期 | 不可变 `Frame` + 状态转换函数。 | `Frame::acquire`、`filled`、`sending`、`sent`、`receiving`、`received`、`released`。 | M1 可测试合法路径，同时避免提前引入 FramePool 和 mutable buffer 所有权。 |
| 线性化骨架 | `LinearizationKey` + `tx_event_precedes` + `check_rx_invariants`。 | core 单元测试与 sim runner。 | 将因果/FIFO/程序序转成可审计的纯函数。 |
| P2P runner | `P2pLink` + `run_p2p_demo(seed~)`。 | `lockwire/sim`。 | 给 S0 提供可复现 digest、事件数和 rng step，不需要场景层。 |
| 基准占位 | `BenchmarkSample`。 | `run_p2p_demo(...).benchmark`。 | M1 需要 events/s 基准入库，但当前没有真实 bench harness；占位字段记录 deterministic event count。 |

## 风险与开放问题
- M1 没有实现完整 PDES 并行推进、lookahead 调度器或真实 PRNG；只实现单桶 deterministic tie-break。后续 swarm/fault 需要扩展。
- `Endpoint` trait 已定义但没有在 runner 中动态调用，避免在 M1 过早绑定节点状态机。
- `FramePool`、zero-copy、trace schema、native/wasm digest diff 不在本轮范围。

## 实现目标
- `lockwire/core/core.mbt`：新增核心 wrapper、事件、Frame 生命周期、Medium/Reactor/Endpoint trait、digest 与 invariant helpers。
- `lockwire/core/core_test.mbt`：覆盖 FrameState 生命周期、线性化顺序和 invariant 检查。
- `lockwire/sim/moon.pkg`：导入 `mokomoking2501/lockwire/core`。
- `lockwire/sim/sim.mbt`：实现无故障 `P2pLink`、deterministic `run_p2p_demo(seed~)` 和 benchmark 占位。
- `lockwire/sim/sim_test.mbt`：覆盖同 seed 双跑 digest 一致、不同 seed 同刻 tie-break 可变、P2P lookahead。
- `lockwire/Lockwire.mbt`：re-export M1 公共入口。
- `TASKS.md`：M1 完成后移动到 `Archived Tasks` 并保留证据。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-06-26：Core 契约、PDES MVP、P2P 介质和 S0/M1 验收。
- `TASKS.md`，访问日期 2026-06-26：`M1-CORE-P2P` 当前任务与验收标准。
- `AGENTS.md`，访问日期 2026-06-26：workspace、中文研究文档、MoonBit 验证要求。
- `References/MoonECAT/hal/hal.mbt` 与 `References/MoonECAT/hal/error.mbt`，访问日期 2026-06-26：MoonBit trait、wrapper 时间类型和 `suberror` 参考形态。

