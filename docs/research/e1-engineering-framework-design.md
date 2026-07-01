# E1 工程化主框架设计研究

## 范围
- 任务：参考 TwinCAT、CODESYS 等工程系统的项目组织经验，重新审视 Isochronon 主框架如何从“运行底座 + 协议资产”推进为可用工程。
- 运行阶段：docs/workflow；后续进入 MoonBit workspace 成员与本地包实现。
- 证据类别：本地架构文档 / 本地实现状态 / Web 官方资料。
- 非目标：不复制 TwinCAT/CODESYS IDE，不实现 IEC 61131 编译器，不把在线调试或 live workbench 直接塞进首轮架构；首轮只定义工程项目模型、可检查的运行计划边界和离线 wasm timeline artifact。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon 架构 | `docs/Isochronon-architecture.md` §1/§4/§6/§7 | 已定义能力向量、Object Contract、Protocol Contract、fieldbus-core、Lockwire、六件套接入清单和 W-1..W5 路线。 | 采纳 | 这是主框架的语义骨架；工程层应编排这些工件，而不是替代它们。 |
| Lockwire 计划 | `docs/lockwire-plan.md` §0/§4/§11/§13 | Lockwire 是 deterministic run-test substrate，负责 frame/time/event/fault/trace/scenario/resource/observe/backend profile。 | 采纳 | 工程项目的 run/test plan 应落到 Lockwire 后端矩阵，而不是把 runtime 逻辑写进项目模型。 |
| 当前 TASKS | `TASKS.md` | 当前无 `Open`，仅剩发布、live NIC、真实设备、pcap/tshark、认证等 `Blocked` 验证项。 | 采纳 | 需要新一轮工程化 backlog，先补主框架结构完整性，再恢复 dev-loop 实现入口。 |
| CODESYS Application | <https://content.helpme-codesys.com/en/CODESYS%20Development%20System/_cds_obj_application.html> | Application object 管理创建应用所需的项目对象，其子树包含 task configuration 以及被应用实例化的 POU 等对象。 | 采纳 | Isochronon 需要显式 `Application`，把对象契约、协议流程、任务配置和 runtime binding 组织到同一个工程树。 |
| CODESYS Task Configuration | 同上 Application 子对象说明 | task configuration 属于 Application 子树，用来控制应用程序处理。 | 采纳 | Isochronon 应把周期、优先级、deadline、profile 后端映射成工程级 `TaskConfig`，再由 Lockwire/real backend 执行。 |
| CODESYS Library Manager | <https://content.helpme-codesys.com/en/CODESYS%20Development%20System/_cds_obj_library_manager.html> | Library Manager 管理工程库与 placeholder 配置。 | 采纳 | 本仓库已经使用本地包、virtual package、overrides、参考资产；工程层需要 `LibraryRegistry`/provider slot 记录来源、版本和 override，而不是散落在 smoke 包里。 |
| CODESYS Runtime | <https://www.codesys.com/products/codesys-runtime.html> | Runtime 适配设备能力，可运行在有/无 OS 的设备上，并通过扩展包支持 fieldbus 等能力。 | 采纳 | Isochronon 应有 `RuntimeProfile`：`sim-native`、`sim-wasm`、`real-linux`、`real-embedded`、`replay`、`fault-campaign` 等能力矩阵。 |
| Beckhoff TwinCAT | <https://www.beckhoff.com/en-us/products/automation/twincat/> | TwinCAT 将 PC-based system 变为 real-time control system，并区分 engineering/runtime components；提供 PLC/NC/CNC/robotics runtime、trace、software oscilloscope、diagnostics、project management。 | 采纳其工程分层，拒绝 IDE 克隆 | 采纳“工程与运行分离、project management、trace/diagnostics 一体化”的思想；不采纳 Visual Studio/IDE 深耦合路径。 |
| 本地协议资产 | `fieldbus_core/`、`isocontract/`、`concord/`、`MoonECAT/`、`profinet_master/` | 已有 Object Contract、ProtocolMonitor、ObserverBackend、profile/package 资产和只读本地参考协议栈。 | 采纳 | 工程层应登记资产与绑定关系；不能把协议栈源码直接并入 Lockwire 或根 API。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 工程根对象 | `IsoProject` | 新 workspace member：`isoproject/` | Isochronon 根是 workspace/method，不适合塞成单一 root package；`isoproject` 可编排 `lockwire`、`isocontract`、`concord`、`fieldbus_core`，保持 Lockwire 协议无关。 |
| 设备组织 | `DeviceTree` / `DeviceNode` / `BusNode` / `RuntimeTarget` | `isoproject/model` | 对应 CODESYS device tree/TwinCAT project 的工程视角；把 EtherCAT/CANopen/Modbus/PROFINET/zenoh 都登记为能力向量节点，而不是早期桥接。 |
| 应用组织 | `Application` / `ProgramUnitRef` / `ObjectSetRef` / `ProtocolSessionRef` | `isoproject/model` | 把 Object Contract 与 Protocol Contract 作为应用资产引用，避免把控制面流程混入 Lockwire runtime。 |
| 任务配置 | `TaskConfig` / `TaskBinding` | `isoproject/model`、后续 `isoproject/plan` | 对应 CODESYS task configuration；周期、优先级、deadline、clock domain、backend profile 先作为可 lint 数据，再映射到 Lockwire scenario/real backend。 |
| 库与 provider | `LibraryRegistry` / `ProviderSlot` / `AssetRef` | `isoproject/model` | 吸收 CODESYS Library Manager/placeholder 思路；对应本仓库 virtual package、overrides、本地协议资产和 `References/` 记录。 |
| 运行剖面 | `RuntimeProfile` / `RunProfile` / `BuildProfile` | `isoproject/plan` | 吸收 TwinCAT engineering/runtime 分离；同一工程能生成 sim/replay/real/wasm/fault plan，不把运行后端写死在应用模型；离线 wasm timeline viewer 作为 `sim-wasm` plan artifact 交付。 |
| 验收记录 | `CommissioningFlow` / `EvidenceSlot` / `RunArtifact` | `isoproject/commissioning` | 把 scan/import/check/run/record/replay/report 和 wasm timeline artifact 变成工程交付件；live/pcap/认证缺失时保持 missing evidence，不伪造完成。 |
| CLI/工作台边界 | `iso project check/plan/report` 形态 | 后续 `cmd/` 或单独 workbench | 先做 headless 工程闭环；离线 wasm timeline 是 report artifact，不等于在线 workbench；GUI、在线 device scan、可视树和 task monitor 后置。 |

