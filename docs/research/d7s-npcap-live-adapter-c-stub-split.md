# D7S Npcap Live Adapter C Stub Split 研究

## 范围

- 任务：`D7S-NPCAP-LIVE-ADAPTER-C-STUB-SPLIT`。
- 运行阶段：Lockwire native driver / C stub 拆分 / Npcap live adapter surface。
- 证据类别：本地 `lockwire/driver/native`、本地参考资产 `MoonECAT/hal/native`、本地参考资产 `profinet_master/ffi/rawnet`、已克隆参考仓库 `References/pcapplusplus`。
- 目标：先把 Windows Npcap/libpcap live adapter 的 `open_live/send_packet/capture_one/close_live` ABI surface 拆成独立 C stub 与 MoonBit wrapper，使后续连真实网卡验证时已有可调用底层入口。
- 非目标：本轮不打开真实 NIC，不发送或抓取真实 frame，不生成 pcap/tshark evidence，不证明设备互操作、Linux raw socket、DMA/AF_XDP、live zero-copy 或认证。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire Npcap probe | `lockwire/driver/native/stub_npcap_windows_loader.c`、`stub_npcap_windows_listing.c`、`ffi_npcap_*` | 当前只动态加载 `wpcap.dll` 并要求 `pcap_init`、`pcap_findalldevs`、`pcap_freealldevs`，可列出 interface text；`NativeNpcapProbeReport.live_capture_evidence=false`。 | 采纳并扩展 | D7S 应复用 loader 与 listing，不把 live adapter 逻辑塞回 probe/listing 文件。 |
| Lockwire handle helper | `lockwire/driver/native/stub_common.c/.h` | 提供 0-based `lockwire_native_handle_alloc` 与 `lockwire_native_handle_is_valid`，`NativePcapWriter`、UDP、FramePool 已沿用这种 fd 风格。 | 采纳 | D7S 继续 0-based fd，避免 MoonECAT 1-based handle 与 Lockwire 现有 API 混用。 |
| MoonECAT Windows Npcap | `MoonECAT/hal/native/platform_stub.c`、`windows_npcap_ffi.mbt`、`zero_copy_stub.c` | 通过 `pcap_open_live`、`pcap_sendpacket`、`pcap_next_ex`、`pcap_close` 暴露 `open/send/recv/close`；zero-copy stub 支持 borrowed buffer send/recv into；MoonBit wrapper 把 timeout/empty frame 映射为错误或 timeout。 | 采纳接口形状，拒绝直接复用代码 | 证明 EtherCAT HAL 的最低层能力就是 live raw frame adapter，但 Lockwire 需要自有 C stub 与错误/report 口径。 |
| PROFINET rawnet Windows | `profinet_master/ffi/rawnet/rawnet_windows.c`、`rawnet.mbt` | 动态加载 `pcap_open_live`、`pcap_close`、`pcap_sendpacket`、`pcap_next_ex`、`pcap_geterr`；handle table 管理 pcap 句柄；`receive(timeout_ms)` 用 `pcap_next_ex` 循环到 deadline，timeout 返回 empty bytes 且非错误。 | 采纳 | 这是最接近 Lockwire 目标的 raw Ethernet live adapter 参考，尤其是动态加载、不依赖 import lib、timeout 返回 empty bytes 的边界。 |
| PcapPlusPlus live device | `References/pcapplusplus/Pcap++/src/PcapLiveDevice.cpp`、`Pcap++/header/PcapLiveDevice.h`，commit `fdbf506990d605c2fc25f719b950c520ac12eb2a` | `PcapLiveDevice` 将 open/close、sendPacket、capture start/blocking 和 RawPacket 分层；send 前要求 device opened，错误来自 libpcap/Npcap。 | 采纳分层经验，拒绝引入依赖 | Lockwire 保持 C ABI surface，不引入 C++ engine；但采纳 live device 与 artifact writer/RawPacket 分离的工程边界。 |
| D5S/D6S catalog | `stub_catalog.mbt`、`scripts/check-native-stub-catalog.ps1` | catalog 已校验 C stub file list、native/fallback FFI shim list、fallback gap 和 raw/live adapter count。 | 扩展 | D7S 必须把新增 C file 和 surface-only live boundary 纳入 catalog/script/test，避免 `moon.pkg` 与 public report 漂移。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| live C module | `stub_npcap_windows_live.c` | `moon.pkg` `native-stub` | 将 `open_live/send_packet/capture_one/close_live` 从 loader/listing 独立出来，保持 async-style 能力边界。 |
| loader helper | `lockwire_native_npcap_live_ensure()` 与 pcap handle wrapper | `stub_npcap_windows_loader.c/.h` | `pcap_init/findalldevs` 仍服务 probe/listing；live symbols 只在 live adapter surface 需要时加载，避免破坏 listing probe。 |
| MoonBit adapter | `NativeNpcapLiveAdapter` | `lockwire/driver/native`、root facade | 给后续实机验证一个可直接调用的 `open/send_packet/capture_one/close` API，同时仍由 caller 提供真实 interface name。 |
| surface report | `NativeNpcapLiveAdapterReport` | tests / README / `TASKS.md` evidence | 区分 `npcap_live_adapter_surface_implemented`、`npcap_runtime_available`、`manual_interface_required` 与 `live_capture_evidence=false`。 |
| catalog live boundary | `StubLiveAdapterSurfaceOnly` | `NativeStubModuleDescriptor` | 允许 catalog 记录“有 live adapter ABI surface”，但不把它等同于 live capture/send evidence。 |

