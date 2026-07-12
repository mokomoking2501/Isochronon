# D63C PROFINET 根 facade native detach 研究

## 范围
- 任务：迁移 `profinet_master` 根 facade 的 native scan/GSD 面，移除根包对 `ffi/rawnet` 的直接 import。
- 运行阶段：DCP identify/get/set、DCP set 后观察、GSD live validation facade。
- 证据类别：本地代码审计 / no-live handoff / provider harness descriptor。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `D63C-PROFINET-ROOT-FACADE-NATIVE-DETACH` | 要求 `scan_native.mbt`、`gsd_native.mbt` 不再让根包 import `ffi/rawnet`，DCP scan/GSD live path 改由 harness entry 或 pending descriptor 承接。 | 采纳 | 这是本轮 acceptance。 |
| `profinet_master/moon.pkg` | root package imports | 根包 native target 直接 import `mokomoking2501/profinet_master/ffi/rawnet`。 | 拒绝继续保留 | 这会让根 facade 成为旧 FFI owner，不符合 protocol/runtime sans-I/O 边界。 |
| `profinet_master/scan_native.mbt` | `scan_dcp_devices*`、`live_set_*`、`live_get_dcp_response` | 直接打开 `@rawnet.RawSocket`，读取 local MAC，发送/接收 DCP frame。 | 改为 no-live handoff | 根 facade 只保留 API shape 和参数摘要，真实 raw session 由 provider harness/Lockwire substrate 组合。 |
| `profinet_master/gsd_native.mbt` | `validate_scanned_devices_against_gsd_file*`、`validate_live_set_*` | live scan 结果与 GSD summary 在根 facade 内直接结合。 | 改为 no-live handoff | fixture/GSD 离线校验继续保留；需要 live raw socket 的 validation 改为 provider 交付件。 |
| `fieldbus_core/profinet_master_harness` | `profinet_lockwire_io_bindings()` | 已登记 rawnet 到 Lockwire native session 的 binding descriptor。 | 采纳 | D63C 只补根 facade public API 的 handoff descriptor，不让协议栈 import `fieldbus_core`。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 根 facade live API 搬迁 | `profinet_root_facade_native_handoffs()` | `fieldbus_core/profinet_master_harness` | provider companion 包登记根 facade API、legacy FFI surface 与所需 binding id。 |
| 协议栈侧输出 | `root_facade_native_handoff_text()` | `profinet_master` root package-local helper | 保留 API 名、参数、legacy surface 和 no-live policy，但不 import harness、不打开 NIC。 |
| scan array API | `scan_dcp_devices()` 返回空数组并 materialized=false | `profinet_master` root API | 该 API 无文本返回槽；用安全空结果避免误打开 live I/O，文本 API 提供完整 handoff 证据。 |
| GSD live validation | handoff text 中登记 `gsd_validation_materialized=false` | `validate_scanned_devices_against_gsd_file_with_timings` | 真实 live validation 需要 provider harness 执行 raw scan 后再做 GSD 校验；本轮只固定交付边界。 |

## 风险与开放问题
- `scan_dcp_devices()` 从 live scan 改为 no-live 空数组是行为变化；这是为了保证根包不再持有旧 rawnet owner。后续 live scan 必须通过 provider harness/上位机入口复现。
- `validate_live_set_name_against_gsd_file` 与 `validate_live_set_ip_against_gsd_file` 仍保留原函数名，但默认 observation 不 materialize live target state，因此返回 `validation_status=target_state_not_observed`。
- `moon check profinet_master --target all` 仍会在 Wasm target 上遇到既有 GSD/file facade 测试引用缺口；本轮已确认根包 `moon.pkg` 不再 import `ffi/rawnet`，该失败不是 rawnet gate。
- 本轮不打开 NIC，不产生 DCP live scan/get/set、pcap/tshark、设备互操作、认证或 AR 会话 evidence。

## 实现目标
- `profinet_master/moon.pkg`：移除根包 `ffi/rawnet` import。
- `profinet_master/scan_native.mbt`：把 root native scan/get/set/observe API 改为 no-live provider handoff。
- `profinet_master/gsd_native.mbt`：把 live scan+GSD validation 改为 no-live provider handoff，保留 fixture/GSD 离线校验。
- `profinet_master/scan_native_wbtest.mbt`：覆盖 handoff 字段、不开 live 与无 `fieldbus_core` 依赖。
- `fieldbus_core/profinet_master_harness`：新增 `profinet_root_facade_native_handoffs()` 与测试。

## 来源
- `TASKS.md`，访问日期 2026-07-02：D63C acceptance 与 D63D 后续删除任务。
- `profinet_master/moon.pkg`，访问日期 2026-07-02：根包旧 `ffi/rawnet` import。
- `profinet_master/scan_native.mbt`，访问日期 2026-07-02：根 facade DCP native rawnet 调用面。
- `profinet_master/gsd_native.mbt`，访问日期 2026-07-02：根 facade GSD live validation 调用面。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-02：provider-owned FFI-to-Lockwire binding descriptor。

## 实现结果
- `profinet_master/moon.pkg` 已移除 `mokomoking2501/profinet_master/ffi/rawnet` import；`rg` 只在 handoff 文本中保留 `@rawnet` 作为 legacy surface 描述。
- `scan_dcp_devices_text`、`live_get_dcp_response`、`live_set_*`、`observe_live_set_*` 与 `validate_scanned_devices_against_gsd_file*` 输出 no-live handoff 字段，包含 `provider_harness_entry=fieldbus_core/profinet_master_harness/profinet_root_facade_native_handoffs`、`live_open_attempted=false`、`lockwire_dependency_in_profinet=false`、`fieldbus_core_dependency_in_profinet=false`。
- `scan_dcp_devices()` 在 no-live 默认下返回空数组，不打开 NIC，不 materialize native result。
- `fieldbus_core/profinet_master_harness` 新增 `profinet_root_facade_native_handoffs()`，登记 8 个根 facade native API surface，全部 provider-owned、no-live 默认。
- 本轮未打开 NIC、未声称 DCP live scan/get/set、GSD live validation、pcap/tshark、设备互操作、认证或 AR 会话 evidence。
