# W0 CiA 402 Profile 研究

## 范围
- 任务：将 CiA 402 状态机抽为协议无关 profile + object contract 层，并以本地包形式接入 MoonECAT 协议资产。
- 运行阶段：simulation/offline contract/profile validation；不进入 EtherCAT native I/O、真实设备或发布阶段。
- 证据类别：本地架构文档、本地 W-1 契约核、本地 MoonECAT DS402 资产。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 架构路线 | `docs/Isochronon-architecture.md` §5.4、§7 `W0` | W0 要把 CiA 402 状态机从 CoE 专用提升为协议无关 profile，登记 `controlword/statusword/mode/target/actual/fault` 对象契约，并证明 Protocol AST 的 enable/fault/reset 流程可投影。 | 采纳 | 这是 W0 的直接验收来源。 |
| W-1 契约核 | `isocontract/contract.mbt`、`concord/protocol_ast/protocol_ast.mbt` | 已有 Object Contract、binding AST、lint、ObjectMonitor、Protocol AST、local projection、ProtocolMonitor。 | 采纳 | W0 只需要定义 profile 数据和协议流程，不再重复实现 monitor。 |
| MoonECAT DS402 启动输出 | `MoonECAT/runtime/run.mbt` | `derive_startup_outputs_with_commands` 会在 DS402 通道存在时为 `0x6040:0` controlword 写入 `0x0006`，并按 `0x6060:0` mode 映射或 mailbox command 预置 mode。 | 采纳 | 证明本地资产已经把 DS402 controlword/mode 当作启动关键对象处理。 |
| MoonECAT DS402 测试 | `MoonECAT/runtime/runtime_wbtest.mbt` | 测试覆盖 `0x6040` controlword、`0x6041` statusword、`0x6060` mode、`0x607A` target position、`0x6064` actual position 的 PDO/SDO 数据。 | 采纳 | W0 的 profile 对象常量和 CoE binding 以这些本地证据为来源。 |
| MoonECAT runtime monitor | `MoonECAT/runtime/monitor.mbt`、`MoonECAT/runtime/verdict.mbt` | 现有 monitor 绑定 EtherCAT runtime snapshot 与 WKC/DC/startup/PDO readiness。 | 拒绝直接依赖 | W0 profile 必须协议无关；MoonECAT 后续只提供 binding/adapter，不应污染 profile 核。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| CiA 402 状态空间 | `Cia402State` 封闭 enum + `ControlwordCommand` | `mokomoking2501/fieldbus_core/profile_cia402` | 状态空间必须穷尽检查，不能用开放扩展枚举。 |
| typestate | `DriveSwitchOnDisabled`、`DriveReadyToSwitchOn`、`DriveSwitchedOn`、`DriveOperationEnabled`、`DriveFault` 分立 wrapper | wrapper method 只暴露合法迁移 | MoonBit 无需 GADT；分立类型足够表达 enable/reset 主路径，非法迁移没有方法。 |
| statusword 解码 | `decode_statusword` 先按 `0x006F` mask 匹配状态 pattern，再把剩余 bit3 fallback 为 `Fault` | 覆盖 `0x000F` Fault Reaction Active 与 `0x0008` Fault | 避免把 fault reaction pattern 误判成 fault，同时保留未知 fault bit 的保守降级。 |
| 对象契约 | `cia402_object_contracts` | 返回 `@isocontract.ContractRegistry` | 复用 W-1 ObjectMonitor 与 lint；对象语义独立于 CoE/CANopen。 |
| CoE binding 数据 | `Cia402ObjectBinding` + OD index/subindex 常量 | `cia402_coe_bindings` | 当前不 import MoonECAT，先把 MoonECAT 资产中用到的对象索引固化为 profile binding 数据。 |
| 控制协议 | `cia402_enable_fault_reset_protocol` | 返回 `@protocol_ast.GlobalProtocol` | 复用 W-1 local projection 与 ProtocolMonitor，覆盖 enable/fault/reset 流程。 |

## 风险与开放问题
- 本轮不改 MoonECAT 源码，也不让 MoonECAT import `fieldbus_core`；真正协议适配包留给后续任务。
- CiA 402 完整状态机还有 Quick Stop、Fault Reaction Active 等细节；W0 MVP 覆盖 enable/fault/reset 主路径，并保留封闭状态枚举。
- `ObjectBinding` 还没有 index/subindex 字段，因此 profile 同时提供 `Cia402ObjectBinding` 数据表和 trace label binding；后续可扩展 binding AST。
- Windows native/full workspace 测试需要先加载 VS/MSVC 环境；普通 shell 下会因 `INCLUDE/LIB` 缺失报 `stddef.h` 找不到，使用 `vcvars64.bat` 后已验证全量 `moon test` 可通过。

## 实现目标
- `fieldbus_core/`：新增本地 MoonBit module 与 facade。
- `fieldbus_core/profile_cia402/`：实现状态机、typestate wrapper、CoE binding 常量、对象契约 registry、Protocol AST 和 trace monitor 测试。
- `isocontract/contract.mbt`：补 `Schema::I8`，用于 CiA 402 mode of operation。
- `README.mbt.md`：登记 W0 本地 package。
- `TASKS.md`：W0 完成后归档，保留 M7 后置。

## 验证补记
- 2026-06-27 在普通 PowerShell 下直接跑 native/all 测试时，native C 编译阶段报 `C:\Users\afate\.moon\include\moonbit.h(27): fatal error C1083: 无法打开包括文件: “stddef.h”: No such file or directory`。
- 2026-06-27 使用 `cmd.exe /d /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test'` 复测，`vcvars64.bat` 输出 `Environment initialized for: 'x64'`，随后全量 `moon test` 通过：`67 passed, 0 failed [wasm-gc]`，`2238 passed, 0 failed [native]`。
- 结论：该问题不是 W0 profile 或协议资产源码缺陷，而是 Windows native target 缺少临时 MSVC include/lib 环境；后续 native 验证应显式包裹 `vcvars64.bat` 或等价 VS Developer Command Prompt。

## 来源
- `docs/Isochronon-architecture.md`，访问日期 2026-06-27：W0 scope、typestate 约束、对象契约与 Protocol AST 验收。
- `isocontract/contract.mbt`，访问日期 2026-06-27：Object Contract、binding、lint 与 ObjectMonitor API。
- `concord/protocol_ast/protocol_ast.mbt`，访问日期 2026-06-27：Protocol AST、local projection 与 ProtocolMonitor API。
- `MoonECAT/runtime/run.mbt`，访问日期 2026-06-27：DS402 startup outputs 使用 `0x6040` controlword 与 `0x6060` mode。
- `MoonECAT/runtime/runtime_wbtest.mbt`，访问日期 2026-06-27：DS402 PDO/SDO 测试覆盖 `0x6040`、`0x6041`、`0x6060`、`0x607A`、`0x6064`。
- `C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat`，访问日期 2026-06-27：初始化 x64 MSVC native 编译环境后全量 `moon test` 通过。
