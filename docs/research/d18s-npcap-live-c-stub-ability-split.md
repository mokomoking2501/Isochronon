# D18S Npcap Live C Stub 能力族拆分研究

## 范围
- 任务：继续按 async-style 能力族拆分 Npcap live C stub。
- 运行阶段：Lockwire native driver C stub 结构硬化。
- 证据类别：本地源码 / catalog / native-stub 清单；不新增实机 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Npcap live C stub | `lockwire/driver/native/stub_npcap_windows_live.c` | 同一文件同时承载 live handle table、MoonBit bytes 到 C string helper、`open_live`、`send_packet`、`set_filter`、`capture_one`、`close_live`。 | 拆分 | session/open-close、send、filter、capture 已经是独立能力族，继续堆在一个 C 文件会削弱 catalog 的审计粒度。 |
| Npcap loader | `lockwire/driver/native/stub_npcap_windows_loader.c` | 动态加载 `pcap_open_live`、`pcap_sendpacket`、`pcap_next_ex`、`pcap_compile`、`pcap_setfilter` 等函数，并提供 handle-level wrapper。 | 保持 | loader 已经是清晰的动态符号边界，本任务不改 DLL loading 或 C ABI。 |
| Catalog | `lockwire/driver/native/stub_catalog.mbt`、`scripts/check-native-stub-catalog.ps1` | catalog 每个 descriptor 当前只列一个 C 文件，脚本比较 `moon.pkg` native-stub 清单与 catalog `c_files`。 | 扩展 | 新增拆分文件后必须进入 `moon.pkg` 与 catalog，才能被脚本和测试审计。 |
| MoonBit FFI | `ffi_npcap_native.mbt`、`ffi_npcap_fallback.mbt`、`native.mbt` | MoonBit public API 已以 `NativeNpcapLiveAdapter::open/send_packet/set_filter/capture_one/close` 表达，fallback 已覆盖非 native/unsupported。 | 保持 | D18S 只拆 C 文件，不改变 MoonBit API、CLI 或 `.mbti` 语义。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| session/open-close | 保留 `stub_npcap_windows_live.c` | `lockwire_native_npcap_live_adapter_implemented/open_live/close_live` 与 handle table/helper | 保持现有文件名作为 live session 主文件，减少链接风险。 |
| send | 新增 `stub_npcap_windows_live_send.c` | `lockwire_native_npcap_send_packet` | send 是显式手动能力，拆出后 catalog 能单独审计。 |
| filter | 新增 `stub_npcap_windows_live_filter.c` | `lockwire_native_npcap_set_filter` | D15N/D17N 已让 filter 成为独立验证面，应有独立 C 文件边界。 |
| capture | 新增 `stub_npcap_windows_live_capture.c` | `lockwire_native_npcap_capture_one` | capture 是实机验证前的核心入口，拆出后与 send/filter 对称。 |
| 共享 helper | `stub_npcap_windows.h` 内部声明 | live session/send/filter/capture C 文件 | 共享 handle 校验、frame/filter 常量与 bytes-to-string helper，避免复制。 |
| catalog | 4 个 `StubLiveAdapterSurfaceOnly` descriptor | `native_stub_module_catalog()`、tests、脚本 | 不改变 public API，只把 live adapter surface count 从 1 扩为 4 个能力族。 |

## 开放问题
- native-stub 文件顺序不应改变导出函数语义；仍需用 Windows native 编译验证链接。
- 拆分后每个能力文件仍属于 live-adapter surface，不等于自动打开真实 NIC 或证明 live capture/send 成功。

## 实现目标

- `lockwire/driver/native/stub_npcap_windows_live.c`：收敛为 session/open-close 与共享 helper。
- `lockwire/driver/native/stub_npcap_windows_live_send.c`：承载 `lockwire_native_npcap_send_packet`。
- `lockwire/driver/native/stub_npcap_windows_live_filter.c`：承载 `lockwire_native_npcap_set_filter`。
- `lockwire/driver/native/stub_npcap_windows_live_capture.c`：承载 `lockwire_native_npcap_capture_one`。
- `lockwire/driver/native/moon.pkg`、`stub_catalog.mbt`、`native_test.mbt`：同步 native-stub 清单、descriptor、计数和能力边界测试。
- `lockwire/README.mbt.md`、`TASKS.md`：记录拆分结果和非 live evidence 边界。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D18S 任务边界与 D1V locked evidence 边界。
- `lockwire/driver/native/stub_npcap_windows_live.c`，访问日期 2026-07-01：当前混合 session/open-close/send/filter/capture 的实现。
- `lockwire/driver/native/stub_npcap_windows_loader.c`，访问日期 2026-07-01：Npcap dynamic symbol loading 与 handle-level wrapper。
- `lockwire/driver/native/stub_catalog.mbt`，访问日期 2026-07-01：native-stub catalog descriptor/report 结构。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-01：`moon.pkg` 与 catalog C 文件清单一致性检查。
