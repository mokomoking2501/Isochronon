# D32S Native UDP C Stub 能力族拆分研究

## 范围

- 任务：参考 async-style 能力族，把 UDP 平台 C stub 从按平台聚合拆成更细的可审计边界。
- 运行阶段：Lockwire native driver C stub 结构硬化。
- 证据类别：本地源码 / catalog / native-stub 清单 / 脚本检查；不新增实机 evidence。
- 当前状态：已实现并回填；本轮只证明 C stub 能力边界、catalog、脚本和测试可审计，不新增 live NIC evidence。

## 现有实现综述

| 面 | 当前文件 | 现状 | 初步判断 |
| --- | --- | --- | --- |
| Windows UDP C stub | `lockwire/driver/native/stub_udp_windows.c` | 同一文件承载 Winsock loader、handle table、open/bind、send、receive、close 和错误映射。 | 可继续拆成 loader/common、adapter/open-close、send、receive/timeout 等能力族。 |
| POSIX UDP C stub | `lockwire/driver/native/stub_udp_posix.c` | 同一文件承载 socket lifecycle、broadcast option、sendto/recvfrom、timeout 和 close。 | 可与 Windows 路径形成对称职责矩阵，避免后续 socket 能力继续堆入平台单体文件。 |
| MoonBit FFI shim | `ffi_udp_native.mbt`、`ffi_udp_fallback.mbt` | 已经按 UDP 能力族与 fallback 成对存在。 | 保持 public API 与 fallback 语义，优先只拆 C 文件和 catalog。 |
| Catalog / 检查脚本 | `stub_catalog.mbt`、`scripts/check-native-stub-catalog.ps1` | 已覆盖 C 文件清单、raw socket symbol roster、include lattice 和 fallback 边界。 | 需要新增 UDP symbol ownership 与 include/platform gate 检查。 |

## 抽象与接口提案

| 能力族 | 候选边界 | 说明 |
| --- | --- | --- |
| loader/common | `stub_udp_windows_loader.c` / `stub_udp_common.h` 或平台局部 header | Windows 侧 Winsock 动态加载和共享 handle/helper；POSIX 侧可共享最小 helper 声明。 |
| adapter/open-close | `stub_udp_windows_adapter.c`、`stub_udp_posix_adapter.c` | 承载 `lockwire_native_udp_open`、`lockwire_native_udp_close` 与 socket lifecycle。 |
| send | `stub_udp_windows_send.c`、`stub_udp_posix_send.c` | 承载 `lockwire_native_udp_send_to`，避免 send path 和 receive path 互相污染。 |
| receive/timeout | `stub_udp_windows_recv.c`、`stub_udp_posix_recv.c` | 承载 `lockwire_native_udp_recv_from` 与 timeout 相关实现。 |
| catalog/roster | `native_stub_module_catalog()`、`native_test.mbt`、`check-native-stub-catalog.ps1` | 固化 symbol->file 矩阵、include lattice、fallback parity 和 `moon.pkg` native-stub 清单一致性。 |

## 实现结果

- Windows UDP 从 `stub_udp_windows.c` 拆为 `stub_udp_windows_common.c`、`stub_udp_windows_adapter.c`、`stub_udp_windows_send.c`、`stub_udp_windows_recv.c` 和 `stub_udp_windows.h`；common 只承载 Winsock dynamic loader、handle table 和 sockaddr helper，adapter 承载 `open`/`bound_port`/`close`，send/receive 分离。
- POSIX UDP 从 `stub_udp_posix.c` 拆为 `stub_udp_posix_common.c`、`stub_udp_posix_adapter.c`、`stub_udp_posix_send.c`、`stub_udp_posix_recv.c` 和 `stub_udp_posix.h`；unsupported fallback 独立为 `stub_udp_unsupported.c`，只镜像 `lockwire_native_udp_*` ABI 并返回 unsupported sentinel。
- `moon.pkg`、`native_stub_declared_c_files()` 和 `native_stub_module_catalog()` 同步为 26 个 C stub 文件、21 个 catalog module；新增 `native_stub_udp_symbol_roster()`。
- `scripts/check-native-stub-catalog.ps1` 新增 UDP symbol ownership、Windows/POSIX/fallback ABI mirror、include lattice、platform gate、header helper exact-set 与 fallback lockdown 检查。
- `native_test.mbt` 和 root facade test 同步 catalog 计数与 UDP 职责矩阵；MoonBit UDP public API 与 CLI 未改变。

## 实现目标

- UDP loopback 行为和现有 MoonBit public API 保持兼容。
- Windows native 与 POSIX/Linux native 的导出符号保持同名、同语义、同 fallback 口径。
- `moon.pkg` `native-stub` 清单、`native_stub_module_catalog()` 和脚本检查同步更新。
- 新增测试覆盖 UDP 拆分职责矩阵，防止未来回退到单体文件。

## 验证记录

- `powershell -ExecutionPolicy Bypass -File scripts\check-native-stub-catalog.ps1`：通过，输出 26 个 C files、7 个 native FFI files、7 个 fallback FFI files，并确认 raw socket 与 UDP mirror/responsibility/platform/header/fallback 检查通过。
- `moon check lockwire\driver\native --target wasm-gc`：通过。
- `moon test lockwire\driver\native --target wasm-gc`：43 passed。
- `moon test lockwire --target wasm-gc`：18 passed。
- `moon check lockwire --target all`：通过。
- `cmd.exe /d /s /c "call ""C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat"" && moon test lockwire\driver\native --target native && moon test lockwire --target native"`：native 60 passed + root 18 passed，编译输出包含新拆分的 UDP C 文件。

## 非目标与证据边界

- 不打开真实网卡，不发送 raw Ethernet frame。
- 不新增 pcap/tshark、设备互操作、Linux raw socket 权限实跑、DMA/AF_XDP 或认证 evidence。
- 不改变 `lockwire/driver/native` 的 UDP public API、CLI 或上层 run/test plan 语义。

## 验收草案

- `scripts/check-native-stub-catalog.ps1` 能检查 UDP C stub 文件清单、symbol ownership、include lattice、fallback parity 和平台门控。
- `moon check lockwire\driver\native --target all`、`moon test lockwire\driver\native --target wasm-gc`、Windows `vcvars64.bat` native test 通过。
- `moon info lockwire\driver\native` 审计 public API 未非预期变化。
- `moon fmt --check` 与 `git diff --check` 通过。

## 来源

- `lockwire/driver/native/stub_udp_windows.c`，访问日期 2026-07-01：拆分前 Windows Winsock loader、handle table、open/bind、send、receive、close 聚合文件。
- `lockwire/driver/native/stub_udp_posix.c`，访问日期 2026-07-01：拆分前 POSIX lifecycle/send/receive 与 unsupported fallback 聚合文件。
- `docs/research/d18s-npcap-live-c-stub-ability-split.md`，访问日期 2026-07-01：Npcap live C stub 按 session/send/filter/capture 拆分的本地先例。
- `docs/research/d20s-raw-socket-c-stub-split-followup.md`，访问日期 2026-07-01：raw socket symbol roster、include lattice、fallback lockdown 与职责矩阵先例。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-01：本轮扩展的 native-stub catalog/source-level fail-fast 检查入口。
