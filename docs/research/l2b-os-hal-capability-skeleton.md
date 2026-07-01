# L2B OS/HAL Capability Skeleton 研究

## 范围

- 任务：`L2B-OS-HAL-CAPABILITY-SKELETON`。
- 运行阶段：architecture / capability gate / local static evidence。
- 证据类别：本地计划文档、现有 Lockwire package、D1/D4 native stub 研究记录。
- 目标：新增 `lockwire/os` 与 `lockwire/hal` 的能力描述骨架，把 `sim-native`、`sim-wasm`、`replay`、`native-real`、`real-linux`、`real-embedded` 的 OS/HAL 依赖裁剪显式化；用本地 tests 证明 wasm profile 不引入 C FFI/raw NIC/IRQ/DMA/live I/O。
- 非目标：不实现 epoll/IOCP/ThreadX event loop，不实现真实 raw socket/TAP/SocketCAN/Npcap open/send/recv，不实现 DMA/IRQ/MAC/UART/CAN-FD driver，不声明实时性、设备互操作、pcap/tshark 或认证 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire plan | `docs/lockwire-plan.md` §2.3/§4/§11/§15 | 规划 `lockwire/os` 承接 raw socket、Npcap 等真实 I/O 后端，`lockwire/hal` 承接 ThreadX/HPM/bare-metal、UART/MAC/CAN-FD，且 `sim-wasm` 禁止 OS/HAL/FFI/raw NIC。 | 采纳 | L2B 直接把计划中的 capability/profile 纪律落成可检查 schema。 |
| Isochronon architecture | `docs/Isochronon-architecture.md` §5.3/§5.5/§6 | 协议包不得 import OS 能力；raw NIC/vcan/zenoh-pico 通过 native FFI target 隔离；wasm 侧空桩或不支持。 | 采纳 | 新包必须是 descriptor-only，不反向污染 core/sim/wasm 或协议包。 |
| Core profile | `lockwire/core/core.mbt` | 已有 `BackendProfile`：`SimNative`、`SimWasm`、`Replay`、`RealLinux`、`RealEmbedded`，用于 trace/backend digest。 | 部分采纳，不直接修改 | L2B 需要额外表达计划中的 `native-real` 能力裁剪；为避免改变 trace digest API，本轮新增 `CapabilityProfile` 而不扩展 `core.BackendProfile`。 |
| Native stubs | `lockwire/driver/native/` | 已完成 highres clock、pcap writer、UDP loopback、Npcap runtime probe/listing、本地 FramePool smoke。 | 采纳为 capability reference | OS/HAL catalog 引用这些已存在能力作为本地证据，但不把 live/raw adapter 标为完成。 |
| D1/D4 研究 | `docs/research/d1-link-driver-layer.md`、`docs/research/d4z-zero-copy-frame-pool-smoke.md` | raw Ethernet/Npcap/Linux raw socket/live zero-copy 仍需要权限、接口、pcap/tshark 或设备证据；FramePool smoke 只证明本地 borrowed buffer ABI。 | 采纳 blocker | L2B report 必须保留 no-live 边界，不能把 descriptor 当成 real backend。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| profile gate | `CapabilityProfile` | `lockwire/os` | 表达 `sim-native`、`sim-wasm`、`replay`、`native-real`、`real-linux`、`real-embedded`，避免改动 `core.BackendProfile`。 |
| OS 能力 | `OsCapabilityDescriptor` / `OsCapabilityReport` | `lockwire/os`、root facade | 记录 virtual clock/timer、native stub、UDP socket、raw NIC、pcap writer、event-loop 边界和 wasm 违规计数。 |
| HAL 能力 | `HalCapabilityDescriptor` / `HalCapabilityReport` | `lockwire/hal`、root facade | 记录 virtual link-port、native FramePool、embedded clock/IRQ/DMA/MAC/CAN-FD/UART 边界和 wasm 违规计数。 |
| 验证策略 | descriptor catalog + report `.passes()` | tests / future `tools/capaudit` | 先用纯 MoonBit schema 证明 profile discipline，后续静态审计工具可以消费同一 vocabulary。 |

## 风险与开放问题

- `CapabilityProfile` 与 `core.BackendProfile` 名义上重叠；本轮刻意不改 `core`，后续 E3 run profile 或 `tools/capaudit` 可决定是否合并或做转换。
- `native-real` 覆盖 Windows Npcap/IOCP/native stub 这类 host-real 能力；`real-linux` 专门覆盖 epoll/AF_PACKET/TAP/SocketCAN 等 Linux 能力。两者都不是 deterministic sim。
- HAL catalog 中的 embedded IRQ/DMA/MAC/CAN-FD/UART 是 capability contract，不是驱动实现；真实 ThreadX/HPM/bare-metal 仍由 `L2D-REAL-EMBEDDED-THREADX-HAL` Deferred 承接。
- D1V/D2V/R1V 的 live adapter、pcap/tshark、权限与硬件证据仍为 Blocked；L2B 不替代它们。

## 实现目标

- `lockwire/os/`：新增 `CapabilityProfile`、`OsCapabilityKind`、`OsCapabilityDescriptor`、`OsCapabilityReport`、`os_capability_catalog()`、`os_capability_report()`。
- `lockwire/hal/`：新增 `HalCapabilityKind`、`HalCapabilityDescriptor`、`HalCapabilityReport`、`hal_capability_catalog()`、`hal_capability_report()`。
- `lockwire/Lockwire.mbt`、`lockwire/moon.pkg`、README、tests：root facade 接入 `os`/`hal` package，验证 report 和 `sim-wasm` forbidden boundary。
- `TASKS.md`：归档 L2B，并保留 live/raw/embedded blockers。

## 来源

- `docs/lockwire-plan.md`，访问日期 2026-07-01：`lockwire/os`、`lockwire/hal`、native/wasm 分工、profile forbidden/allowed 表和 L2/L5 路线。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-01：协议包 OS 能力隔离、native FFI target 隔离、wasm 无 C FFI 约束。
- `lockwire/core/core.mbt`，访问日期 2026-07-01：现有 `BackendProfile` 与 deterministic 标记。
- `lockwire/driver/native/`，访问日期 2026-07-01：已完成的 native stub 本地能力边界。
- `docs/research/d1-link-driver-layer.md`、`docs/research/d4z-zero-copy-frame-pool-smoke.md`，访问日期 2026-07-01：live/raw adapter 与 zero-copy 本地 smoke 边界。
