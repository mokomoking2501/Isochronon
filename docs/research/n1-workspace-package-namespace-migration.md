# N1 工作区 MoonBit 包用户名迁移研究

## 范围

- 任务：把 Isochronon workspace 内由旧用户名发布的 MoonBit 模块统一改为 `mokomoking2501`，并同步所有引用模块。
- 运行阶段：包元数据、离线构建与发布准备；不涉及 NIC、设备、pcap 或实时运行。
- 证据类别：本地工作区配置、源码、测试、脚本与文档。
- 非目标：不重命名 `lockwire/`、`profinet_master/` 等本地目录，不修改 Git remote，也不替换 `C:\Users\afate` / `C:/Users/afate` 等本机账户路径。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| workspace 成员清单 | `moon.work` | `lockwire`、`isocontract`、`concord`、`fieldbus_core`、`isoproject`、`isoproject_workbench_frontend`、`MoonECAT` 与 `profinet_master` 以原目录名组成同一 workspace。 | 采纳 | 目录结构稳定，迁移只应改变模块发布 identity。 |
| 模块元数据 | 各 member `moon.mod` | 六个根仓库模块使用 `afate/*`；`profinet_master` 使用 `Afate2023/profinet_master`；`MoonECAT` 已使用 `mokomoking2501/MoonECAT`。 | 采纳 | `moon.mod` 的 `name` 是 package path 的根，必须先统一。 |
| 包引用 | 各 member `moon.pkg`、`moon.mod` import、plugin `implement` / `overrides` | 导入、虚拟包实现和测试 fixture 以完整 package path 表达依赖关系。 | 采纳 | 任一旧前缀残留都会使跨模块解析或 plugin override 失配。 |
| 运行时 identity | `fieldbus_core/cia402_scenario_loop/runtime_adapter_manifest.mbt`、`isoproject/IsoProject.mbt` 及测试 | provider ID 是 canonical manifest digest 的输入，固定 digest/fixture 会随用户名变化。 | 采纳 | 不能把该变化当作普通文本替换；必须重算 digest 并校验所有消费者。 |
| 构建和契约入口 | workbench PowerShell、Hurl、前端 bundle 路径 | `_build` 输出路径和 API fixture 包含 module identity。 | 采纳 | 需要更新可执行入口和断言，而不是只让源码通过类型检查。 |
| 历史来源与本机路径 | `docs/research/*` 中的 Git URL、`C:/Users/afate/...` 文本 | 有些 `Afate2023` 是历史 clone URL，有些 `afate` 是 Windows 用户目录。 | 拒绝替换 | 它们不是当前 MoonBit 模块发布名，改动会损坏可追溯性或本机命令。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 发布 identity | 每个 workspace member 的 `moon.mod name` 统一为 `mokomoking2501/<module>` | MoonBit module resolver | 保持目录、API 符号和工程组织不变，只执行明确的 breaking package-path migration。 |
| 跨模块引用 | 所有 `moon.pkg` import 与 `moon.mod` dependency 精确跟随新的 module root | 编译器、plugin resolver、测试包 | 避免新旧身份同时存在。 |
| 运行时 provenance | manifest/provider/package ID 与 canonical digest 一起重新生成 | workbench registry、runner、Hurl/PowerShell fixture | package identity 是协议 runtime resource 的可校验组成部分。 |
| 接口证据 | 用 `moon info` 重生成接口而非手改生成文件 | `pkg.generated.mbti` / tracked `pkg.mbti` | 让公开 API 变更可审查并避免生成物漂移。 |

## 风险与开放问题

- 这是有意的 breaking change：下游使用方必须从 `afate/...` 或 `Afate2023/...` 改为 `mokomoking2501/...`。
- `profinet_master/` 与 `MoonECAT/` 是嵌套 Git worktree；只修改其 package metadata 和引用，不覆盖已有无关工作树变更。
- `provider_id` 改变会修改 manifest digest，必须由实际 canonicalizer 结果更新 fixture，不能猜测常量。
- 历史 Git URL 与 Windows 账户路径不属于 package identity，残留审计需要明确排除。

## 实现目标

- 各 member `moon.mod`：更新模块 `name` 与本地 module dependency。
- 各 member `moon.pkg`：更新 import、`implement`、`overrides` 等 package path。
- `fieldbus_core/cia402_scenario_loop/` 与 `isoproject/`：更新 provider identity、canonical digest 和 fixtures。
- `scripts/`、Hurl、README、设计/研究文档：更新当前 package identity 与 build output path，保留历史 URL/本机路径。
- `lockwire/plugin_slot/pkg.mbti` 和 `profinet_master` tracked interfaces：由 `moon info` 生成并审查。

## 来源

- `TASKS.md`，访问日期 2026-07-12：M7 packaging 状态与本任务的发布身份裁决关系。
- `moon.work`，访问日期 2026-07-12：workspace member 边界。
- `lockwire/moon.mod`、`isocontract/moon.mod`、`concord/moon.mod`、`fieldbus_core/moon.mod`、`isoproject/moon.mod`、`isoproject_workbench_frontend/moon.mod`、`profinet_master/moon.mod`、`MoonECAT/moon.mod`，访问日期 2026-07-12：现有模块发布名。
- `git grep -n -e afate -e Afate2023`，访问日期 2026-07-12：跨模块引用、fixture、脚本和文档盘点。
