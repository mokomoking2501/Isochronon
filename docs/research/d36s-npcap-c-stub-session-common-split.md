# D36S Npcap C Stub Session/Common 拆分研究

## 范围

- 任务：`D36S-NPCAP-C-STUB-SESSION-COMMON-SPLIT`。
- 运行阶段：Lockwire native driver / C stub 结构硬化。
- 证据类别：本地源码、`moon.pkg` native-stub 清单、`stub_catalog.mbt`、`scripts/check-native-stub-catalog.ps1`、MoonBit native package tests。
- 目标：继续按 async-style 能力族拆分 Npcap Windows live C stub，把 session/open-close public ABI 与 handle table、handle helper、MoonBit bytes helper 分开。
- 非目标：本轮不打开真实 NIC，不发送或抓取真实 frame，不生成 live pcap/tshark evidence，不证明 Linux raw socket 权限、设备互操作、DMA/AF_XDP 或认证。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D18S Npcap 拆分 | `docs/research/d18s-npcap-live-c-stub-ability-split.md`、`stub_npcap_windows_live_send.c`、`stub_npcap_windows_live_filter.c`、`stub_npcap_windows_live_capture.c` | 已把 send/filter/capture public ABI 拆到独立 C 文件，`stub_npcap_windows_live.c` 保留 session/open-close 与共享 helper。 | 采纳并继续拆分 | D36S 的剩余缺口正是 session 文件仍承载 helper 状态。 |
| 当前 session 文件 | `lockwire/driver/native/stub_npcap_windows_live.c` | 同时包含 `g_npcap_live_handles`、`g_npcap_live_used`、`lockwire_native_npcap_live_handle_get`、`npcap_live_handle_alloc`、`lockwire_native_npcap_copy_moonbit_bytes_to_c_string` 与 `live_adapter_implemented/open_live/close_live` public ABI。 | 拆分 | helper 状态与 public ABI 混在同一文件，checker 无法固定 common/helper no-export 边界。 |
| Npcap shared header | `lockwire/driver/native/stub_npcap_windows.h` | 声明 loader wrappers、live handle-level wrappers、handle helper 和 bytes helper；不声明 `MOONBIT_FFI_EXPORT`。 | 保持并补声明 | header 应继续作为 internal helper contract，新增 `handle_alloc/release` 声明后仍不成为 public ABI roster 来源。 |
| native-stub catalog | `lockwire/driver/native/stub_catalog.mbt`、`native_test.mbt` | catalog 已固定 Npcap loader/listing/live/send/filter/capture/unsupported descriptors；raw socket/UDP 已有责任矩阵和 helper-only common 文件先例。 | 扩展 | 新增 Npcap common descriptor，并在测试中固定 common/helper 文件职责。 |
| catalog checker | `scripts/check-native-stub-catalog.ps1` | 当前脚本已经校验 raw socket 与 UDP 的 symbol owner、responsibility export set、include lattice、platform gate、header helper exact-set 和 fallback lockdown；Npcap 只被普通 file-set 比较覆盖。 | 扩展 | D36S 需要把 Npcap 拉到同一审计等级，防止后续把 helper 或 public ABI 回迁到错误文件。 |
| MoonBit C binding 约束 | `moonbit-c-binding` skill `including-c-sources.md` | `moon` 只编译 package 目录里的 `native-stub` C 文件，不递归子目录；所有 C 文件必须平铺并列入 `moon.pkg`。 | 采纳 | 新增 `stub_npcap_windows_common.c` 必须与 `moon.pkg` 同目录，并同步 catalog 与 checker。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| helper/common 文件 | `stub_npcap_windows_common.c` | native-stub C file | 承载 live handle table、`live_handle_get/alloc/release` 与 MoonBit bytes 转 C string helper，不直接导出 `MOONBIT_FFI_EXPORT`。 |
| session public ABI | `stub_npcap_windows_live.c` | `lockwire_native_npcap_live_adapter_implemented/open_live/close_live` | 文件只保留 adapter implemented、open、close 三个 public ABI，close 通过 common helper release handle。 |
| header contract | `stub_npcap_windows.h` | internal C helper declarations | 只声明 loader wrappers、handle-level wrappers 和 common helper，不声明 public ABI roster symbol 或 `MOONBIT_FFI_EXPORT`。 |
| checker policy | Npcap symbol owner / responsibility matrix | `scripts/check-native-stub-catalog.ps1` | 固定 loader/listing/live/send/filter/capture/common/unsupported 的 owner，common helper no-export，fallback 镜像 public roster。 |
| MoonBit evidence | catalog descriptor + tests | `stub_catalog.mbt`、`native_test.mbt` | 保持 public MoonBit API 不变，仅用 catalog/test 证明 C 文件职责边界可审计。 |

