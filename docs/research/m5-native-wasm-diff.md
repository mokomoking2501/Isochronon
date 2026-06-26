# M5-NATIVE-WASM-DIFF 原生 / Wasm 差分研究

## 范围
- 任务：建立 native-sim 与 wasm-sim 对同一场景的 digest 对比闭环。
- 运行阶段：simulation/offline，M5 Native/Wasm Diff。
- 证据类别：本地 / 设计文档 / 工具链实测。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `docs/lockwire-plan.md` | §11.2 | 要求同 seed 下 trace digest、rng step、event count、state digest 一致；允许 wall-clock/UI 帧率差异。 | 采纳 | M5 脚本比较 backend-neutral digest 行，覆盖 trace digest、rng_steps、event_count。 |
| `docs/lockwire-plan.md` | §14.3 | `M5 Native/Wasm Diff` 的完成判据是 native-sim 与 wasm-sim 同场景 digest 一致。 | 采纳到 CLI/script MVP | 本轮不实现浏览器 timeline viewer，只提供 wasm target runner 和差分脚本。 |
| `docs/Isochronon-architecture.md` | §5.3、§6.5 | 跨后端确定性差分是 CI 执行点，同 seed 需产生逐字节相同 trace。 | 部分采纳 | 当前先固定 P2P smoke digest 行；seed pool 和 medium matrix 留后续扩展。 |
| `lockwire/trace/trace.mbt` | `TraceLog::digest` | digest 混入 `backend` 字段，因此 `SimNative` 与 `SimWasm` 的完整 trace digest 会不同。 | 保留并补充 | 完整 digest 继续保留 backend 区分；新增 `portable_digest` 专供跨 target 差分。 |
| `lockwire/sim/sim.mbt` | `run_p2p_demo` | 同 seed P2P 场景稳定，seed 影响同一虚拟时间 tie break。 | 采纳 | M5 的首个跨 target 场景使用 P2P smoke，避免引入未完成 segment/fabric 语义。 |
| 本地工具链 | `moon test --target native lockwire\sim` | 普通 shell 下 MSVC 缺 `INCLUDE/LIB`，报 `stddef.h` 找不到；包裹 `VsDevCmd.bat` 后通过。 | 采纳为脚本前置 | `scripts/m5-native-wasm-diff.ps1` 自动定位 VS DevCmd；不改用户全局环境。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 跨 target digest | `TraceLog::portable_digest(seed)` 忽略 backend 标签，保留事件、vtime、payload、rng、seed、节点与介质字段。 | `@trace.TraceLog::portable_digest`。 | 完整 trace 仍能区分 backend，M5 对比面只比较语义等价字段。 |
| M5 场景指纹 | `DiffFingerprint { scenario, seed, digest }`。 | `@wasm.p2p_fingerprint`、`@wasm.p2p_digest_line`。 | CLI/script 可输出稳定单行，方便 CI 比较。 |
| 目标后端 runner | `cmd/main m5-digest --seed N`。 | `moon run --target wasm lockwire/cmd/main -- m5-digest --seed 42` 与 native 对称命令。 | 避免脚本解析普通测试输出；同一主包可在 native/wasm 下运行。 |
| Windows native 环境 | PowerShell 脚本包裹 `VsDevCmd.bat`。 | `scripts/m5-native-wasm-diff.ps1 -Seed 42`。 | 本机 native 执行需要临时 VS include/lib 环境，脚本可复现且不污染全局。 |

## 风险与开放问题
- 本轮不是浏览器 UI / timeline viewer；只证明 wasm target runner 与 native runner 的 P2P digest 一致。
- `portable_digest` 忽略 backend 标签是有意行为；完整 `TraceLog::digest` 仍用于检查 backend-specific trace 差异。
- M5 目前只有 P2P smoke 场景；seed pool、medium matrix、scenario/fault/resource 组合差分留后续。
- Windows native 运行依赖 Visual Studio DevCmd；非 Windows 或自定义 VS 安装路径需传入 `-VsDevCmd` 或改脚本适配。

## 实现目标
- `lockwire/trace/trace.mbt`：新增 `TraceLog::portable_digest`，并测试 backend-specific digest 与 portable digest 的区别。
- `lockwire/wasm`：新增 M5 portable digest 包，提供 P2P 指纹和 digest line。
- `lockwire/cmd/main`：新增 `m5-digest --seed N` 输出稳定 digest line。
- `scripts/m5-native-wasm-diff.ps1`：分别运行 native/wasm target 并比较 digest line。
- README / `TASKS.md`：记录 M5 命令、边界和验证证据。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-06-26：M5 native/wasm 差分、backend profile、digest 一致性要求。
- `docs/Isochronon-architecture.md`，访问日期 2026-06-26：跨后端确定性差分与 CI 矩阵定位。
- `lockwire/trace/trace.mbt`，访问日期 2026-06-26：现有 trace digest 混入 backend 的行为。
- `lockwire/sim/sim.mbt`，访问日期 2026-06-26：P2P deterministic smoke 场景和 seed 行为。
- 本机 MoonBit 工具链，访问日期 2026-06-26：`moon run --target wasm lockwire\cmd\main -- m5-digest --seed 42` 与 VS DevCmd 包裹的 native 命令输出同一 digest 行。
