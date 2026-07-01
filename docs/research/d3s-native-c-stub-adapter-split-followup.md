# D3S Native C Stub Adapter 拆分研究

## 范围

- 任务：`D3S-NATIVE-C-STUB-ADAPTER-SPLIT-FOLLOWUP`。
- 运行阶段：native C stub structure refactor。
- 证据类别：本地 `lockwire/driver/native`、`docs/research/d2s-native-c-stub-split-async-style.md`、`docs/research/d3n-npcap-runtime-probe.md`。
- 目标：在 D3N 后把 Npcap Windows C stub 继续拆成 loader/listing 两层，保留 fallback/unsupported 独立文件，为后续 raw adapter/open/send/recv 留出明确落点。
- 非目标：不新增 MoonBit public API，不新增 raw frame send/recv、capture/filter、pcap/tshark、真实设备或认证 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D2S C stub 拆分 | `docs/research/d2s-native-c-stub-split-async-style.md`、`lockwire/driver/native/stub_common.*` | 已把 common、clock、pcap writer、UDP Windows/POSIX 拆开，`moon.pkg` 可维护多文件 `native-stub` 列表。 | 采纳 | D3S 沿用同一能力/platform 文件边界，不改 MoonBit API。 |
| D3N Npcap probe | `lockwire/driver/native/stub_npcap_windows.c` | 单个 Windows 文件同时负责 Npcap DLL load、symbol resolve、`pcap_init`、runtime availability export 和 interface listing export。 | 拆分 | loader/init 与 listing 是不同职责；后续 raw adapter 会复用 loader，但不应混在 listing 文件里。 |
| unsupported stub | `lockwire/driver/native/stub_npcap_unsupported.c` | 非 Windows native 导出同名 symbols 并返回 unsupported。 | 保留 | 保证 native link 不缺符号，同时避免 wasm/fallback 触碰 C FFI。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Windows Npcap loader | `stub_npcap_windows_loader.c` | C-only + `lockwire_native_npcap_runtime_available` | 拥有 `LoadLibrary(wpcap.dll)`、`GetProcAddress`、`pcap_init` 和 function pointers。 |
| Windows Npcap listing | `stub_npcap_windows_listing.c` | `lockwire_native_npcap_list_interfaces_text` | 只消费 loader 暴露的 `findalldevs/freealldevs` helper 并生成 `name<TAB>description\n`。 |
| shared declarations | `stub_npcap_windows.h` | Windows-only C files | 放最小 `pcap_if` ABI、errbuf 常量和 helper declarations，避免复制 pcap ABI。 |
| MoonBit API | 不变 | `ffi_native.mbt`、`native.mbt` | D3S 是结构重排，`.mbti` 不应新增 public API。 |

## 风险与开放问题

- 多 C 文件共享 Npcap function pointers 后，loader 必须继续是唯一 owner；listing 只能通过 helper 调用，不直接持有 `HMODULE` 或 raw function pointers。
- `SetDllDirectoryA(...\\Npcap)` 仍是进程级 DLL 搜索路径修改；本轮保持 D3N 行为，但限制路径拼接长度，避免极端路径溢出。
- raw adapter/open/send/recv 仍未实现；后续应新增独立 `stub_npcap_windows_raw.c` 或等价文件，而不是把 live path 加进 listing。

## 实现目标

- 新增 `stub_npcap_windows.h`：Windows-only Npcap minimal ABI 与 loader helper declarations。
- 将 `stub_npcap_windows.c` 拆为 `stub_npcap_windows_loader.c` 和 `stub_npcap_windows_listing.c`。
- 更新 `moon.pkg` `native-stub` 列表。
- 更新 README / `TASKS.md`，记录结构边界和 no public API / no live claim。

## 来源

- `docs/research/d2s-native-c-stub-split-async-style.md`，访问日期 2026-07-01：async-style capability/platform C stub 拆分原则。
- `docs/research/d3n-npcap-runtime-probe.md`，访问日期 2026-07-01：Npcap runtime probe/listing 边界与 no-live 非目标。
- `lockwire/driver/native/stub_npcap_windows.c`、`stub_npcap_unsupported.c`、`moon.pkg`，访问日期 2026-07-01：D3N 后待拆分实现。
