# D2L UDP Loopback Adapter Smoke 研究

## 范围

- 任务：`D2L-UDP-LOOPBACK-ADAPTER-SMOKE`。
- 运行阶段：native local smoke / offline evidence。
- 目标：把 Lockwire-owned native stub 从 highres clock + pcap artifact writer 扩展到本地 UDP socket loopback，证明 `open/bind/send_to/receive/timeout/close` 可以被 MoonBit native-stub 验证。
- 证据类别：本地 `lockwire/driver/native`、本地 `profinet_master/ffi/udpnet` 参考实现、既有 D1/D1N/MC1 研究。
- 非目标：不实现 raw Ethernet、Npcap/libpcap、SocketCAN/TAP/serial、真实 NIC、pcap/tshark 或设备互操作；不把 UDP loopback 当成 EtherCAT/PROFINET live evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D1N native stub | `lockwire/driver/native/native.mbt`、`stub.c` | 已有 Lockwire-owned C ABI、fallback/native target gate、highres clock、classic pcap writer 和 native wbtest。 | 采纳并扩展 | UDP loopback 应留在同一 native stub 包，继续保持 Lockwire 自有底层能力。 |
| D1 driver catalog | `lockwire/driver/driver.mbt`、`docs/research/d1-link-driver-layer.md` | Catalog 已登记 UDP datagram socket 是底层能力，但 D1/D1N 尚未实现 UDP C ABI。 | 采纳 | D2L 补的是 catalog 中本地可闭合的 UDP 能力，不改变协议栈 provider 边界。 |
| `profinet_master` udpnet | `profinet_master/ffi/udpnet/udpnet.mbt`、`udpnet_windows.c`、`udpnet_linux.c`、`udpnet_wbtest.mbt` | Native-only UDP socket；Windows 动态加载 Winsock，Linux/BSD socket；wbtest 用 127.0.0.1 round-trip 和 receive timeout 验证本地 socket。 | 采纳形状，拒绝依赖 | 这是最接近的本地参考，但 Lockwire 不 import `profinet_master`，只复用 handle table、loopback smoke 和 timeout 语义。 |
| MC1 六件套 | `docs/research/mc1-moonecat-medium-sixpack-feasibility.md` | MC1F live NIC/真实从站/pcap/tshark 仍是 blocked；MC1A-D 是 offline/simulation evidence。 | 采纳边界 | 本轮只补 native 底层可验证能力，不能用 loopback 推导真实 EtherCAT/PROFINET 介质可用。 |
| Locked validation backlog | `TASKS.md` `D1V`、`D2V`、`MC1F` | raw socket、Npcap、SocketCAN/TAP/serial、真实 NIC 和外部 oracle 都需要权限、设备或 pcap evidence。 | 保持 Blocked | 本地 UDP loopback 可以解锁为 Done，但 live adapter 仍需要独立证据。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| UDP socket wrapper | `NativeUdpSocket` | `lockwire/driver/native` | 与 `NativePcapWriter` 并列，表示 Lockwire-owned native C ABI，不反向依赖协议包。 |
| 本地 smoke report | `NativeUdpLoopbackSmokeReport` | native wbtest / root facade | 结构化记录 loopback、timeout、payload digest 和 `live_nic_evidence=false`，避免把本地 socket 当 live device。 |
| fallback 语义 | `ffi_fallback.mbt` 返回 unsupported | wasm-gc / non-native | wasm profile 可编译但不运行 C FFI，符合能力裁剪纪律。 |
| native C ABI | `lockwire_native_udp_open/sendto/receive/close/bound_port` | 本轮先落在既有 `stub.c`；后续 `D2S` 拆分 | 先证明 UDP loopback 能力可验证；C stub 的 async-style 能力/platform 拆分单独成任务，避免本轮同时做功能和结构重构。 |
| D1V 拆分 | `D2L` Done，`D1V` 继续 Blocked | `TASKS.md` | UDP loopback 是本地可闭合能力；raw socket/Npcap/zero-copy/live capture 仍需独立验证。 |

## 风险与开放问题

- UDP loopback 只验证 OS socket ABI 与本地数据路径，不证明实时性、网卡路径、广播/多播、接口枚举或 fieldbus 语义。
- Windows 端采用动态 Winsock，减少 link 配置，但仍依赖系统 `ws2_32.dll`；native wbtest 是本地验证，不是发布级矩阵。
- `NativeUdpSocket::open_loopback(bind_port=0)` 使用 ephemeral receiver port，降低端口冲突；如本机安全策略禁止 loopback socket，native test 会暴露环境问题。
- `D1V` 仍保留 raw Ethernet/Npcap/zero-copy/live evidence；`D2V` 仍保留 SocketCAN/TAP/serial 真实 adapter。
- C stub 拆分不并入本轮：新增 `D2S-NATIVE-C-STUB-SPLIT-ASYNC-STYLE`，按 async-style backend/profile 思路把 common、clock、pcap、UDP、后续 raw/Npcap/zero-copy 拆到可审计文件。

## 实现目标

- `lockwire/driver/native/stub.c`：本轮先新增 UDP open/bound_port/sendto/receive/close C ABI；后续 D2S 再拆分 C 文件。
- `lockwire/driver/native/ffi_native.mbt`、`ffi_fallback.mbt`：新增 native/fallback FFI 入口。
- `lockwire/driver/native/native.mbt`：新增 `NativeUdpSocket`、`NativeUdpLoopbackSmokeReport`、`native_udp_loopback_smoke`。
- `lockwire/driver/native/native_wbtest.mbt`：覆盖 loopback round-trip 与 timeout benign。
- `lockwire/Lockwire.mbt`、`Lockwire_test.mbt`、`README.mbt.md`：同步 root facade 与文档。
- `TASKS.md`：归档 D2L，修复 locked validation 表损坏行，保留 live blockers。
- `TASKS.md`：新增 D2S 后续任务，参考 async-style backend/profile 分层拆 C stub。

## 来源

- `lockwire/driver/native/native.mbt`、`ffi_native.mbt`、`ffi_fallback.mbt`、`stub.c`，访问日期 2026-07-01：当前 Lockwire-owned native stub、highres clock、pcap writer 与 fallback 形状。
- `profinet_master/ffi/udpnet/udpnet.mbt`、`udpnet_windows.c`、`udpnet_linux.c`、`udpnet_wbtest.mbt`，访问日期 2026-07-01：UDP socket wrapper、Windows dynamic Winsock、BSD socket 和 loopback/timeout wbtest 参考。
- `docs/research/d1-link-driver-layer.md`，访问日期 2026-07-01：UDP datagram socket 作为底层 driver catalog 能力。
- `docs/research/d1n-lockwire-native-link-stubs.md`，访问日期 2026-07-01：Lockwire-owned C stub 第一阶段边界和 UDP 延后原因。
- `docs/research/mc1-moonecat-medium-sixpack-feasibility.md`，访问日期 2026-07-01：MC1F live NIC/pcap/tshark/认证仍 blocked 的边界。
