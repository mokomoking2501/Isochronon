# D1N Lockwire Native Link Stubs 研究记录

## 范围

- 任务：`D1N-LOCKWIRE-NATIVE-LINK-STUB-SMOKE`。
- 运行阶段：dev-loop / research / implementation / validation。
- 用户裁决：Lockwire 自己拥有 C stubs；MoonECAT、`profinet_master`、PcapPlusPlus 作为参考实现，不作为 root API 的依赖来源。
- 目标：先把 Lockwire-owned native stub 包落成可编译、可本地 smoke 的链路层驱动基础面，证明 C ABI、MoonBit `native-stub`、fallback、highres clock、pcap artifact writer 能进入 Lockwire facade。
- 非目标：不实现真实 Npcap/raw socket/UDP live adapter，不声称 NIC、设备互操作、pcap/tshark、协议栈主站闭环或认证通过。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| PcapPlusPlus | `References/pcapplusplus`，URL `https://github.com/seladb/PcapPlusPlus.git`，commit `fdbf506990d605c2fc25f719b950c520ac12eb2a`，访问日期 2026-06-30 | `PcapLiveDevice` 管 live device、pcap handle、capture thread、send；`RawPacket` 管帧 bytes、timestamp 和 link type；`PcapFileWriterDevice` 管 pcap artifact、header、packet write、统计；`PcapLiveDeviceList` 管接口枚举。 | 采纳分层，拒绝直接依赖 | 适合作为 engine 分层参考，但 C++/libpcap linkage 不适合作为 Lockwire 第一阶段 C ABI。 |
| PcapPlusPlus live device | `Pcap++/header/PcapLiveDevice.h`、`Pcap++/src/PcapLiveDevice.cpp` | live device open/capture/send 与文件 writer 分开；send path 先检查 device opened、frame length、MTU，再走 `pcap_sendpacket`。 | 采纳边界 | Lockwire 应把 live adapter 与 artifact writer 分层，避免把 pcap writer smoke 当 live NIC evidence。 |
| PcapPlusPlus file writer | `Pcap++/header/PcapFileDevice.h`、`Pcap++/src/PcapFileDevice.cpp` | pcap writer 写 header、packet header、raw data，并维护 processed/dropped stats。 | 采纳最小 artifact writer | Lockwire 第一阶段可用无外部依赖 classic pcap writer 验证 C stub 和证据文件路径。 |
| MoonECAT native | `MoonECAT/hal/native/moon.pkg`、`platform_stub.c`、`zero_copy_stub.c`、`ffi_native.mbt` | `native-stub` + target-gated fallback；Windows Npcap 动态加载；Linux raw socket；last error code/message；zero-copy buffer 热路径。 | 采纳 MoonBit 包形状 | 证明 MoonBit 下 native/fallback、runtime availability、handle table、zero-copy stub 的工具链形状可用。 |
| `profinet_master` rawnet | `profinet_master/ffi/rawnet/rawnet_windows.c`、`rawnet_linux.c`、`rawnet.mbt` | Windows 用动态加载 Npcap/iphlpapi，Linux 用 AF_PACKET；暴露 highres clock、last rx timestamp、interface list、raw send/recv。 | 采纳后续 live adapter 方向 | 真实 raw Ethernet/Npcap 仍需要接口名、权限和 live evidence，不应放入本地 smoke 的 Done。 |
| `profinet_master` udpnet | `profinet_master/ffi/udpnet/*` | Winsock/BSD socket UDP loopback 可本地测，但仍是网络 runtime。 | 延后 | UDP adapter 是下一步 Lockwire C stub 的合适本地扩展，但本轮先缩小到 pcap writer/highres，降低 native 调试面。 |
| `profinet_master` pcapdump | `profinet_master/ffi/pcapdump/*` | 无外部库 classic pcap writer，Windows/Linux 分文件实现，native wbtest 写 `_build/pcapdump-test.pcap`。 | 采纳实现策略 | 与 PcapPlusPlus file writer 分层一致，适合作为 Lockwire 首个自有 C stub。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Lockwire-owned C ABI | `mokomoking2501/lockwire/driver/native` | `lockwire/driver/native` | 把 native stub 所有权放在 Lockwire，不再要求 MoonECAT/profinet provider 承担底层公共驱动。 |
| 可本地闭合的 native smoke | `NativePcapWriter`、`highres_micros`、`native_stub_version` | `lockwire/driver/native` | 不需要真实 NIC、Npcap runtime、root 权限或外部设备，可以稳定验证 MoonBit native-stub + C ABI。 |
| 边界报告 | `NativeLinkStubReport` | tests / root facade | 明确 `lockwire_owns_c_stubs=true`，同时将 raw socket、UDP、Npcap live adapter 标为未实现并锁定。 |
| Root 可见性 | `lockwire/Lockwire.mbt` re-export | `mokomoking2501/lockwire` | 证明这不是孤立实验包，而是 Lockwire 可见功能；不 import MoonECAT/profinet provider。 |
| 后续 live adapter | raw Ethernet、UDP、Npcap、zero-copy | `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 需要 runtime 权限、接口名、pcap/tshark 或实机证据，仍应保留 Blocked。 |

## 实现决策

- `lockwire/driver/native/stub.c` 采用单 C 文件实现，无 PcapPlusPlus/libpcap/Npcap/Winsock link 依赖。
- `NativePcapWriter` 写 classic pcap little-endian header 和 packet record；这是 artifact writer，不是 live capture。
- `highres_micros()` 使用 Windows `QueryPerformanceCounter` 或 POSIX monotonic clock；本轮只验证 monotonic timestamp 面，不声明 real-time scheduling。
- `moon.pkg` 使用 `targets` 区分 native `ffi_native.mbt` 与非 native `ffi_fallback.mbt`，wasm-gc 下 report 仍可表达边界，native 下 wbtest 证明 C stub 可运行。
- `lockwire/Lockwire.mbt` re-export native stub API；root 不 import `MoonECAT/` 或 `profinet_master/`。

## 风险与开放问题

- `NativePcapWriter` 只能证明本地 artifact writer 与 C ABI，不证明 raw Ethernet、Npcap、UDP、zero-copy 或真实设备链路。
- `LinkMasterHarness` 的具体 provider 交付件不应在 Lockwire 内继续耦合；更好的后续形状是协议栈 provider 导出 harness descriptor，Lockwire 只消费 schema、driver runtime 和 trace evidence。
- PcapPlusPlus 的 live capture/send 分层适合后续参考，但本轮没有引入 C++ ABI 或 libpcap linkage。
- Windows Npcap dynamic loading、Linux raw socket、UDP loopback、interface listing、zero-copy frame pool 仍需要单独任务和 live/native validation。

## 验证记录

- `git -C References\pcapplusplus pull --depth 1 origin master`：通过，HEAD `fdbf506990d605c2fc25f719b950c520ac12eb2a`。
- `moon check lockwire\driver\native --target all`：通过。
- `moon test lockwire\driver\native --target wasm-gc`：通过。
- `cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test lockwire\driver\native --target native'`：通过；一次错误的 PowerShell/cmd 引号调用未进入 `vcvars64.bat`，不作为验收。
- `moon check lockwire --target all`：通过。
- `moon test lockwire --target wasm-gc`：通过。
- `cmd.exe /d /s /c '"C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat" && moon test lockwire --target native'`：通过。
- `moon info lockwire\driver\native lockwire`、`moon fmt --check lockwire\driver\native lockwire\Lockwire.mbt lockwire\Lockwire_test.mbt lockwire\README.mbt.md lockwire\moon.pkg`、`git diff --check`：通过。

