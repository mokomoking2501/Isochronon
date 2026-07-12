# CL4 MoonECAT CiA 402 Adapter 研究

## 范围
- 任务：新增本地 MoonECAT CiA 402 adapter 包，把本地 `MoonECAT/` DS402 资产映射成 `fieldbus_core/profile_cia402` 对象绑定和 trace 事件，不改 MoonECAT 源码。
- 运行阶段：offline/synthetic trace conformance；不进入 EtherCAT native I/O、真实设备、外部 oracle 或发布阶段。
- 证据类别：本地 MoonECAT 源码、本地 W0 profile、本地 CL3 ObserverBackend。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| CL4 backlog | `TASKS.md` `CL4-MOONECAT-CIA402-ADAPTER` | 要求 adapter 从本地 DS402 `controlword/statusword/mode/target/actual/fault` 资产生成 canonical binding/trace fixture，并同时通过 ObjectMonitor、ProtocolMonitor/ObserverBackend；父仓库提交不得纳入 `MoonECAT/` 子仓库内容。 | 采纳 | 直接定义本轮验收边界。 |
| W0 profile | `fieldbus_core/profile_cia402/profile_cia402.mbt` | 已登记 `0x6040/0x6041/0x6060/0x607A/0x6064/0x603F` 常量、CoE/PDO binding、ObjectContract registry 与 `CiA402EnableFaultReset` 协议。 | 采纳 | adapter 应复用 profile 的 canonical contract/protocol，避免复制两套语义。 |
| MoonECAT DS402 启动输出 | `MoonECAT/runtime/run.mbt` `derive_startup_outputs_with_commands` | DS402 通道存在时，RxPDO 中 `0x6040:0` 且长度 16 bit 会被预置为 `0x0006` shutdown controlword；`0x6060:0` mode 可由 startup mailbox command 或 PDO 映射 seed 写入 process image。 | 采纳 | adapter trace 的 `cia402.controlword.write` 与 `cia402.mode.write` 来源于这个启动语义。 |
| MoonECAT DS402 mode seed | `MoonECAT/runtime/run.mbt` `preferred_ds402_mode_seed` | RxPDO 发现 `0x607A:0` target position 时选择 `0x08` profile position mode；发现 `0x60FF:0` velocity target 时选择 `0x09`。 | 采纳 | CL4 fixture 选择 target position，因此 mode payload 使用 `0x08`。 |
| MoonECAT PDO 测试资产 | `MoonECAT/runtime/runtime_wbtest.mbt`、`MoonECAT/mailbox/mailbox_test.mbt` | 测试 fixture 覆盖 RxPDO `0x6040:0` controlword、`0x607A:0` target position、`0x6060:0` mode，以及 TxPDO `0x6041:0` statusword、`0x6064:0` actual position。 | 采纳 | adapter asset table 记录这些 source path，并映射到 W0 profile binding。 |
| MoonECAT SDO 测试资产 | `MoonECAT/protocol/integration_test.mbt` | CoE SDO download 覆盖 `0x6040:0` 写 `0x0006`，SDO upload 覆盖 `0x6041:0` statusword 读取。 | 采纳 | 证明 controlword/statusword 也作为 mailbox CoE 对象出现。 |
| MoonECAT runtime fault surface | `MoonECAT/runtime/run.mbt` `RunFault`、`runtime_fault_from_runtime`，`MoonECAT/runtime/runtime_test.mbt` | runtime 以 `RunFault`、`run_until_fault`、`RuntimeRecoveryRequired`、`TimeoutRecoveryRequired` 等方式暴露故障面。未搜索到直接使用 `0x603F` 的 DS402 error code 对象。 | 部分采纳 | CL4 只把 fault 归一成 profile-level `axis.fault` trace event；不得声称 MoonECAT 已提供 `0x603F` 读写实现。 |
| CL3 ObserverBackend | `concord/protocol_ast/protocol_ast.mbt`、`concord/protocol_ast/pkg.generated.mbti` | `ObserverBackend::check_trace` 对同一 `TraceLog` 组合 `ObjectMonitor` 和多个角色的 `ProtocolMonitor`，输出 `ConformanceReport`。 | 采纳 | adapter 提供一键 conformance report，作为 CL5 场景闭环的输入面。 |
| MoonBit IDE | `moon ide outline fieldbus_core/profile_cia402`、`moon ide doc ObjectBinding` | 本轮命令因 `Yojson.Json_error("Unexpected end of input")` 失败；改用源码和 `pkg.generated.mbti` 审计现有 API。 | 拒绝阻塞 | IDE 索引问题不影响本轮实现，但验证中要记录该工具限制。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| adapter 包边界 | `mokomoking2501/fieldbus_core/moonecat_cia402_adapter` | 新 public package，root `fieldbus_core` re-export 常用入口 | 保持 MoonECAT 只作为本地参考资产，不让 `fieldbus_core` 依赖 `mokomoking2501/MoonECAT` native/async 包。 |
| 资产来源表 | `MoonEcatCia402Asset` + `moonecat_cia402_assets()` | 记录 object id、label、index/subindex/channel、source path/symbol、behavior | 让 adapter 的每个 canonical event 都能回溯到 MoonECAT 本地源码或明确的 profile-level 派生来源。 |
| canonical binding | `moonecat_cia402_bindings()` | 返回 `@profile_cia402.cia402_coe_bindings()` | binding 单一事实源仍在 W0 profile；adapter 不复制 contract 规则。 |
| canonical trace fixture | `moonecat_cia402_trace_fixture()` | 8 步 enable → target/actual → fault → reset 合成 trace | 直接覆盖 CL4 验收，并为 CL5 scenario/replay 提供可复用 fixture。 |
| conformance facade | `moonecat_cia402_observer_backend()`、`moonecat_cia402_observer_report()` | 返回 `ObserverBackend` 与 `ConformanceReport` | 同一 fixture 同时跑 ObjectMonitor 与 ProtocolMonitor，避免测试调用方重复拼装。 |
| fault 资产口径 | `axis.fault` event 保留 `0x603F` index，但 source behavior 写明 profile-level 派生 | trace label `cia402.fault.detected` | 避免把 runtime fault surface 误写成 MoonECAT `0x603F` OD 读取。 |