## 风险与开放问题

- `pcap_open_live` 需要真实 interface name、权限与 Npcap runtime；本轮测试不能默认打开真实 NIC，否则会把本地开发环境依赖变成普通 CI gate。
- `capture_one(timeout_ms)` 只能依赖 open 时设置的 pcap read timeout；后续 D1V 真机 smoke 需要确认 timeout pacing、nonblocking mode、过滤器和自发包回环策略。
- 本轮不做 datalink/MTU/MAC/filter 检查；真实 raw Ethernet adapter 验收仍需要 pcap/tshark 或外部 oracle 证明。
- Windows live surface 已拆出；Linux raw socket、SocketCAN/TAP/serial 和 live zero-copy 仍由 D1V/D2V blocker 或后续拆分任务承接。

## 实现目标

- `lockwire/driver/native/stub_npcap_windows_loader.c/.h`：加载 live pcap symbols，并提供 opaque pcap handle helper。
- `lockwire/driver/native/stub_npcap_windows_live.c`：新增 0-based handle table 与 `lockwire_native_npcap_open_live/send_packet/capture_one/close_live`。
- `lockwire/driver/native/stub_npcap_unsupported.c`：补非 Windows native unsupported symbols，保持 native link parity。
- `lockwire/driver/native/ffi_npcap_native.mbt`、`ffi_npcap_fallback.mbt`：补 native/fallback wrapper。
- `lockwire/driver/native/native.mbt`：新增 `NativeNpcapLiveAdapter`、`NativeNpcapLiveAdapterReport` 与 surface boundary helper。
- `lockwire/driver/native/stub_catalog.mbt`：新增 `StubLiveAdapterSurfaceOnly` 与 `native.stub.npcap_windows_live` descriptor。
- `lockwire/driver/native/native_test.mbt`、`native_wbtest.mbt`、`lockwire/Lockwire_test.mbt`：覆盖 surface report、catalog count、root facade。
- `lockwire/README.mbt.md`、`TASKS.md`：回填 D7S 已完成的 surface-only 边界与 D1V 仍 blocked 的 live evidence。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D7S 任务验收、D1V live evidence blocker。
- `lockwire/driver/native/moon.pkg`、`stub_common.c/.h`、`stub_npcap_windows_loader.c`、`stub_npcap_windows_listing.c`、`ffi_npcap_*`、`stub_catalog.mbt`，访问日期 2026-07-01：当前 Lockwire native C/FFI/catalog 边界。
- `MoonECAT/hal/native/platform_stub.c`、`windows_npcap_ffi.mbt`、`zero_copy_stub.c`，访问日期 2026-07-01：Npcap open/send/recv/close 与 zero-copy borrowed buffer 参考。
- `profinet_master/ffi/rawnet/rawnet_windows.c`、`rawnet.mbt`，访问日期 2026-07-01：Windows Npcap raw Ethernet dynamic loading、handle table、send/receive timeout 参考。
- `References/pcapplusplus`，URL `https://github.com/seladb/PcapPlusPlus`，commit/tag `fdbf506990d605c2fc25f719b950c520ac12eb2a`，访问日期 2026-07-01：已检查 `Pcap++/src/PcapLiveDevice.cpp`、`Pcap++/header/PcapLiveDevice.h` 的 live device open/send/close 分层；采纳分层经验，拒绝引入 C++ dependency。
