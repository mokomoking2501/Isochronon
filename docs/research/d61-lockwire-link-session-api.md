# D61 Lockwire link session API 研究

## 范围
- 任务：把 `lockwire/driver/native` 从 smoke/evidence 面升级为协议无关链路 session API，让 Npcap、Linux raw socket 与 Windows/POSIX UDP 都有可登记、可调用、可测试的 open/send/receive/close session facade。
- 运行阶段：Lockwire native driver 层；本轮只复用既有 C ABI owner，不新增 C stub 符号，不接入协议栈。
- 证据类别：本地代码、本地文档、既有 no-live/native smoke；不包含真实 NIC 打开、Linux raw socket 权限实跑、pcap/tshark、设备互操作或认证证据。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Npcap live adapter | `lockwire/driver/native/native.mbt`、`ffi_npcap_native.mbt` | 已有 `NativeNpcapLiveAdapter::open/send_packet/set_filter/capture_one/close`，C ABI owner 分散在 `stub_npcap_windows_live*.c`。 | 采纳 | D61 不需要新增 C ABI；需要把这些方法提升为统一 session shape。 |
| Linux raw socket adapter | `lockwire/driver/native/native.mbt`、`ffi_raw_socket_native.mbt` | 已有 `NativeRawSocketAdapter::open/send_packet/capture_one/close`，非 Linux fallback 返回 unsupported。 | 采纳 | raw socket session 可复用现有 adapter，并保留手动 interface/allow gate。 |
| UDP socket adapter | `lockwire/driver/native/native.mbt`、`ffi_udp_native.mbt` | 已有 `NativeUdpSocket::open/send_to/receive/close` 与 loopback smoke；Windows/POSIX C stub 已拆分，非 native fallback 返回错误。 | 采纳 | UDP session 可作为不打开 NIC 的本地回环验证路径，也为后续普通 UDP transport 绑定做接口形状。 |
| FramePool wrapper | `lockwire/driver/native/native.mbt` | 已有 `NativeFramePool` lifecycle/state/io wrapper 与 local smoke。 | 采纳 | D61 session report 要证明 send/receive 可路由到 FramePool slot，但本轮不声称 DMA/AF_XDP zero-copy。 |
| Stub catalog | `lockwire/driver/native/stub_catalog.mbt` | catalog/ledger 已登记 Npcap、raw socket、UDP、FramePool 的 C file、FFI file、live boundary 与 fallback mirror。 | 采纳 | D61 的新增 API 是 MoonBit facade；catalog 审计应证明它绑定到既有 ABI owner，而不是复制 C owner。 |
| Native tests | `lockwire/driver/native/native_test.mbt`、`native_wbtest.mbt` | 现有测试覆盖 no-live manual gating、UDP loopback、FramePool local slot、catalog/ledger。 | 采纳 | 新测试应覆盖 session descriptor/report、no-live open refusal、UDP loopback session、FramePool path。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Session 种类 | `NativeLinkSessionKind` | `lockwire/driver/native` public API | 用开放到 provider 的 wrapper 前，先固定 Lockwire 底层三类 session：Npcap、raw socket、UDP。 |
| 能力登记 | `NativeLinkSessionDescriptor` / `native_link_session_catalog()` | tests / root facade / README | 证明每类 session 的 open/send/receive/close、FramePool、fallback、C ABI owner，不执行 live I/O。 |
| 可调用 facade | `NativeNpcapLinkSession`、`NativeRawSocketLinkSession`、`NativeUdpLinkSession` | 后续 harness/provider adapter | 保留 provider-specific handle，避免把不同链路强行塞进一个不安全 union，同时暴露一致的 `send_frame` / `receive_frame` / `close` 命名。 |
| 默认安全阀 | `allow_live_open` / `manual_interface_required` | session open | Npcap/raw socket 默认拒绝打开真实 NIC；UDP loopback 可作为本地 no-NIC session smoke。 |
| FramePool 路径 | `native_link_session_frame_pool_smoke()` | tests / report | 证明 session 层能组织 FramePool slot 读写，不声称 true zero-copy 或 DMA。 |

## 风险与开放问题
- 本轮不新增 C stub，因此“ABI owner”是既有 Npcap/raw/UDP/FramePool owner；如后续需要统一 C-level session vtable，可另拆任务。
- Npcap/raw socket session wrapper 只有显式 `allow_live_open=true` 才会调用底层 open；测试不传该开关，避免打开 NIC。
- UDP session 只能证明本地 loopback；不等价于真实网卡、PROFINET RT、EtherCAT 或设备互操作。
- FramePool session smoke 是 copied slot lifecycle，不是 DMA/AF_XDP/true zero-copy。

## 实现目标
- `lockwire/driver/native/link_session.mbt`：新增 session descriptor/report、三类 session wrapper、UDP loopback session smoke 与 FramePool smoke。
- `lockwire/driver/native/native_test.mbt`、`native_wbtest.mbt`：覆盖 catalog/report、no-live open refusal、UDP loopback、FramePool path。
- `lockwire/Lockwire.mbt`、`lockwire/Lockwire_test.mbt`：root facade re-export 与 smoke。
- `lockwire/README.mbt.md`：记录 D61 session API 边界。
- `TASKS.md`：归档 D61，保留真实 NIC/live evidence blocker。

## 来源
- `TASKS.md`，访问日期 2026-07-02：`D61-LOCKWIRE-LINK-SESSION-API` 验收范围。
- `lockwire/driver/native/native.mbt`，访问日期 2026-07-02：Npcap/raw socket/UDP/FramePool 现有 wrapper。
- `lockwire/driver/native/ffi_npcap_native.mbt`，访问日期 2026-07-02：Npcap C ABI wrapper。
- `lockwire/driver/native/ffi_raw_socket_native.mbt`，访问日期 2026-07-02：raw socket C ABI wrapper。
- `lockwire/driver/native/ffi_udp_native.mbt`，访问日期 2026-07-02：UDP C ABI wrapper。
- `lockwire/driver/native/stub_catalog.mbt`，访问日期 2026-07-02：既有 C ABI owner、fallback mirror 与 live boundary catalog。
- `lockwire/driver/native/native_test.mbt`、`lockwire/driver/native/native_wbtest.mbt`，访问日期 2026-07-02：现有 no-live/native smoke 测试边界。
