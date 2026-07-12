# MC1C-MOONECAT-NODE-OBJECT-EVIDENCE MoonECAT 节点与对象证据研究

## 范围

- 任务：在 MoonECAT 分支 `isochronon-medium-sixpack` 内验证节点模型与对象绑定 evidence，覆盖 virtual slave、SII/ESI、PDO/CoE/DS402 object index/subindex/channel/source path/process image offset。
- 运行阶段：offline/static/simulation；本轮不进入真实 NIC、ObjectMonitor、`mokomoking2501/isocontract`、父仓 conformance verdict、pcap/tshark、认证或发布。
- 证据类别：本地源码、本地测试、MC1A schema、MC1B medium semantics evidence 和 MoonBit 工具链。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| MC1A schema | `MoonECAT/runtime/medium_evidence/` | 已有 `NodeModel` 与 `ObjectBinding` evidence stage，可由子包生成 `MediumEvidenceSection`。 | 采纳 | MC1C 应把节点与对象事实挂回 MC1A schema，而不是新建父仓 contract。 |
| Virtual slave template | `MoonECAT/hal/mock/virtual_slave_template.mbt` | `VirtualSlaveTemplate` 从 `EsiOfflineSiiReport` 生成 identity、SII EEPROM 和 startup preparation，并可实例化 `VirtualSlave` / `VirtualBus`。 | 采纳 | 这是 MC1C virtual slave evidence 的直接落点。 |
| ESI JSON | `MoonECAT/runtime/esi_json.mbt` | `EsiJsonDocument`/`EsiJsonDevice`/`EsiJsonPdo`/`EsiJsonPdoEntry` 记录 device identity、profile、mailbox、SM、FMMU、PDO entry index/subindex/name/type。 | 采纳 | 可保留 ESI source path 与人类可读 object 名称。 |
| SII 聚合模型 | `MoonECAT/mailbox/sii.mbt`、`sii_parser.mbt` | `SiiFullInfo` 聚合 header、general、FMMU、SM、Tx/Rx PDO、DC、category；`SiiPdoEntry` 记录 object index/subindex/bit_length。 | 采纳 | 可记录实际 SII projection，与 ESI JSON 互证。 |
| Mapping 计算 | `MoonECAT/mailbox/mapping.mbt` | `SlaveMapping` 由 SII 计算 SM/FMMU、`output_bytes`、`input_bytes`；`apply_pdo_lengths_to_sm_configs` 从 PDO bit length 修正 process-data SM 长度。 | 采纳 | process image offset evidence 应复用相同 bit-length 累计口径。 |
| PDO context | `MoonECAT/protocol/pdo.mbt` | `PdoMapping` 记录 station、output/input logical address、process image offset/length；`PdoContext::build` 由 `SlaveMapping` 生成。 | 采纳为边界 | MC1C 可记录 process image offset，但不改 cyclic PDO hot path。 |
| Virtual mailbox OD | `MoonECAT/hal/mock/virtual_mailbox.mbt` | `VirtualMailbox` 持有 `OdEntry`，支持 SDO upload/download、read/write access 与 emergency。 | 采纳 | 这是 mock CoE object dictionary evidence，适合归档 index/subindex/access/data length。 |
| DS402 profile hint | `MoonECAT/runtime/esi_json.mbt`、`runtime/run.mbt` | `profile_no=402` 会设置 `ds402_channels`；startup logic 特判 `0x6040` controlword、`0x6060` mode、`0x607A` target position 等对象。 | 采纳 | MC1C 应记录 DS402 hint，但不变成 Concord protocol verdict。 |
| Isochronon contract/monitor | `isocontract/`、`concord/`、`fieldbus_core/moonecat_cia402_adapter/` | 父仓已有 Object Contract、ObjectMonitor、ProtocolMonitor 与消费方 adapter。 | 拒绝 | MC1C 是 MoonECAT 内部 evidence，不允许 MoonECAT 反向 import 父仓契约核。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 节点模型 | `NodeModelEvidence` | `MoonECAT/runtime/node_object_evidence` | 从 `EsiJsonDevice`、`EsiOfflineSiiReport`、`VirtualSlaveTemplate` 归档 identity、template、SII、SM/FMMU/PDO、process data size。 |
| 对象绑定 | `ObjectBindingEvidence` | `MoonECAT/runtime/node_object_evidence` | 同时支持 ESI PDO 与 SII PDO source，记录 index/subindex/channel/source path/process image bit/byte offset。 |
| Startup SDO | `StartupObjectCommandEvidence` | `MoonECAT/runtime/node_object_evidence` | 保留 init command index/subindex/transition/data length，证明 CoE/SDO object command 可归档。 |
| Virtual OD | `VirtualObjectDictionaryEvidence` | `MoonECAT/runtime/node_object_evidence` | 从 `VirtualMailbox.od` 导出 mock object dictionary entry，不依赖真实从站。 |
| Profile hint | `profile_hint` / `ds402_profile_hint` | `MoonECAT/runtime/node_object_evidence` | 记录 DS402 相关对象标签，例如 `ds402.controlword`、`ds402.statusword`、`ds402.mode`，但不做 ObjectMonitor。 |
| Sixpack section | `NodeObjectEvidenceReport::to_node_model_section()` / `to_object_binding_section()` | `runtime/medium_evidence` interop | 让 MC1C 结果挂回 MC1A `NodeModel` 与 `ObjectBinding` stages。 |

