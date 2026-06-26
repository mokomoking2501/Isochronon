# M6-SEGMENT-TOY 线段介质研究

## 范围
- 任务：实现 EtherCAT-like segment medium demo，但不引入协议语义。
- 运行阶段：simulation/offline，M6 Segment Toy。
- 证据类别：本地 / 设计文档 / 代码实现。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `docs/lockwire-plan.md` | §10.2 | `SegmentInterpreter` 用于 EtherCAT-like segment、on-the-fly processing、线序遍历；语义是按拓扑线序遍历、每站点在途读写 `FrameWindow`、累加端口延迟、不解释寄存器语义。 | 采纳到 toy | 本轮实现 `SegmentLine`、`SegmentNode`、`FrameWindow`、`SegmentHop`、`SegmentRun`，只处理 payload 窗口和延迟。 |
| `docs/lockwire-plan.md` | §14.3 | `M6 Segment Toy` 完成判据是线序遍历、在途窗口、端口延迟可视化。 | 采纳 | `run_segment_toy` 固定 line-3，`timeline_text` 输出可检查的延迟时间线。 |
| `docs/Isochronon-architecture.md` | §2.1 | SegmentInterpreter 是厚介质，特征非确定性是环路传播和 DC 相位；协议语义不应在 Lockwire 层裁决。 | 部分采纳 | M6 只保留线序和端口延迟；DC 相位、FMMU/SM、WKC/ESM verdict 留给后续协议/clock 层。 |
| `lockwire/sim/sim.mbt` | M1 P2P | 已有 `P2pLink`、`run_p2p_demo` 和 deterministic digest。 | 扩展 | Segment toy 放在 `lockwire/sim`，复用 `VTime`、`Duration`、`SimDigest`，避免提前拆 `lockwire-media`。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 线段拓扑 | `SegmentLine { name, nodes }`。 | `SegmentLine::run(payload, start, seed)`。 | 用数组顺序作为线序，不引入交换、仲裁或协议状态。 |
| 节点与端口延迟 | `SegmentNode { id, name, port_delay, window_* }`。 | `SegmentNode::new(...).with_window_write(...)`。 | 每个节点只声明端口延迟和可选窗口改写。 |
| 在途窗口 | `FrameWindow` 记录 offset、length、before/after digest。 | `SegmentHop.window`。 | 可以观察 on-the-fly processing，而不暴露协议寄存器含义。 |
| 可视化 | `SegmentRun::timeline_text()`。 | `moon run lockwire/cmd/main -- m6-segment --seed 42`。 | 文本 timeline 可被 README、CI、wasm target 和后续 viewer 复用。 |

## 风险与开放问题
- M6 不实现 EtherCAT WKC、ESM、SDO、PDO、FMMU/SM 或 DC latch verdict。
- M6 不实现 VirtualBus 真实轨迹差分、segment/fabric matrix 或浏览器 timeline viewer。
- `FrameWindow` 的 payload digest 只是 toy 可视化指纹，不是协议 payload 语义。
- 后续若拆出 `lockwire-media`，应保持本轮 `SegmentLine` 测试作为迁移回归。

## 实现目标
- `lockwire/sim/sim.mbt`：新增 `SegmentNode`、`FrameWindow`、`SegmentHop`、`SegmentRun`、`SegmentLine`、`run_segment_toy`。
- `lockwire/sim/sim_test.mbt`：覆盖线序、窗口改写、端口延迟累加、timeline 文本和同 seed digest 稳定。
- `lockwire/cmd/main`：新增 `m6-segment --seed N` 输出 timeline。
- README / `TASKS.md`：记录 M6 命令、边界和验证证据。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-06-26：SegmentInterpreter 语义、M6 完成判据、协议语义禁入规则。
- `docs/Isochronon-architecture.md`，访问日期 2026-06-26：介质家族表与 SegmentInterpreter 的厚介质定位。
- `lockwire/sim/sim.mbt`，访问日期 2026-06-26：P2P sim、`VTime`、`Duration`、`SimDigest` 复用面。