## 风险与开放问题
- 本轮不 import `mokomoking2501/MoonECAT`，因此 adapter 不会执行 MoonECAT runtime、native HAL、async I/O 或真实 EtherCAT cycle。
- `axis.fault` 只能标记为 profile-level 派生事件；MoonECAT 本地源码未发现 `0x603F` 直接资产，后续若需要真实 DS402 error code，应新增独立任务。
- `moon ide` 索引命令在当前工作区失败，原因看起来是 IDE JSON 数据截断；本轮用源码和 `.mbti` 替代。
- 该 fixture 是 synthetic trace conformance，不是 live validation，不可归档为真实设备行为。

## 实现目标
- `fieldbus_core/moonecat_cia402_adapter/moon.pkg`：新增 adapter 包依赖。
- `fieldbus_core/moonecat_cia402_adapter/adapter.mbt`：实现 asset table、binding/contract/protocol facade、canonical trace fixture、ObserverBackend report。
- `fieldbus_core/moonecat_cia402_adapter/moonecat_cia402_adapter_test.mbt`：覆盖资产映射、binding 等价、ObjectMonitor/ProtocolMonitor/ObserverBackend 通过。
- `fieldbus_core/FieldbusCore.mbt`、`fieldbus_core/moon.pkg`：按需 re-export adapter public API。
- `TASKS.md`：通过 audit/validation 后把 CL4 归档，保留 offline/live 边界。

## 来源
- `TASKS.md`，访问日期 2026-06-28：CL4 验收、MoonECAT 子仓库不纳入父仓库提交。
- `fieldbus_core/profile_cia402/profile_cia402.mbt`，访问日期 2026-06-28：canonical CiA 402 constants、binding、contract、protocol。
- `concord/protocol_ast/pkg.generated.mbti`，访问日期 2026-06-28：`ObserverBackend` 与 `ConformanceReport` public API。
- `isocontract/pkg.generated.mbti`，访问日期 2026-06-28：`ObjectBinding`、`ObjectMonitor`、`ContractRegistry` public API。
- `lockwire/trace/pkg.generated.mbti`，访问日期 2026-06-28：`TraceLog`、`TraceEvent`、`TraceDirection` public API。
- `MoonECAT/runtime/run.mbt`，访问日期 2026-06-28：`derive_startup_outputs_with_commands`、`preferred_ds402_mode_seed`、`RunFault`、`runtime_fault_from_runtime`。
- `MoonECAT/runtime/runtime_wbtest.mbt`，访问日期 2026-06-28：DS402 startup process-data fixture 和 `observed_shutdown_seed/observed_mode_seed` 验证。
- `MoonECAT/mailbox/mailbox_test.mbt`，访问日期 2026-06-28：RxPDO/TxPDO entry fixture 覆盖 `0x6040/0x607A/0x6041/0x6064`。
- `MoonECAT/protocol/integration_test.mbt`，访问日期 2026-06-28：CoE SDO `0x6040` download 与 `0x6041` upload fixture。