## 风险与开放问题

- MC1C 不证明真实从站对象字典、在线 SDO Info 完整遍历、ObjectMonitor verdict、profile protocol correctness 或 live process image。
- `EsiJsonPdo` 与 `SiiPdo` 可能同时记录同一对象；这是为了保留 ESI source path 与实际 SII projection，不应在 MoonECAT 内归一化为 Isochronon object contract。
- process image offset 只按 PDO entry bit length 的静态顺序累计；跨 slave 的全局 `PdoContext` 分配留给 runtime context，不在 MC1C 中改变热路径。
- MC1D 仍需把 record/replay、runtime metrics、diagnostic/report artifact 与这些 evidence 对齐。

## 实现目标

- `MoonECAT/runtime/node_object_evidence/moon.pkg`：新增 runtime evidence 子包，import `runtime`、`runtime/medium_evidence`、`hal/mock`、`mailbox`。
- `MoonECAT/runtime/node_object_evidence/evidence.mbt`：新增 node/object/startup/virtual OD evidence 类型、ESI/SII projection helper、MC1A section helper。
- `MoonECAT/runtime/node_object_evidence/evidence_wbtest.mbt`：覆盖 DS402 ESI fixture、SII/PDO offset、startup SDO、VirtualMailbox OD 和 section interop。
- `MoonECAT/docs/ARCHITECTURE.md`：登记 node/object evidence 包和 offline 边界。
- `TASKS.md`：MC1C 完成后归档，解锁 MC1D。

## 实现与验证记录

- MoonECAT 分支：`isochronon-medium-sixpack`。
- MoonECAT 提交：`d7f4210 Add node object evidence`。
- 新增包：`MoonECAT/runtime/node_object_evidence/`。
- Public API：`NodeObjectEvidenceReport` 聚合 `NodeModelEvidence`、`ObjectBindingEvidence`、`StartupObjectCommandEvidence`、`VirtualObjectDictionaryEvidence`；`to_node_model_section()` 与 `to_object_binding_section()` 分别输出 MC1A schema 的 `NodeModel` 和 `ObjectBinding` section。
- 节点证据：`node_model_evidence_from_esi_device()` 从 `EsiJsonDevice` + `SlaveMapping` 记录 identity、profile、ESI SM/FMMU/PDO counts 与 process data size；`node_model_evidence_from_virtual_slave_template()` 从 `VirtualSlaveTemplate` + `SlaveStartupPreparation.sii/mapping` 记录 SII/virtual template facts。
- 对象证据：`object_bindings_from_esi_device()` 和 `object_bindings_from_sii_pdos()` 输出 index/subindex/channel/source path/bit length/byte offset/bit offset/DS402 hint；`startup_object_commands_from_runtime()` 保留 startup SDO object command；`virtual_od_evidence()` 保留 mock `VirtualMailbox.od` index/subindex/access/data length。
- 验证通过：`moon check runtime\node_object_evidence --target all`、`moon test runtime\node_object_evidence --target wasm-gc`、`cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test runtime\node_object_evidence --target native'`、`moon info runtime\node_object_evidence`、`moon fmt --check runtime\node_object_evidence`、`moon check runtime --target all`、`git -C MoonECAT diff --cached --check`。
- Native 说明：成功 native 验证使用 `vcvars64.bat` 加载 MSVC include/lib。

## 审计结论

- audit/review PASS。
- `.mbti` diff 为预期 public API 新增，已随 MoonECAT 提交纳入审计。
- 未引入 `mokomoking2501/isocontract`、ObjectMonitor、Concord verdict、父仓 conformance verdict 或 Isochronon adapter。
- 未声称真实从站对象字典、在线 SDO Info 完整遍历、真实 NIC、pcap/tshark、认证或发布结论。
- MC1C 只完成节点模型与对象绑定 evidence；record/replay、runtime metrics、diagnostic/report artifact 留给 MC1D。

## 来源

- `TASKS.md`，访问日期 2026-06-29：MC1C 验收条件和 MC1D/E/F 顺序。
- `docs/research/mc1-moonecat-medium-sixpack-feasibility.md`，访问日期 2026-06-29：MC1 六件套边界。
- `docs/research/mc1b-moonecat-medium-semantics.md`，访问日期 2026-06-29：MC1B 已完成的 medium evidence。
- `MoonECAT/hal/mock/virtual_slave_template.mbt`，访问日期 2026-06-29：VirtualSlaveTemplate 与 ESI→VirtualBus 路径。
- `MoonECAT/runtime/esi_json.mbt`，访问日期 2026-06-29：ESI JSON、offline SII report、DS402 profile hint。
- `MoonECAT/mailbox/sii.mbt`、`MoonECAT/mailbox/sii_parser.mbt`，访问日期 2026-06-29：SII 聚合模型与 PDO entry 字段。
- `MoonECAT/mailbox/mapping.mbt`，访问日期 2026-06-29：SlaveMapping、SM/FMMU 和 process data size 计算。
- `MoonECAT/protocol/pdo.mbt`，访问日期 2026-06-29：PdoMapping 与 process image offset 语义。
- `MoonECAT/hal/mock/virtual_mailbox.mbt`，访问日期 2026-06-29：VirtualMailbox OD entry 与 SDO emulation。