## 来源

- `References/pcapplusplus/Pcap++/header/PcapLiveDevice.h`、`Pcap++/src/PcapLiveDevice.cpp`，commit `fdbf506990d605c2fc25f719b950c520ac12eb2a`，访问日期 2026-06-30。
- `References/pcapplusplus/Pcap++/header/PcapFileDevice.h`、`Pcap++/src/PcapFileDevice.cpp`，commit `fdbf506990d605c2fc25f719b950c520ac12eb2a`，访问日期 2026-06-30。
- `References/pcapplusplus/Packet++/header/RawPacket.h`、`Pcap++/src/PcapLiveDeviceList.cpp`，commit `fdbf506990d605c2fc25f719b950c520ac12eb2a`，访问日期 2026-06-30。
- `MoonECAT/hal/native/moon.pkg`、`platform_stub.c`、`zero_copy_stub.c`、`ffi_native.mbt`，访问日期 2026-06-30。
- `profinet_master/ffi/rawnet/rawnet_windows.c`、`rawnet_linux.c`、`rawnet.mbt`，访问日期 2026-06-30。
- `profinet_master/ffi/udpnet/udpnet_windows.c`、`udpnet_linux.c`、`udpnet.mbt`，访问日期 2026-06-30。
- `profinet_master/ffi/pcapdump/pcapdump_windows.c`、`pcapdump_linux.c`、`pcapdump.mbt`、`pcapdump_wbtest.mbt`，访问日期 2026-06-30。
