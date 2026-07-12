# M0-SKELETON MoonBit 骨架研究

## 范围
- 任务：建立 Isochronon workspace 与 Lockwire 成员模块的 MoonBit M0 skeleton，使仓库从纯规划文档进入可检查工程。
- 运行阶段：docs/workflow，Lockwire MVP `M0 Skeleton`。
- 证据类别：本地文档 / 本地参考实现 / 本地工具链。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `docs/lockwire-plan.md` | §14.3 `M0 Skeleton` | M0 要求包拆分、README、示例骨架、CI skeleton，并以 `moon test` 可跑作为完成判据。 | 采纳 | 当前仓库尚无 `moon.mod`，M0 是进入后续 dev-loop 的前置条件。 |
| `docs/lockwire-plan.md` | §4.1、§14.2 | Lockwire MVP 包含 `core`、`sim`、`scenario`、`trace`、`fault`、`resource`、`observe` 等层，首期不做完整协议栈。 | 采纳 | 包骨架应先固定命名与依赖方向，但不提前实现 PDES、trace、fault 语义。 |
| `docs/Isochronon-architecture.md` | §6 | 顶层体系包含 Lockwire、isocontract、concord、fieldbus-core 与多个协议包。 | 部分采纳 | 本轮只落 Lockwire skeleton；Contract/协议层进入 backlog，避免 M0 扩散。 |
| `docs/clock-layer.md` | §3、§4 `P0` | `lockwire/clock` 是 tier-0 包，需要后续类型层与 VirtualClock。 | 采纳为后续项 | M0 仅创建包入口；P0-CLOCK-KERNEL 另列任务实现。 |
| `References/MoonECAT` | `moon.mod`、`moon.pkg`、`cmd/main/moon.pkg` | 参考项目使用新版 `moon.mod` / `moon.pkg`，根包可为空或做 facade，CLI 用 `options("is-main": true)`。 | 采纳 | 与当前 `moon 0.1.20260618` 工具链一致。 |
| `moon new` 临时样例 | `$env:TEMP/moon-new-shape` | 当前模板默认 `preferred_target = "wasm-gc"`，根包 + `cmd/main`，README 指向 `README.mbt.md`。 | 采纳 | M0 的 `lockwire` 成员模块使用同类最小工程形态，不复制临时 Git 元数据。 |
| `moon work` 本地帮助 | `moon work --help`、`moon work init lockwire` | 当前 workspace manifest 为 `moon.work`，成员写作 `members = ["./lockwire"]`，新增成员命令是 `moon work use`。 | 采纳 | 用户确认 Isochronon 是 workspace；根目录不应是单个 umbrella module。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 工作区命名 | 根目录使用 `moon.work` 表示 Isochronon workspace，`lockwire/` 是第一个成员模块。 | `moon check` / `moon test` 从 workspace root 运行。 | Isochronon 是框架容器，不应把所有后续工件压入一个 umbrella module。 |
| 模块命名 | `lockwire` 成员模块使用 `mokomoking2501/lockwire`。 | `@lockwire` facade 与 `@core` 等子包。 | 与路线图中的独立 artifact 命名一致，后续可继续增加 `isocontract`、`concord` 等成员。 |
| 包骨架 | 为 `lockwire/core`、`clock`、`sim`、`scenario`、`trace`、`fault`、`resource`、`observe` 建立最小 public package id。 | `lockwire` 根包 `package_ids()` smoke 导入所有骨架包。 | 证明包路径和依赖方向可编译，同时避免伪实现。 |
| M0 API | `lockwire/core` 暴露 `MvpStage`、`BackendProfile` 与标签函数。 | README 示例、smoke test、CLI help。 | 给 README 和测试一个稳定、低风险的公共面；后续任务可替换为真实 core API。 |
| CLI | `lockwire/cmd/main` 打印 M0 skeleton 帮助和当前包列表。 | `moon run lockwire/cmd/main`。 | 满足可运行入口，不绑定任何真实 I/O 或模拟语义。 |

## 风险与开放问题
- M0 不应声称已实现 deterministic simulation；所有 PDES、trace、fault、resource 行为留给后续任务。
- 后续 `isocontract`、`concord`、`fieldbus-core` 等 workspace 成员尚未创建，M0 只固定 `lockwire` 成员路径。
- CI skeleton 未绑定远端 runner；本轮以本地 `moon check` / `moon test` 作为可验证入口。

## 实现目标
- `TASKS.md`：建立可持续 backlog，并将 M0 设为首个 Open 项。
- `moon.work`：建立 Isochronon workspace。
- `lockwire/moon.mod` / `lockwire/moon.pkg`：建立 Lockwire 成员模块与根 facade 依赖。
- `lockwire/*`：建立 M0 包骨架和最小 smoke API。
- `lockwire/cmd/main`：提供可运行入口。
- `README.mbt.md` 与 `lockwire/README.mbt.md`：说明 workspace、成员模块、包结构与本地命令。
- `AGENTS.md`：记录本仓库的最小协作约束。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-06-26：Lockwire MVP、M0-M7 阶段、包结构与验收。
- `docs/Isochronon-architecture.md`，访问日期 2026-06-26：Isochronon 分层、Contract Kernel 与长期包布局。
- `docs/clock-layer.md`，访问日期 2026-06-26：`lockwire/clock` P0 任务边界。
- `References/MoonECAT/moon.mod` 与 `References/MoonECAT/cmd/main/moon.pkg`，访问日期 2026-06-26：新版 MoonBit 包元数据与 CLI 包写法。
- `moon 0.1.20260618` 与临时 `moon new` 样例，访问日期 2026-06-26：当前工具链模板形态。
- `moon work --help`、`moon work init lockwire`，访问日期 2026-06-26：当前 MoonBit workspace manifest 与成员路径写法。
