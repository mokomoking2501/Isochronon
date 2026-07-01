# D4Z Zero-copy FramePool 本地 Smoke 研究

## 范围

- 任务：`D4Z-ZERO-COPY-FRAME-POOL-SMOKE`。
- 运行阶段：native C stub / borrowed buffer local evidence。
- 证据类别：本地 `lockwire/driver/native`、本地 `MoonECAT/hal` 参考资产。
- 目标：从 `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 拆出本地可验证的 zero-copy FramePool 子能力，证明 Lockwire-owned C stub 可以管理预分配 frame slots，并通过 MoonBit `FixedArray[Byte]` borrowed buffer 完成 write/read/copy/lifecycle/free_count smoke。
- 非目标：不打开真实 NIC，不实现 Npcap/libpcap raw frame open/send/recv，不实现 Linux raw socket，不接 DMA/AF_XDP，不生成 pcap/tshark 或设备互操作 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| MoonECAT FramePool | `MoonECAT/hal/frame_pool.mbt` | 使用 `FixedArray[FixedArray[Byte]]` 管理 slot，状态为 `Free/Acquired/Filled/Sending/Sent/Receiving/Received`，提供 acquire、mark、release、read/write helper。 | 采纳生命周期模型 | 适合迁移成 Lockwire 本地 C stub 的 slot 状态机，但不能直接依赖 MoonECAT 包。 |
| MoonECAT zero-copy FFI | `MoonECAT/hal/native/zero_copy_ffi.mbt`、`zero_copy_stub.c` | 以 `#borrow(buf)` 把 `FixedArray[Byte]` 传给 C，C 端直接向调用方 buffer `memcpy` 或从 buffer send。 | 采纳 borrowed buffer ABI，拒绝 live path | `#borrow FixedArray` 是本地可验证接口形状；Npcap/Linux send/recv 需要真实 adapter、权限和 packet evidence。 |
| MoonECAT mock zero-copy NIC | `MoonECAT/hal/mock/zero_copy_mock.mbt` | 用 FramePool 的 TX/RX slot 做 loopback，证明无 live NIC 的 slot reuse 与 payload 读回。 | 采纳本地 smoke 形状 | Lockwire 本轮实现 C stub 版本的本地 TX->RX copy，而不是接 MoonECAT mock。 |
| Lockwire native stubs | `lockwire/driver/native/stub_common.*`、`stub_pcap.c`、`stub_udp_*`、`stub_npcap_windows_*` | C ABI 已按 common/clock/pcap/UDP/Npcap 拆分，MoonBit 侧用 private FFI wrapper + public safe API。 | 采纳 | D4Z 新增独立 `stub_frame_pool.c`，保持 async-style 能力拆分。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| C stub ownership | `stub_frame_pool.c` | `native-stub` | Lockwire 自有 frame-slot ABI，避免把 MoonECAT/profinet_master 具体 live adapter 耦合进主框架。 |
| borrowed buffer | `frame_pool_write/read_into` + `#borrow FixedArray[Byte]` | `ffi_native.mbt` | 证明 MoonBit 预分配 buffer 可跨 C ABI 读写；C 不持有 buffer 引用。 |
| lifecycle report | `NativeFramePoolSmokeReport` | `native.mbt`、root facade | 结构化记录 slot lifecycle、payload digest、reuse/free_count 与 `zero_copy_live_evidence=false`。 |
| fallback boundary | `passes_no_live_boundary()` | wasm/fallback/root tests | wasm 下明确 unsupported，但仍可验证“无 live evidence claim”的边界。 |

## 风险与开放问题

- 当前 C stub 使用进程内 heap 管理 frame slots，不等同于 DMA ring、AF_XDP UMEM、Npcap packet buffer 或 kernel zero-copy。
- `FramePool::destroy` 仍是显式调用；后续若暴露长期 handle，应评估 external object/finalizer 或更严格的 owner 生命周期。
- `copy(tx, rx)` 是本地 smoke 证据，不能替代真实 NIC RX/TX，也不证明 cacheline、pinning、NUMA 或 realtime 性能。
- 真实 Npcap/libpcap raw frame send/recv、Linux raw socket、live zero-copy adapter、pcap/tshark 和设备互操作仍由 `D1V`/后续 locked 任务承接。

## 实现目标

- 新增 `lockwire/driver/native/stub_frame_pool.c`：管理固定数量 native FramePool handle、slot state、length、write/read/copy/mark/release/free_count。
- 更新 `moon.pkg` `native-stub` 列表，保持 common/clock/pcap/UDP/Npcap/FramePool 按能力拆分。
- 更新 `ffi_native.mbt` / `ffi_fallback.mbt`：新增 FramePool C ABI wrapper，native 使用 `#borrow`，fallback 返回 unsupported。
- 更新 `native.mbt`：新增 `NativeFramePool`、`NativeFrameRef`、`NativeFrameSlotState`、`NativeFramePoolSmokeReport`、`native_frame_pool_smoke()`。
- 更新 native/root tests、README 和 `TASKS.md`，明确本地 smoke 完成与 live/raw blocker 保留。

## 来源

- `MoonECAT/hal/frame_pool.mbt`，访问日期 2026-07-01：FramePool 状态机、slot lifecycle、read/write helper。
- `MoonECAT/hal/native/zero_copy_ffi.mbt`、`MoonECAT/hal/native/zero_copy_stub.c`，访问日期 2026-07-01：`#borrow FixedArray[Byte]` FFI 与 C 端 direct buffer copy 形状。
- `MoonECAT/hal/mock/zero_copy_mock.mbt`，访问日期 2026-07-01：无 live NIC 的 TX/RX slot loopback smoke 形状。
- `lockwire/driver/native/stub_common.h`、`stub_common.c`、`moon.pkg`，访问日期 2026-07-01：Lockwire-owned split C stub 结构和 shared error/handle helper。
- `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED`，访问日期 2026-07-01：live raw/Npcap/zero-copy evidence blocker。
