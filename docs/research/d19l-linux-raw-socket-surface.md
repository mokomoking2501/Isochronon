# D19L Linux Raw Socket Surface 研究

## 范围
- 任务：`D19L-LINUX-RAW-SOCKET-SURFACE`。
- 运行阶段：Lockwire native driver 底层能力补齐。
- 证据类别：本地源码 / 本地参考仓库 / native-stub catalog；本轮不产生实机 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire native report | `lockwire/driver/native/native.mbt` | `NativeLinkStubReport.raw_socket_adapter_implemented=false`，D1V blocker 仍列出 Linux raw socket 缺口。 | 扩展 | 与用户目标“底层能力补齐到可以随时连网卡验证”直接相关，适合拆成本地可闭合 ABI surface。 |
| MoonECAT Linux raw socket | `MoonECAT/hal/native/linux_raw_socket_ffi.mbt`、`MoonECAT/hal/native/platform_stub.c` | 以 `native-stub` 暴露 Linux `AF_PACKET`/`SOCK_RAW`，提供 availability、interface listing、open/send/recv/close，并在非 Linux 返回 unsupported。 | 采纳形状 | 已证明 MoonBit native/fallback 和 Linux raw socket backend 的目标形状；Lockwire 只复用边界，不依赖 MoonECAT 包。 |
| `profinet_master` rawnet | `profinet_master/ffi/rawnet/rawnet.mbt`、`profinet_master/ffi/rawnet/rawnet_linux.c` | `RawSocket::open/send/receive/close/local_mac/set_nonblock/list_interfaces`，Linux 使用 `AF_PACKET`、`poll`、`recv`，并记录 timeout/error。 | 采纳最小 send/capture | PROFINET RT/DCP 真实链路依赖 raw Ethernet；本轮先接入 open/send/capture/close surface，不引入 RT scheduler 或 local MAC API。 |
| Npcap manual smoke | `lockwire/driver/native/native.mbt`、`lockwire/cmd/main/main.mbt` | 手动入口要求 interface 和 allow flag；缺少显式授权时不打开 NIC，并把 live evidence 保持 false。 | 采纳安全阀 | raw socket 也必须默认不打开网卡，只有显式 `--allow-send` / `--allow-capture` 才尝试实机路径。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Linux raw socket C ABI | `stub_raw_socket_linux.c` | `lockwire_native_raw_socket_*` | Lockwire 自有 C stub，Linux 实现和非 Linux unsupported 在同一能力文件内，便于 catalog 审计。 |
| MoonBit FFI shim | `ffi_raw_socket_native.mbt` / `ffi_raw_socket_fallback.mbt` | `lockwire/driver/native` package-local | 延续 D6S 的 ability-family split，避免把 raw socket 塞进 Npcap shim。 |
| Report surface | `NativeRawSocketAdapterReport`、`NativeRawSocketManualSmokeReport` | tests / CLI / README | 把 ABI present、manual gate、send/capture evidence 和 unsupported platform 明确分开。 |
| CLI 手动入口 | `raw-socket-list-ifaces`、`raw-socket-smoke` | `lockwire/cmd/main` | Linux 上可复制 interface 名并手动跑 send/capture；Windows 自动验证只证明 unsupported 不误报。 |
| Evidence 边界 | `live_*_evidence` 默认 false | `TASKS.md` / README | 本轮只实现可调用底层 surface，不用 Windows 本机验证 Linux raw socket，也不声称 pcap/tshark 或设备互操作。 |

## 风险与开放问题
- 当前工作区在 Windows 上，无法编译运行 Linux `AF_PACKET` 分支；Windows native 验证只覆盖非 Linux unsupported stub 和 MoonBit report 边界。
- Linux raw socket 需要 root/CAP_NET_RAW 或等价权限；即使 ABI surface 存在，真实 send/capture evidence 仍归 D1V locked blocker。
- 本轮不实现 `local_mac`、non-blocking drain、timestamp、fanout、PACKET_MMAP、AF_XDP/DMA 或 tshark artifact。

## 实现目标
- `lockwire/driver/native/stub_raw_socket_linux.c`：新增 Linux `AF_PACKET` raw socket open/send/capture/close/listing 与非 Linux unsupported symbols。
- `lockwire/driver/native/ffi_raw_socket_native.mbt`、`ffi_raw_socket_fallback.mbt`：新增 ability-family FFI shim。
- `lockwire/driver/native/native.mbt`：新增 raw socket adapter/report/manual smoke、interface parser、通用 Ethernet smoke frame alias。
- `lockwire/cmd/main/main.mbt`：新增 `raw-socket-list-ifaces`、`raw-socket-smoke` 手动命令。
- `lockwire/driver/native/stub_catalog.mbt`、`moon.pkg`、tests、README、TASKS：同步 catalog、计数、文档和非 live evidence 边界。

## 来源
- `TASKS.md`，访问日期 2026-07-01：D1V locked blocker 仍列 Linux raw socket、真实 raw frame、pcap/tshark 和设备互操作缺口。
- `docs/research/d1-link-driver-layer.md`，访问日期 2026-07-01：Lockwire 拥有 driver/stub，协议栈 provider 不反向拥有公共底层驱动。
- `MoonECAT/hal/native/linux_raw_socket_ffi.mbt`、`MoonECAT/hal/native/platform_stub.c`，访问日期 2026-07-01：Linux raw socket availability/list/open/send/recv/close 与非 Linux unsupported shape。
- `profinet_master/ffi/rawnet/rawnet.mbt`、`profinet_master/ffi/rawnet/rawnet_linux.c`，访问日期 2026-07-01：Linux `AF_PACKET`、`poll` receive、raw frame send/list interface 参考。
- `lockwire/driver/native/native.mbt`、`lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：Npcap manual gated smoke/report 形状。
