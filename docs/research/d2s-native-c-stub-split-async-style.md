# D2S Native C Stub 拆分研究

## 范围

- 任务：`D2S-NATIVE-C-STUB-SPLIT-ASYNC-STYLE`。
- 运行阶段：native local smoke / structure refactor。
- 证据类别：本地 `lockwire/driver/native`、本地 `MoonECAT/hal/native`、本地 `profinet_master/ffi/*`、`docs/clock-layer.md`、`docs/lockwire-plan.md`。
- 目标：把 D2L 后膨胀的单体 `stub.c` 拆为 common、clock、pcap writer、UDP Windows、UDP POSIX 等能力文件，让后续 raw/Npcap/zero-copy 能按能力继续补齐。
- 非目标：不新增 raw Ethernet、Npcap/libpcap、SocketCAN/TAP/serial、zero-copy、真实 NIC、pcap/tshark 或设备互操作；不改变 MoonBit public API。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D2L Lockwire native stub | `lockwire/driver/native/stub.c`、`moon.pkg` | 单个 C 文件同时承载 last error、handle table、highres clock、pcap writer、UDP Windows/POSIX。 | 拆分 | 功能已可验证，但继续接 raw/Npcap/zero-copy 会让审查边界失控。 |
| MoonECAT native HAL | `MoonECAT/hal/native/moon.pkg`、`platform_stub.c`、`zero_copy_stub.c`、`pcap_compat.h` | `native-stub` 可列多个 C 文件；zero-copy stub 通过 header/extern 复用 platform stub 的 handle / Npcap 符号。 | 采纳包形状 | 证明 MoonBit native-stub 多文件、能力文件和共享 header 形状可行。 |
| `profinet_master` UDP/pcap/rawnet | `profinet_master/ffi/udpnet/moon.pkg`、`pcapdump/moon.pkg`、`rawnet/moon.pkg` | 每个 FFI 包按能力或平台列多个 C 文件，如 `udpnet_windows.c` / `udpnet_linux.c`。 | 采纳分文件策略 | Lockwire 需要同类可审计能力边界，但不 import `profinet_master`。 |
| `docs/clock-layer.md` async 边界 | §1.5、§3.7 | async timer 的时间源不可注入；sim/profile 下必须靠能力纪律裁剪，Lockwire reactor 自有。 | 采纳原则 | D2S 的“async-style”不是引入 async，而是采用 backend/profile 分层和可裁剪能力边界。 |
| `docs/lockwire-plan.md` profile 纪律 | §4、§11 | wasm profile 禁止 C FFI/raw NIC，real/native profile 与 sim/wasm profile 通过 backend capability 分离。 | 采纳 | native C stub 拆分必须保持 fallback `.mbt` 和 wasm 编译路径不碰 C FFI。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| shared state | `stub_common.c` / `stub_common.h` | C-only | 承载 `lockwire_native_set_error`、last error exports、handle helper 和 network byte-order helper，避免每个能力复制错误状态。 |
| highres clock | `stub_clock.c` | `lockwire_native_highres_micros` | 独立于 pcap/UDP，后续可对齐 OS clock capability。 |
| pcap artifact writer | `stub_pcap.c` | `lockwire_native_pcap_*` | 保持本地 artifact writer 与 live capture 分离，避免误称 Npcap/libpcap evidence。 |
| UDP socket ABI | `stub_udp_windows.c` / `stub_udp_posix.c` | `lockwire_native_udp_*` | 平台差异集中在平台文件，保留 Windows 动态 Winsock 和 POSIX BSD socket 的可审计边界。 |
| MoonBit API | 不新增 public name | `ffi_native.mbt` / `native.mbt` | D2S 是结构重构，`.mbti` 不应产生 public API 变化。 |

## 风险与开放问题

- 多 C 文件共享 error state 后，所有能力仍使用同一个 last error surface；这符合 D2L 行为，但将来并发 native backend 可能需要 per-handle 或 per-thread error。
- UDP Windows/POSIX 分文件后，unsupported native 平台仍要有 fallback symbol，避免 native link 失败；本轮由 `stub_udp_posix.c` 的 non-Windows unsupported branch 覆盖。
- C 文件拆分只让后续 raw/Npcap/zero-copy 可接入，不等于已经实现这些能力。
- `moon info` 仍会刷新被 `.gitignore` 忽略的 `pkg.generated.mbti`；D2S 不改变 MoonBit public API，审查重点是确认没有 tracked API churn。

## 实现目标

- `lockwire/driver/native/stub_common.h`、`stub_common.c`：共享错误状态、last error exports、handle helper 与 network byte-order helper。
- `lockwire/driver/native/stub_clock.c`：移动 highres clock C ABI。
- `lockwire/driver/native/stub_pcap.c`：移动 classic pcap artifact writer C ABI。
- `lockwire/driver/native/stub_udp_windows.c`：移动 Windows dynamic Winsock UDP C ABI。
- `lockwire/driver/native/stub_udp_posix.c`：移动 POSIX UDP C ABI，并保留 unsupported non-Windows/native symbol。
- `lockwire/driver/native/moon.pkg`：`native-stub` 从单 `stub.c` 改为多文件列表。
- `lockwire/README.mbt.md`、`TASKS.md`：回填结构边界和验证证据。

## 来源

- `lockwire/driver/native/stub.c`、`moon.pkg`，访问日期 2026-07-01：D2L 后单体 native stub 形状。
- `MoonECAT/hal/native/moon.pkg`、`platform_stub.c`、`zero_copy_stub.c`、`pcap_compat.h`，访问日期 2026-07-01：多 native-stub C 文件与共享 header/extern 参考。
- `profinet_master/ffi/udpnet/moon.pkg`、`udpnet_windows.c`、`udpnet_linux.c`，访问日期 2026-07-01：按平台拆分 UDP socket C ABI。
- `profinet_master/ffi/pcapdump/moon.pkg`、`pcapdump_windows.c`、`pcapdump_linux.c`，访问日期 2026-07-01：按平台拆分 pcap writer C ABI。
- `docs/clock-layer.md` §1.5、§3.7，访问日期 2026-07-01：async timer 不可注入与 Lockwire 自有 reactor / profile 裁剪原则。
- `docs/lockwire-plan.md` §4、§11，访问日期 2026-07-01：backend profile 和 wasm/native 能力纪律。
