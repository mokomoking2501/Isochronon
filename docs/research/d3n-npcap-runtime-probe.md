# D3N Npcap Runtime Probe 研究

## 范围

- 任务：`D3N-NPCAP-RUNTIME-PROBE`。
- 运行阶段：native runtime probe / offline evidence。
- 证据类别：本地 `lockwire/driver/native`、本地 `MoonECAT/hal/native`、本地 `profinet_master/ffi/rawnet`。
- 目标：在 D2S 拆分后的 Lockwire-owned native C stubs 中补 Windows Npcap runtime availability 与 interface listing probe，证明 Npcap 动态加载和接口枚举能被本地 native test 验证。
- 非目标：不实现 raw frame open/send/recv，不 capture，不写 pcap/tshark evidence，不声明设备互操作、实时性或认证通过。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D2S Lockwire native stub | `lockwire/driver/native/stub_common.*`、`stub_udp_*`、`stub_pcap.c`、`moon.pkg` | native C stubs 已按 common/clock/pcap/UDP 拆分，`moon.pkg` 可列多个 `native-stub` 文件。 | 采纳 | D3N 可新增 `stub_npcap_windows.c` / unsupported stub，不再扩回单体文件。 |
| MoonECAT Npcap HAL | `MoonECAT/hal/native/platform_stub.c` | Windows 端用 `SetDllDirectory(...\\Npcap)` + `LoadLibrary(wpcap.dll)`，加载 `pcap_init`、`pcap_findalldevs`、`pcap_freealldevs`、`pcap_open/open_live` 等符号；`windows_npcap_available()` 与 list interfaces text/json 已存在。 | 采纳 probe/listing，拒绝 open/send/recv | availability 和 listing 可本地验证；open/send/recv 属于 live adapter，需要接口、权限和 packet evidence。 |
| `profinet_master` rawnet | `profinet_master/ffi/rawnet/rawnet_windows.c`、`rawnet.mbt` | 动态加载 `wpcap.dll`，`moonbit_rawnet_list_interfaces()` 返回 `name<TAB>description` 每行一项；raw open/send/recv 与 filtering 在同一文件。 | 采纳 listing 文本形状，拒绝 live rawnet | `name<TAB>description` 易被 CLI/UI/provider 复用；rawnet live path 不应进入本地 Done。 |
| D1V locked backlog | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | raw Ethernet/Npcap/zero-copy/live evidence 仍 `Blocked`；D2L/D2S 已完成 UDP loopback 与 C stub 拆分。 | 拆出 D3N | Npcap runtime probe 可本地闭合，但 live capture 仍保留 locked。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| runtime probe report | `NativeNpcapProbeReport` | `lockwire/driver/native` | 结构化记录 native backend、probe implemented、runtime available、interface_count、digest、last_error 与 `live_capture_evidence=false`。 |
| listing text | `native_npcap_list_interfaces_text()` | native tests / future UI/provider | 保持 `name<TAB>description\n` 文本，便于后续主站 provider 选择接口；未安装 Npcap 时返回空文本而不是测试失败。 |
| C ABI | `lockwire_native_npcap_probe_implemented`、`lockwire_native_npcap_runtime_available`、`lockwire_native_npcap_list_interfaces_text` | `stub_npcap_windows.c` + unsupported stub | Windows 文件只负责 Npcap 动态加载/listing；非 Windows native 和 wasm/fallback 显式 unsupported。 |
| existing link report | 保持 `npcap_runtime_adapter_implemented=false` | `NativeLinkStubReport` | D3N 不是 live adapter；不能把 probe/listing 当成 raw frame send/recv。 |

## 风险与开放问题

- 本地机器未安装 Npcap 时，probe 应返回 `npcap_runtime_available=false` 并保留 error message，但测试不能失败。
- Npcap 可用且接口列表为空很少见，但可能受权限或安装状态影响；D3N 只记录 `interface_count`，不把 count>0 作为跨环境硬要求。
- `pcap_init` 在旧 WinPcap ABI 上可能不存在；本轮按 Npcap/Wireshark 路线要求该符号，旧 WinPcap 兼容可后续单独裁决。
- 真实 raw frame open/send/recv、Npcap filter、pcap/tshark 和设备互操作仍由 `D1V` / 后续任务承接。

## 实现目标

- `lockwire/driver/native/stub_npcap_windows.c`：动态加载 `wpcap.dll`，调用 `pcap_init`、`pcap_findalldevs`、`pcap_freealldevs`，导出 availability/listing C ABI。
- `lockwire/driver/native/stub_npcap_unsupported.c`：非 Windows native 导出 unsupported symbols，避免 native link 缺符号。
- `lockwire/driver/native/ffi_native.mbt`、`ffi_fallback.mbt`：新增 Npcap probe/listing FFI wrapper。
- `lockwire/driver/native/native.mbt`：新增 `NativeNpcapProbeReport`、`native_npcap_runtime_probe()`、`native_npcap_list_interfaces_text()`。
- `lockwire/driver/native/native_wbtest.mbt` / root tests：覆盖 probe 不要求 live adapter，available 时记录 listing。
- `lockwire/Lockwire.mbt`、README、`TASKS.md`：同步 public facade、边界说明和任务证据。

## 来源

- `MoonECAT/hal/native/platform_stub.c`，访问日期 2026-07-01：Windows Npcap dynamic loading、`pcap_init`、`pcap_findalldevs`、availability 与 interface listing。
- `profinet_master/ffi/rawnet/rawnet_windows.c`、`rawnet.mbt`，访问日期 2026-07-01：minimal Npcap ABI、`name<TAB>description` listing、rawnet live path 边界。
- `lockwire/driver/native/stub_common.h`、`stub_common.c`、`moon.pkg`，访问日期 2026-07-01：D2S 后 Lockwire-owned split C stub 结构。
- `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED`，访问日期 2026-07-01：live raw/Npcap evidence blocker。