## 风险与开放问题

- 新增 C 文件后 Windows native 链接必须验证，否则 helper 定义迁移可能出现 unresolved external。
- `stub_npcap_windows.h` 仍会声明 loader 和 pcap handle-level wrappers；这些是 internal helper，不是 public FFI ABI。checker 应按 exact helper set 固定，避免误判 header 漂移。
- `stub_npcap_unsupported.c` 继续镜像 public Npcap ABI，但不需要也不应该镜像 Windows-only helper。
- 这次拆分只增强结构证据，不改变 manual allow flag 或 live preflight 行为。

## 实现目标

- `lockwire/driver/native/stub_npcap_windows_common.c`：新增 helper/common 文件，承载 handle table、handle get/alloc/release、MoonBit bytes helper。
- `lockwire/driver/native/stub_npcap_windows_live.c`：删除静态 handle table 与 bytes helper，只保留 public open/close/session ABI。
- `lockwire/driver/native/stub_npcap_windows.h`：补充 `live_handle_alloc/release` helper 声明，并保持无 `MOONBIT_FFI_EXPORT`。
- `lockwire/driver/native/moon.pkg`：把 `stub_npcap_windows_common.c` 加入 `native-stub`。
- `lockwire/driver/native/stub_catalog.mbt`：新增 Npcap common descriptor，同步 declared C file list。
- `lockwire/driver/native/native_test.mbt`：新增 Npcap split responsibility matrix，固定 common helper-only 与 fallback mirror。
- `scripts/check-native-stub-catalog.ps1`：新增 Npcap public symbol owner、responsibility export set、include lattice、platform gate、header helper exact-set、common helper exact-set、fallback mirror 检查。
- `TASKS.md`：归档 D36S，记录 audit、验证命令与 live evidence 边界。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D36S 任务边界与 D1V locked evidence 边界。
- `docs/research/d18s-npcap-live-c-stub-ability-split.md`，访问日期 2026-07-01：D18S 已完成 send/filter/capture C stub 能力族拆分。
- `lockwire/driver/native/stub_npcap_windows_live.c`、`stub_npcap_windows_live_send.c`、`stub_npcap_windows_live_filter.c`、`stub_npcap_windows_live_capture.c`、`stub_npcap_windows_loader.c`、`stub_npcap_windows_listing.c`、`stub_npcap_unsupported.c`、`stub_npcap_windows.h`，访问日期 2026-07-01：当前 Npcap C stub owner 与 helper 分布。
- `lockwire/driver/native/stub_raw_socket_linux_common.c`、`stub_udp_windows_common.c`、`stub_udp_posix_common.c`，访问日期 2026-07-01：已有 helper-only common C 文件先例。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-01：raw socket/UDP 已有 responsibility matrix、platform gate、header helper 与 fallback lockdown 检查模式。
- `moonbit-c-binding` skill `references/including-c-sources.md`，访问日期 2026-07-01：native-stub C 文件必须平铺在 package 目录并列入 `moon.pkg`。
