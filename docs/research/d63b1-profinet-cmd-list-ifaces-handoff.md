# D63B1 PROFINET Cmd List-ifaces Handoff 研究

## 范围
- 任务：把 `profinet_master/cmd/main` 的 `list-ifaces` 从直接调用 `@rawnet.list_interfaces` 改成 provider harness handoff 输出，作为 D63B live CLI 搬迁的第一片。
- 运行阶段：native interface discovery；不涉及 DCP、Endpoint Mapper、Connect、PrmEnd、AppReady、RT exchange、alarm path 或 release 的实跑。
- 证据类别：本地代码审计 / 子仓库 CLI 行为拆分 / 白盒测试。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `cmd/main` import | `profinet_master/cmd/main/moon.pkg` | 当前仍 import `ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump`，因为 `live_misc.mbt`、`rpc_connect.mbt`、`pcap_baseline.mbt` 仍直接使用旧 FFI。 | 采纳为拆分输入 | D63B 需要继续拆分，不能在 D63B1 声称整个 `cmd/main` 已脱离 FFI。 |
| `list-ifaces` | `profinet_master/cmd/main/main.mbt` | `run_list_ifaces` 直接调用 `@rawnet.list_interfaces()` 并打印本机 native rawnet interface list。 | 拒绝继续保留 | interface discovery 属于底层 native substrate，应由 `fieldbus_core/profinet_master_harness` 入口消费 Lockwire listing 能力，而不是协议栈 CLI 自己打开 FFI。 |
| D63A binding descriptor | `fieldbus_core/profinet_master_harness/harness.mbt` | 已登记 `profinet.rawnet.interface_listing.to_lockwire_listing`，指向 `@native.native_npcap_interface_list_report / @native.native_raw_socket_interface_list_report`。 | 采纳 | D63B1 可把 CLI 输出切换为 handoff descriptor，而不是重复实现 listing。 |
| MoonECAT D62B1 经验 | `docs/research/d62b1-moonecat-cli-native-detach.md` | native CLI 缺 live provider 时输出 provider harness pending/handoff，不直接 import Lockwire。 | 采纳 | 保持协议栈零 Lockwire 依赖，同时给用户明确下一入口。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| moved live command 输出 | `provider_harness_handoff_text` | `profinet_master/cmd/main/main.mbt` | 先在协议栈 CLI 输出稳定 handoff 字段，后续 scan/get-set/RT/pcap 命令可复用同一文案形状。 |
| list-ifaces 行为 | `run_list_ifaces` 打印 handoff | `moon run cmd/main -- list-ifaces` | 不再调用 `@rawnet.list_interfaces()`；不打开 NIC；不让协议栈 import Lockwire。 |
| 后续任务衔接 | `next_task=D63B2-PROFINET-CMD-DCP-LIVE-HANDOFF` | handoff 输出 | 用户能看到 live listing 已迁出，D63B 后续继续处理 scan/get/set 等 DCP live 入口。 |

## 风险与开放问题
- `cmd/main/moon.pkg` 本轮仍保留三个 `ffi/*` import；这是因为 D63B2-D63B4 仍需迁移 DCP live、helper live、RT/pcap live 面。
- `list-ifaces` 不再返回真实接口列表；真实 listing 应由后续 `fieldbus_core/profinet_master_harness` harness entry 调用 Lockwire listing 能力。
- 本轮不打开 NIC，不产生 pcap/tshark、设备互操作或认证 evidence。

## 实现目标
- `profinet_master/cmd/main/main.mbt`：新增 `provider_harness_handoff_text`，让 `run_list_ifaces` 输出 handoff。
- `profinet_master/cmd/main/handoff_wbtest.mbt`：覆盖 handoff 字段、无 Lockwire dependency、无 live open。
- `TASKS.md`：把 D63B 拆为 D63B1-D63B4，归档 D63B1，保留后续 DCP live、helper live、RT/pcap live 迁移任务。

## 来源
- `profinet_master/cmd/main/main.mbt`，访问日期 2026-07-02：审计 `run_list_ifaces` 原直接 `@rawnet.list_interfaces()` 调用。
- `profinet_master/cmd/main/moon.pkg`，访问日期 2026-07-02：确认剩余 live files 仍需要 D63B 后续切片。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-02：采用 `profinet.rawnet.interface_listing.to_lockwire_listing` 作为 handoff 目标。
- `docs/research/d63a-profinet-lockwire-harness-descriptor.md`，访问日期 2026-07-02：继承 D63A 的 provider-owned seam 和 rawnet 删除 gap。
