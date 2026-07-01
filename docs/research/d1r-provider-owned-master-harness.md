# D1R Provider-owned Master Harness 研究

## 范围
- 任务：修正 D1 中 `LinkMasterHarness` 与 `LinkMasterStackKind` 的长期边界。
- 运行阶段：driver catalog / provider delivery / offline trace evidence。
- 证据类别：本地 `lockwire/driver`、`fieldbus_core/*_master_harness`、`docs/research/d1-link-driver-layer.md`、`TASKS.md`。
- 非目标：不实现真实 Npcap/raw socket/UDP live adapter，不改 `MoonECAT/` 或 `profinet_master/` 源码，不声称 live NIC、pcap/tshark、设备互操作或认证通过。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D1 已归档实现 | `TASKS.md` `D1-LINK-DRIVER-LAYER-CATALOG` | 归档证据记录了 `LinkMasterStackKind`、`LinkMasterHarness` 与 `minimal_master_harnesses()`，并硬编码 MoonECAT / PROFINET 两个主站控制库路径。 | 拒绝长期保留 | 该形状把 provider 集合做成 Lockwire 封闭枚举，和“协议栈交付件由 provider 拥有”冲突。 |
| D1 研究记录 | `docs/research/d1-link-driver-layer.md` | 风险段已写明具体最小主站 harness 不应继续在 Lockwire 内深耦合协议栈交付件。 | 采纳并落实 | 研究判断已经指向 provider-owned descriptor，本轮把代码与测试改到该形状。 |
| `lockwire/driver` | `lockwire/driver/driver.mbt` | 驱动 catalog、native gate、trace/replay/report 已是协议无关；问题集中在主站 harness 内置函数和封闭 stack enum。 | 部分采纳 | 保留 driver catalog 与 validator；移除 built-in provider harness。 |
| Provider companion | `fieldbus_core/moonecat_master_harness/`、`fieldbus_core/profinet_master_harness/` | 由 companion 包导出具体 `LinkMasterHarnessDescriptor`，声明 provider id、stack id、driver ids、控制库路径和 live evidence lock。 | 采纳 | 具体协议栈集合开放，由 provider 包交付；Lockwire 只消费 descriptor shape。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 中立 schema | `LinkMasterHarnessDescriptor` | `lockwire/driver` | 用 `provider_id`、`stack_id`、`stack_family` 字符串替代 `LinkMasterStackKind` 封闭 enum，避免 Lockwire 枚举协议栈集合。 |
| 验收函数 | `LinkMasterHarnessDescriptor::passes_against`、`validate_master_harness_descriptors` | `lockwire/driver` | Lockwire 验证 driver id 是否在 catalog 中、provider 是否拥有交付件、是否保持 live validation locked。 |
| 证据 trace | `provider_master_harness_trace_fixture` | `lockwire/trace` | provider descriptor 可以进入 replay/digest 证据链，但只产生 `Meta`，不伪装真实 Tx/Rx/Fault。 |
| 具体交付件 | `moonecat_minimal_master_harness()`、`profinet_minimal_master_harness()` | `fieldbus_core/*_master_harness` | 具体协议栈路径与控制库路径由 companion 包交付；后续可迁移到真正 provider repo。 |
| driver catalog | `LinkDriverKind`、`LinkDriverRuntime`、`LinkDriverSpec` | `lockwire/driver` | 保持封闭分类，因为这些是 Lockwire 自己要穷尽审查的底层能力。 |

## 风险与开放问题
- `fieldbus_core/*_master_harness` 当前只是 parent repo companion 包，不等同于真实 provider 发布包；后续发布时应迁移到 MoonECAT / PROFINET provider 自己的包或明确 companion 命名空间。
- descriptor 仍只记录控制库路径和能力声明，不调用真实 master stack；live evidence 继续由 `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 等 blocker 承接。
- `provider_id` / `stack_id` 是开放字符串，后续若需要统一 vocabulary，应放到 provider-owned 或 registry 层，不回退为 Lockwire 封闭 enum。

## 实现目标
- `lockwire/driver/driver.mbt`：移除 `LinkMasterStackKind` 与 `minimal_master_harnesses()`；新增 `LinkMasterHarnessDescriptor`、descriptor validator、provider trace fixture。
- `lockwire/driver/driver_test.mbt`：覆盖 provider-owned descriptor、缺 driver、Lockwire 误拥有协议语义、metadata trace。
- `fieldbus_core/moonecat_master_harness/`：新增 MoonECAT companion descriptor。
- `fieldbus_core/profinet_master_harness/`：新增 PROFINET companion descriptor。
- `lockwire/Lockwire.mbt`、`lockwire/README.mbt.md`、`TASKS.md`：同步 public API、文档和任务归档。

## 来源
- `TASKS.md`，访问日期 2026-07-01：D1 归档证据与当前 blocker 状态。
- `docs/research/d1-link-driver-layer.md`，访问日期 2026-07-01：D1 风险段已记录 provider-owned harness 方向。
- `lockwire/driver/driver.mbt`，访问日期 2026-07-01：当前 driver catalog 与旧 hard-coded harness API。
- `fieldbus_core/moonecat_master_harness/harness.mbt`，访问日期 2026-07-01：MoonECAT provider descriptor 交付件。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-01：PROFINET provider descriptor 交付件。
