# D5S Native Stub Module Catalog 研究

## 范围

- 任务：`D5S-NATIVE-STUB-MODULE-CATALOG`。
- 运行阶段：native C stub structure audit / offline catalog validation。
- 证据类别：本地 `lockwire/driver/native`、既有 D2S/D3S/D4Z 研究记录、`TASKS.md` live blocker。
- 目标：把已拆分的 Lockwire-owned native C stubs 变成可测试 catalog，记录 module id、C file、symbol family、target gate、fallback behavior 与 live boundary，避免后续 raw/live 能力重新混回 loader/listing 或 wasm fallback 路径。
- 非目标：不新增 C ABI，不实现 raw Ethernet/Npcap open/send/recv，不运行 pcap/tshark，不声明 live NIC、DMA、AF_XDP 或设备互操作 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D2S C stub 拆分 | `docs/research/d2s-native-c-stub-split-async-style.md`、`lockwire/driver/native/stub_common.*`、`stub_clock.c`、`stub_pcap.c`、`stub_udp_*` | 已按 common、clock、pcap writer、UDP Windows/POSIX 拆开，`moon.pkg` 使用多文件 `native-stub`。 | 采纳 | D5S 的 catalog 以这些 C file 为第一批 module descriptor。 |
| D3S Npcap 拆分 | `docs/research/d3s-native-c-stub-adapter-split-followup.md`、`stub_npcap_windows_loader.c`、`stub_npcap_windows_listing.c`、`stub_npcap_unsupported.c` | Windows loader 与 interface listing 已拆开，非 Windows native 有 unsupported symbols。 | 采纳 | catalog 必须区分 runtime probe / listing / unsupported，不把 raw capture/send 写成已完成。 |
| D4Z FramePool smoke | `docs/research/d4z-zero-copy-frame-pool-smoke.md`、`stub_frame_pool.c` | 本地 FramePool 管理 slot state、borrowed `FixedArray[Byte]` write/read/copy/lifecycle/free_count。 | 采纳 | FramePool 是 local buffer boundary，不是 live zero-copy adapter。 |
| native fallback | `lockwire/driver/native/ffi_fallback.mbt` | 非 native backend 返回 unsupported / empty / false，不触碰 C FFI。 | 采纳 | descriptor 增加 `moonbit_fallback_available`，测试保证 wasm/fallback 边界不丢。 |
| live blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | raw frame send/recv、Linux raw socket、live zero-copy、DMA/AF_XDP、pcap/tshark/live evidence 仍 blocked。 | 保留 | D5S 只增加结构验收，不解锁 live evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| module descriptor | `NativeStubModuleDescriptor` | `lockwire/driver/native`、root facade | 公开每个 C stub module 的 `id`、`c_files`、`support_files`、`symbol_family`、`target_gate`、`fallback_behavior`、`live_boundary`。 |
| target gate | `NativeStubTargetGate` | tests / docs / future capaudit | 区分 native-all、Windows-only、POSIX-like 与 non-Windows unsupported symbols。 |
| fallback parity | `NativeStubFallbackBehavior` 与 `moonbit_fallback_available` | `NativeStubModuleReport` | 让 wasm/fallback 不触碰 C FFI 成为可测试属性。 |
| live boundary | `NativeStubLiveBoundary` | report / README | 把 local artifact、local loopback、runtime probe、local buffer 与 unsupported-only 明确分开。 |
| catalog report | `native_stub_module_report()` | root facade、tests、TASKS evidence | 统计 catalog 与 `native-stub` file mirror 的一致性、fallback gap、raw/live adapter count。 |
| manifest audit | `scripts/check-native-stub-catalog.ps1` | validation command | 直接解析 `moon.pkg` `native-stub` 列表与 `stub_catalog.mbt` `c_files`，弥补 MoonBit 测试无法读取 package manifest 的缺口。 |

## 风险与开放问题

- `native_stub_declared_c_files()` 是 `moon.pkg` `native-stub` 列表的 MoonBit mirror；MoonBit 测试可比较 mirror 与 descriptor，但仍需要 review/`git diff` 审查确认 mirror 与 `moon.pkg` 同步。
- catalog public API 会进入 `.mbti`，这是有意的审查面；后续如果改 C file 边界，需要同时更新 descriptor、tests、README 与 `TASKS.md`。
- D5S 没有新增 raw adapter；后续 `stub_npcap_windows_raw.c`、Linux raw socket、SocketCAN/TAP/serial 或 live zero-copy 仍应拆成独立任务，并保留 `D1V`/`D2V` blocker 直到有 live evidence。

## 实现目标

- `lockwire/driver/native/stub_catalog.mbt`：新增 descriptor enum/struct、catalog、declared C file mirror、report 与 no-live helper。
- `lockwire/driver/native/native_test.mbt`：覆盖 catalog file count、一致性、fallback gap、raw/live adapter count、Npcap runtime-probe/unsupported 边界。
- `lockwire/Lockwire.mbt`、`lockwire/Lockwire_test.mbt`：root facade re-export 与 smoke。
- `scripts/check-native-stub-catalog.ps1`：静态校验 `moon.pkg` `native-stub` 列表和 catalog `c_files` 一致。
- `lockwire/README.mbt.md`：回填 native stub module catalog 说明。
- `TASKS.md`：归档 D5S，保留 live raw adapter blocker。

## 来源

- `docs/research/d2s-native-c-stub-split-async-style.md`，访问日期 2026-07-01：common/clock/pcap/UDP C stub 拆分原则。
- `docs/research/d3s-native-c-stub-adapter-split-followup.md`，访问日期 2026-07-01：Npcap loader/listing/unsupported 边界。
- `docs/research/d4z-zero-copy-frame-pool-smoke.md`，访问日期 2026-07-01：FramePool local buffer smoke 与 borrowed buffer FFI 边界。
- `lockwire/driver/native/moon.pkg`、`ffi_native.mbt`、`ffi_fallback.mbt`、`stub_*.c`，访问日期 2026-07-01：当前 native C stub file list、FFI wrapper 与 fallback behavior。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-01：manifest/catalog 静态一致性校验。
- `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED`，访问日期 2026-07-01：raw/live validation blocker。