## 设计判断
- 主框架应先补“工程项目模型”，而不是直接做协议栈桥接层。桥接层只能证明某个 provider 能跑；工程层要证明项目如何声明设备、应用、任务、库、运行剖面、证据和验收。
- `lockwire` 继续只拥有 run-test substrate 与 driver/native stub，不承载工程语义；工程模型通过 plan artifact 调用 Lockwire。
- `isocontract` 和 `concord` 继续拥有对象/协议语义；工程模型只引用 contract/protocol id、asset ref 和 binding，不重新解释 CiA 402、PROFINET 或 zenoh 语义。
- `fieldbus_core` 继续拥有协议/profile 本地抽象；工程模型登记其 library/provider 能力，不把 `fieldbus_core` 变成 IDE 项目系统。
- `MoonECAT/`、`profinet_master/` 这类本地参考资产应作为 provider/evidence slot 登记，默认只读消费；只有协议包自身承担具体接入与最小主站控制库交付件。
- 浏览器 wasm timeline viewer 不应作为脱离工程模型的单独 UI 任务推进；它应消费 E3 run/test plan 生成的 event stream，并在 E4 commissioning report 中以离线 artifact/evidence slot 出现。
- `lockwire/zenoh-boundary` 如果只是生成 zenoh 订阅主题、key/topic glue 或桥接配置，不应成为新的工程任务；本地 zenoh object mirror/session 已由 `fieldbus_core/zenoh_mirror` 承担，真实 zenohd/zenoh-pico 互通继续留在 locked validation。

## 风险与开放问题
- 文本格式先不急于定 YAML/TOML/JSON：首轮优先 typed builder 与 deterministic fixture，避免格式设计牵引模型失真。
- 工程模型不能声称 live commissioning；缺硬件、pcap、tshark、认证工具时必须保持 `EvidenceSlot.missing`。
- `LibraryRegistry` 与 MoonBit `moon.mod`/`moon.work` 的边界需小心：工程层记录“项目使用什么能力”，不替代 MoonBit 包管理。
- 需要避免 “TwinCAT/CODESYS 克隆” 范围膨胀：IDE、在线编辑、IEC 语言、热下载、visual task monitor 都应后置为 workbench/UI，而非 E1 模型目标；E3/E4 只接收离线 wasm timeline artifact。
- `isoproject` 名称仍需在首轮实现前确认是否足够稳定；若更偏产品化，也可命名为 `isoengineer`，但不应放进 `lockwire`。

## 实现目标
- `TASKS.md`：新增 Engineering Framework backlog，恢复可执行 `Open` 队列。
- `isoproject/`：后续新增 workspace member，提供 typed engineering project model 与 fixtures。
- `isoproject/model/`：后续定义 `IsoProject`、`DeviceTree`、`Application`、`TaskConfig`、`LibraryRegistry`、`RuntimeProfile` 等工程级类型。
- `isoproject/plan/`：后续把工程模型转换为 deterministic run/test plan artifact，并为 `sim-wasm` 生成 timeline event stream/artifact 描述。
- `isoproject/commissioning/`：后续建立离线 commissioning report/evidence slot，包含 wasm timeline artifact slot，不伪造 live evidence。

## 来源
- `docs/Isochronon-architecture.md`，访问日期 2026-07-01：主框架能力向量、Object Contract、Protocol Contract、六件套路线。
- `docs/lockwire-plan.md`，访问日期 2026-07-01：Lockwire run-test substrate、backend profile、trace/replay/fault/scenario 边界。
- `TASKS.md`，访问日期 2026-07-01：当前无 `Open`，需补工程化 backlog。
- <https://www.beckhoff.com/en-us/products/automation/twincat/>，访问日期 2026-07-01：TwinCAT engineering/runtime 分离、project management、trace/diagnostics/runtime 思路。
- <https://content.helpme-codesys.com/en/CODESYS%20Development%20System/_cds_obj_application.html>，访问日期 2026-07-01：CODESYS Application object、task configuration、POU 子树。
- <https://content.helpme-codesys.com/en/CODESYS%20Development%20System/_cds_obj_library_manager.html>，访问日期 2026-07-01：CODESYS Library Manager 与 placeholder 管理思路。
- <https://www.codesys.com/products/codesys-runtime.html>，访问日期 2026-07-01：CODESYS Runtime 的设备能力适配、OS/no-OS 与 fieldbus 扩展边界。
