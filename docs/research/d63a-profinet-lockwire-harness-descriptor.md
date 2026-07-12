# D63A PROFINET Lockwire Harness Descriptor 研究

## 范围
- 任务：把 `profinet_master` 现有 `ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump` 的调用面先登记到 `fieldbus_core/profinet_master_harness`，证明迁移边界，而不是立即把协议栈耦合到 Lockwire。
- 运行阶段：DCP raw Ethernet、CL-RPC UDP、RT 周期 loop、pcap baseline 记录与 native interface listing。
- 证据类别：本地代码审计 / 已有 Lockwire native substrate / 离线 descriptor 测试。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `profinet_master` 根 facade | `profinet_master/moon.pkg`、`scan_native.mbt`、`gsd_native.mbt` | 根包 native 目标 import `ffi/rawnet`，`scan_native` 直接打开 `@rawnet.RawSocket` 做 DCP scan/get/set，`gsd_native` 复用 scan 结果做 GSD 校验。 | 采纳为迁移输入 | 这说明 protocol/runtime 纯包之外还有 root facade native 面，需要后续从根包移到 harness 入口。 |
| `profinet_master` live CLI | `profinet_master/cmd/main/moon.pkg`、`live_misc.mbt`、`rpc_connect.mbt`、`pcap_baseline.mbt` | `cmd/main` 直接 import `ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump`，承担 `list-ifaces`、`scan`、DCP get/set、`rpc-b4*`、`pcap-baseline` 等 live 命令。 | 采纳为迁移输入 | live CLI 是后续 D63B 的主要搬迁面，不能在协议栈里继续保留自有 FFI。 |
| `ffi/rawnet` | `profinet_master/ffi/rawnet/rawnet.mbt` | 同一个包承载 raw socket open/send/receive/local_mac/set_nonblock/list_interfaces、last_rx timestamp、monotonic/highres/sleep、Windows realtime priority/affinity。 | 部分采纳 | raw frame 与 interface listing 能映射到 Lockwire native session；`local_mac`、`last_rx`、`set_nonblock`、`sleep_until_micros`、realtime/affinity 需要后续补 wrapper/ABI 后才能删除旧包。 |
| `ffi/udpnet` | `profinet_master/ffi/udpnet/udpnet.mbt` | `UdpSocket` 提供 native UDP open/send_to/receive/close，服务 CL-RPC 和 helper traffic。 | 采纳 | Lockwire 已有 `NativeUdpLinkSession` 和 UDP loopback smoke，可作为 provider wrapper substrate。 |
| `ffi/pcapdump` | `profinet_master/ffi/pcapdump/pcapdump.mbt` | `PcapWriter` 写 classic Ethernet pcap，供 `pcap-baseline` 归档。 | 采纳 | Lockwire 已有 `NativePcapWriter` 与 pcap artifact checker，可迁为 harness 侧 writer。 |
| Lockwire native session | `lockwire/driver/native/link_session.mbt` | 已有 `native.link-session.npcap`、`native.link-session.raw-socket`、`native.link-session.udp`，并登记 C ABI owner、fallback mirror、manual live gate。 | 采纳 | 证明 D63A 不需要新增 C stub；先由 provider harness 绑定旧 FFI surface 到现有 session。 |
| D1 provider-owned harness | `docs/research/d1r-provider-owned-master-harness.md`、`fieldbus_core/profinet_master_harness/harness.mbt` | Lockwire 只定义 descriptor schema，provider companion 包交付具体 stack/control path 与 driver ids。 | 采纳 | 保持 `protocol_import_free` 对称性：Lockwire 不 import 协议栈，协议栈也不 import Lockwire。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| PROFINET 旧 FFI 到 Lockwire substrate | `ProfinetLockwireIoBinding` | `fieldbus_core/profinet_master_harness` | companion 包可同时 import `mokomoking2501/lockwire/driver` 与 `mokomoking2501/lockwire/driver/native`，但不要求 `profinet_master` 反向依赖 Lockwire。 |
| 迁移验收报告 | `ProfinetLockwireIoBindingReport::passes` | harness tests | 用 count 和 reference check 证明 raw/UDP/pcap/clock/listing 都被登记，同时显式保留删除阻塞 gap。 |
| live CLI 搬迁 | provider wrapper symbol，例如 `ProfinetLockwireRawEthernetAdapter` | 后续 `fieldbus_core` harness entry | `list-ifaces`、`scan`、`rpc-b4*`、`pcap-baseline` 应搬到 harness 入口，协议栈只保留 sans-I/O protocol/runtime。 |
| rawnet 删除前缺口 | `delete_blocked_by_gap`、`gap_note` | D63B/D63C/D63D | 避免把 highres/sleep/realtime/local_mac/last_rx/set_nonblock 混在 raw frame 迁移里误报完成。 |

## 风险与开放问题
- `profinet_master/ffi/rawnet` 的 Windows raw path 实际依赖 Npcap；当前 Lockwire driver catalog 的 Windows raw frame id 仍叫 `moonecat.windows_npcap.raw_frame`，D63A 先复用现有 catalog，不在本轮重命名 driver id。
- `@native.highres_micros` 已存在，但 `sleep_until_micros`、Windows realtime priority/affinity 还没有等价 Lockwire wrapper；D63A 把它登记为删除 blocker。
- `RawSocket::local_mac`、`last_rx_sec/usec` 和 `set_nonblock` 在 DCP/RT loop 中有语义作用；删除旧 `rawnet` 前必须在 provider wrapper 或 Lockwire native session 上补齐。
- 本轮不打开 NIC，不产生 pcap/tshark、设备互操作或认证证据。

## 实现目标
- `fieldbus_core/profinet_master_harness/harness.mbt`：新增 PROFINET FFI 到 Lockwire native session/substrate 的 binding descriptor 与 report。
- `fieldbus_core/profinet_master_harness/harness_test.mbt`：覆盖 raw/UDP/pcap/clock/listing 计数、session 引用、无 direct protocol import、删除 gap。
- `fieldbus_core/README.mbt.md`：说明 PROFINET harness 当前只交付迁移 descriptor，live CLI 搬迁由后续任务完成。
- `TASKS.md`：将 D63 拆成 D63A-D，归档 D63A，保留 D63B/C/D Open。

## 来源
- `profinet_master/moon.pkg`，访问日期 2026-07-02：根 facade native target 仍 import `ffi/rawnet`。
- `profinet_master/cmd/main/moon.pkg`，访问日期 2026-07-02：live CLI 仍 import `ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump`。
- `profinet_master/ffi/rawnet/rawnet.mbt`，访问日期 2026-07-02：审计 raw socket、clock、realtime 与 interface listing surface。
- `profinet_master/ffi/udpnet/udpnet.mbt`，访问日期 2026-07-02：审计 UDP socket surface。
- `profinet_master/ffi/pcapdump/pcapdump.mbt`，访问日期 2026-07-02：审计 classic pcap writer surface。
- `lockwire/driver/native/link_session.mbt`，访问日期 2026-07-02：复用 `NativeLinkSessionDescriptor`、Npcap/raw-socket/UDP session catalog。
- `fieldbus_core/moonecat_master_harness/harness.mbt`，访问日期 2026-07-02：复用 D62A provider-owned binding report 形状。
