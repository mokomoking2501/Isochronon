# D63B4 PROFINET RT 与 pcap 命令迁移研究

## 范围
- 任务：迁移 `profinet_master/cmd/main` 剩余 `rpc_connect.mbt` 与 `pcap_baseline.mbt` 的旧 live FFI 面。
- 运行阶段：Endpoint Mapper、Connect、PrmEnd、AppReady、RT exchange、alarm path、recording artifact。
- 证据类别：本地。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `TASKS.md` | `D63B4-PROFINET-CMD-RT-PCAP-HANDOFF` | 要求 `cmd/main/moon.pkg` 不再 import `ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump`，保留 timing 参数语义，不声称 live evidence。 | 采纳 | 这是本轮 acceptance。 |
| `profinet_master/cmd/main/rpc_connect.mbt` | `run_rpc_connect`、`run_rpc_b4*`、record helpers | 命令层直接打开 `@rawnet.RawSocket`、`@udpnet.UdpSocket`，并直接调用 highres clock、sleep、Windows realtime affinity。 | 拒绝继续保留在 `cmd/main` | 该层应只输出 provider harness handoff；真实 live 执行迁到 provider harness/上位机分支。 |
| `profinet_master/cmd/main/pcap_baseline.mbt` | `pcap_baseline_endpoint` | 命令层直接打开 raw capture 与 `@pcapdump.PcapWriter`，同时调用 DCP/SNMP/LLDP/AR/RT action。 | 拒绝继续保留在 `cmd/main` | recording artifact 应指向 Lockwire pcap writer/provider harness，不能在协议栈 CLI 中持有旧 FFI。 |
| `fieldbus_core/profinet_master_harness/harness.mbt` | `profinet_lockwire_io_bindings()` | 已登记 raw、UDP、pcap、clock、interface listing 到 Lockwire substrate 的 binding descriptor。 | 采纳 | D63B4 只需补 live command handoff descriptor，不让 `profinet_master` import `lockwire`。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| RT/record 命令迁移 | `profinet_rt_pcap_live_command_handoffs()` | `fieldbus_core/profinet_master_harness` public descriptor | provider-owned 交付件登记命令、协议阶段、legacy FFI surface、所需 binding id。 |
| 命令层输出 | `provider_harness_rt_pcap_handoff_text()` | `profinet_master/cmd/main` package-local helper | 保留 CLI 参数解析和字段摘要，但不打开 NIC、不调用旧 FFI、不依赖 `lockwire`。 |
| timing 参数 | 继续保留 `parse_rt_clock_cli_args`、`IocrPeriodPlan`、`RtDataHoldPlan`、`RtOutputVlanPlan`、`WindowsRealtimePlan` | `cmd/main` tests 与 handoff fields | 这些是纯参数语义，可作为 provider harness 参数契约，不属于 live socket ownership。 |
| pcap baseline | handoff fields 指向 `required_artifact=lockwire_native_pcap_writer` | `pcap-baseline` CLI | 让 recording artifact ownership 收口到 Lockwire/provider harness；本轮不生成 pcap。 |

## 风险与开放问题
- `rpc_connect.mbt` 中大量旧 live endpoint helper 会被移出 `cmd/main` 调用面；本轮保留纯 parser/frame/timing helper，避免破坏现有白盒测试。
- `snmp_get_endpoint` 与 `lldp_capture_endpoint` 在 D63B3 后只被 `pcap_baseline.mbt` 复用；D63B4 迁移 pcap baseline 后可删除。
- AR 会话语义已由用户说明在另一分支托管给上位机，本轮不得声称 AR live、RT live、pcap/tshark 或设备互操作 evidence。

## 实现目标
- `fieldbus_core/profinet_master_harness/harness.mbt`：新增 RT/pcap live command handoff descriptor。
- `fieldbus_core/profinet_master_harness/harness_test.mbt`：覆盖 RT/pcap descriptor 的 provider-owned、no-live 默认与 binding 字段。
- `profinet_master/cmd/main/rpc_connect.mbt`：删除旧 live endpoint FFI 面，保留纯参数/帧 helper，run 函数输出 handoff。
- `profinet_master/cmd/main/pcap_baseline.mbt`：删除 raw capture/pcap writer 直接调用，输出 pcap handoff。
- `profinet_master/cmd/main/live_misc.mbt`：删除只供 pcap baseline 使用的旧 SNMP/LLDP endpoint。
- `profinet_master/cmd/main/moon.pkg`：移除旧 `ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump` import。

## 来源
- `TASKS.md`，访问日期 2026-07-02：D63B4 acceptance 与 D63B3 后续边界。
- `profinet_master/cmd/main/rpc_connect.mbt`，访问日期 2026-07-02：剩余 raw/UDP/clock live 调用面。
- `profinet_master/cmd/main/pcap_baseline.mbt`，访问日期 2026-07-02：剩余 pcap writer 与 raw capture 调用面。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-02：既有 FFI-to-Lockwire binding descriptor。

## 实现结果
- `fieldbus_core/profinet_master_harness` 新增 `profinet_rt_pcap_live_command_handoffs()`，登记 12 个 RT/recording live command，全部 `live_open_default_allowed=false`、`lockwire_dependency_in_profinet=false`。
- `profinet_master/cmd/main` 删除旧 RT/recording live endpoint 对 `@rawnet`、`@udpnet`、`@pcapdump` 的直接依赖；`cmd/main/moon.pkg` 不再 import `ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump`。
- CLI 合法参数分支输出 `provider_harness_entry=profinet_rt_pcap_live_command_handoffs`、`live_open_attempted=false`、`win_rt_live_apply_attempted=false`；`pcap-baseline` 输出 `required_artifact=lockwire_native_pcap_writer` 与 `pcap_written=false`。
- 本轮未打开 NIC、未写 pcap、未声称 live RT/pcap、pcap/tshark、设备互操作、认证或 AR 会话 evidence。
