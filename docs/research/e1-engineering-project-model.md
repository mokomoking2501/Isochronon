# E1 Engineering Project Model 实现研究

## 范围
- 任务：新增工程项目模型第一片，用 typed builder 和 fixture 表达一个本地可检查工程。
- 运行阶段：headless engineering model；不生成 run plan，不执行真实 I/O。
- 证据类别：本地设计文档、本地 workspace/package 结构、本地 MoonBit 验证。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 工程设计研究 | `docs/research/e1-engineering-framework-design.md` | 已裁决 E1 先实现 `IsoProject`、`DeviceTree`、`Application`、`TaskConfig`、`LibraryRegistry`、`RuntimeProfile`，并保持 headless/offline。 | 采纳 | 直接作为 E1 模型边界，不把 UI、live commissioning 或协议桥接塞入首轮。 |
| Workspace 结构 | `moon.work`、`lockwire/`、`isocontract/`、`concord/`、`fieldbus_core/` | 现有工程是多 member workspace；各 member 用独立 `moon.mod` 和根 package facade。 | 采纳 | `isoproject/` 应作为新 workspace member，而不是进入 `lockwire` 或根目录单文件。 |
| Object/Protocol/Profile 资产 | `isocontract/contract.mbt`、`concord/Concord.mbt`、`fieldbus_core/FieldbusCore.mbt` | 已提供 contract/protocol/profile 的 package 与 symbol 入口。 | 采纳为 asset ref | E1 只登记 `ProjectAssetRef`，不重新解释 CiA 402、PROFINET 或 MoonECAT 协议语义。 |
| Lockwire backend profile | `lockwire/Lockwire.mbt`、`lockwire/core/core.mbt` | 已有 sim/replay/real backend profile 词汇。 | 采纳为运行剖面引用 | E1 的 `RuntimeProfile` 保存 backend/profile 选择，后续 E3 再生成 run/test plan。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 工程根对象 | `IsoProject` | `mokomoking2501/isoproject` root package | 将设备树、应用、任务、库/provider 与 runtime profile 收到一个可 lint 模型。 |
| 设备树 | `DeviceTree` / `DeviceNode` | typed builder / fixture | 表达工程中的 workcell、axis、fieldbus provider slot 与 runtime target。 |
| 应用与任务 | `Application` / `TaskConfig` | typed builder / lint | 对应 CODESYS Application + Task Configuration，先验证缺 task、未知 device、非法周期等静态错误。 |
| 库/provider | `LibraryRegistry` / `ProjectAssetRef` / `ProviderSlot` | fixture / lint | 记录 `lockwire`、`isocontract`、`concord`、`fieldbus_core` 与 provider harness 资产来源；不替代 `moon.work`。 |
| 运行剖面 | `RuntimeProfile` / `RuntimeProfileKind` | fixture / 后续 plan | 显式区分 `sim-native`、`sim-wasm`、`replay`、`fault-campaign`、`real-linux`、`real-embedded`，并保留 live boundary。 |

## 风险与开放问题
- E1 只实现 typed model 与 lint，不实现文本 ingest；E2 才处理 JSON/YAML-like fixture ingest。
- E1 不生成 run/test plan；E3 才把工程模型映射到 Lockwire backend、trace、observer、timeline artifact。
- `live_io_required=true` 只进入 lint report 统计，不代表已有 live evidence。
- `MoonECAT/` 与 `profinet_master/` 仍作为父仓库未跟踪本地参考资产，本轮不修改。

## 实现目标
- `moon.work`：加入 `./isoproject` workspace member。
- `isoproject/moon.mod`、`isoproject/moon.pkg`：新增本地 member 元数据。
- `isoproject/IsoProject.mbt`：新增 E1 类型、typed builders、fixture 与 lint。
- `isoproject/IsoProject_test.mbt`：覆盖正例 fixture、缺 section、坏 binding 和 runtime profile 边界。
- `isoproject/README.mbt.md`：记录 E1 offline/headless 边界。
- `TASKS.md`：归档 E1，保留 E2/E3/E4 后续任务。

## 来源
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-02：E1 模型边界与非目标。
- `TASKS.md`，访问日期 2026-07-02：E1 验收项。
- `moon.work`，访问日期 2026-07-02：workspace member 形状。
- `isocontract/contract.mbt`、`concord/Concord.mbt`、`fieldbus_core/FieldbusCore.mbt`、`lockwire/Lockwire.mbt`，访问日期 2026-07-02：本地资产引用来源。
