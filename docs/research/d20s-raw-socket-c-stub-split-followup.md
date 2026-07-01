# D20S Raw Socket C Stub Split Follow-up

## 范围

- 任务：`D20S-RAW-SOCKET-C-STUB-SPLIT-FOLLOWUP`。
- 目标：在 Linux raw socket 能力上继续按职责拆分并冻结边界，防止后续改动回退到“单体文件+隐式符号暴露”。
- 依赖：`D19L-LINUX-RAW-SOCKET-SURFACE`、`D20S-SPLIT-RAW-SOCKET-C-SYMBOL-ROSTER`、`scripts/check-native-stub-catalog.ps1`。

## 当前状况

- `stub_raw_socket_linux_common.c`、`stub_raw_socket_linux_adapter.c`、`stub_raw_socket_linux_send.c`、`stub_raw_socket_linux_capture.c`、`stub_raw_socket_linux_list.c` 已完成第一次拆分。
- `native_stub_raw_socket_symbol_roster()` 与 `native_test` 已覆盖 raw-socket ABI 符号清单一致性。

## 拆分边界约束

- `stub_raw_socket_linux_common.c` 只提供 handle/helper/helper macro，不承载 `lockwire_native_raw_socket_*` 导出。
- `stub_raw_socket_linux_adapter.c` 仅承载 adapter/open/close 形状与资源生命周期。
- `stub_raw_socket_linux_send.c` 仅承载发送入口（含 `send` 报文组装层边界）。
- `stub_raw_socket_linux_capture.c` 仅承载 capture 一次/超时/关闭路径。
- `stub_raw_socket_linux_list.c` 仅承载 interface listing 路径。
- `stub_raw_socket_unsupported.c` 仅承载非 Linux unsupported 符号。

## 需补证据

- `native_stub_module_catalog()` 与 `moon.pkg` 的 `native-stub` 列表继续保持一致（无重复、无漏配）。
- `scripts/check-native-stub-catalog.ps1` 保留并加强检查：
  - raw socket roster 与 Linux/unsupported 导出完全一致；
  - common 文件不导出 raw socket ABI symbol。
- `scripts/check-native-stub-catalog.ps1` 固化 symbol ownership matrix：
  - `adapter_implemented`、`open`、`close` 只归属 `stub_raw_socket_linux_adapter.c`；
  - `list_interfaces_text` 只归属 `stub_raw_socket_linux_list.c`；
  - `send_packet` 只归属 `stub_raw_socket_linux_send.c`；
  - `capture_one` 只归属 `stub_raw_socket_linux_capture.c`；
  - 每个 roster symbol 必须存在 owner，Linux 实现 owner 必须且只能有一个；
  - `stub_raw_socket_linux_common.c` 不能直接导出 `lockwire_native_raw_socket_*` ABI。
- `lockwire/driver/native/native_test.mbt` 以 `raw_socket_symbol_owner_expectations()` 固定同一 symbol->file 矩阵，作为 MoonBit 侧结构断言；若拆分文件或 symbol 归属变化，测试和脚本必须同步更新。
- `scripts/check-native-stub-catalog.ps1` 再补一层 include lattice 检查：
  - `stub_raw_socket_linux_{adapter,send,capture,list,common}.c` 必须包含 `stub_raw_socket_linux.h`；
  - `stub_raw_socket_unsupported.c` 仅允许 `stub_common.h` 作为共享声明输入（不允许包含 `stub_raw_socket_linux.h`）；
  - `stub_raw_socket_linux.h` 本身必须包含 `stub_common.h`，作为 ABI/契约层声明入口。
- `scripts/check-native-stub-catalog.ps1` 补 header guard / helper exact-set 检查：
  - 任一 raw socket C 文件不得 `#include` 另一个 `.c` 文件；
  - `stub_raw_socket_linux.h` 必须保留 `LOCKWIRE_NATIVE_STUB_RAW_SOCKET_LINUX_H` include guard；
  - `stub_raw_socket_linux.h` 必须集中声明 `LOCKWIRE_MAX_RAW_SOCKET_HANDLES` 与 `LOCKWIRE_RAW_SOCKET_MAX_FRAME_SIZE`；
  - `stub_raw_socket_linux.h` 只能声明 helper symbol：`handle_get`、`handle_alloc`、`copy_interface_name`、`set_errno_error`、`handle_release`；
  - `stub_raw_socket_linux_common.c` 必须且只能定义同一组 helper symbol；
  - `stub_raw_socket_linux.h` 不得声明 roster 中的 public FFI ABI symbol，也不得出现 `MOONBIT_FFI_EXPORT`。
- `scripts/check-native-stub-catalog.ps1` 补平台门控检查：
  - Linux 实现文件必须使用 `#if defined(__linux__)`；
  - `stub_raw_socket_unsupported.c` 必须使用 `#if !defined(__linux__)`；
  - `MOONBIT_FFI_EXPORT` 不得出现在平台门控之前；
  - common 文件不要求导出 ABI symbol，但仍必须被 Linux 平台门控包住。
- `D20S-RAW-SOCKET-C-STUB-SPLIT-FALLBACK-LOCKDOWN` 补 fallback 专属收口：
  - `stub_raw_socket_unsupported.c` 只允许包含 `stub_common.h`，不得包含 `stub_raw_socket_linux.h` 或任一 Linux 拆分 `.c` 文件；
  - fallback 文件不得出现 `<linux/...>`、`<sys/socket.h>`、`AF_PACKET`、`SOCK_RAW`、`sockaddr_ll`、`socket()`、`bind()`、`send()`、`recv()`、`poll()`、`close()` 等 Linux/raw socket 实现词汇；
  - fallback 文件只保留 roster 中的 public ABI 符号镜像，每个 ABI 入口只调用统一 `raw_socket_unsupported_error()`；
  - `lockwire_native_set_error()` 只允许在 fallback helper 中直接调用一次，错误码固定为 `LOCKWIRE_RAW_SOCKET_UNSUPPORTED_ERROR (-90)`；
  - `native_test.mbt` 补 catalog 侧断言，要求 `stub_raw_socket_unsupported.c`、`ffi_raw_socket_native.mbt`、`ffi_raw_socket_fallback.mbt` 与 `StubFallbackMoonBitAndNativeUnsupported` 同步存在。
- `D20S-RAW-SOCKET-C-STUB-SPLIT-ASSURANCE`：新增职责矩阵双保险，要求 include 越界/重复导出/符号漂移均 fail-fast 可见：
  - `scripts/check-native-stub-catalog.ps1` 用 exact export set 检查每个 raw socket C 文件：`common` 无导出，`adapter` 只导出 adapter/open/close，`list` 只导出 interface listing，`send` 只导出 send，`capture` 只导出 capture，`unsupported` 精确镜像 roster；
  - `native_test.mbt` 用 `raw_socket_split_responsibilities()` 记录同一职责矩阵，要求 catalog 中每个 raw socket C 文件都有职责条目，Linux 实现导出总数等于 roster，fallback mirror 和 helper-only 各只有一个；
  - 脚本继续承担源码级 include 越界、平台门控、重复导出、fallback Linux 依赖词汇检查；MoonBit 测试承担 catalog/结构级漂移检查。
- 若文件结构再次变更，同步更新：
  - `lockwire/driver/native/stub_catalog.mbt`
  - `docs/research/d20s-raw-socket-symbol-roster.md`
  - `lockwire/driver/native/native_test.mbt`

## 验收

- 保持 MoonBit public API 不变；
- C symbol 迁移不引入新导出名称；
- `check-native-stub-catalog.ps1`、`native_test` 对应断言通过；
- `TASKS.md` 回填完成后转入 `Done`。

## 闭环状态

- `D20S-RAW-SOCKET-C-STUB-SPLIT-FOLLOWUP` 已拆成并完成 include lattice、platform gate、symbol ownership、header guard、fallback lockdown、assurance matrix 等子任务。
- 当前闭环只证明 C stub 拆分、catalog、FFI file list、roster、ownership、fallback 与 helper/header 边界可审计；不证明 live NIC、pcap/tshark、Linux raw socket 权限实跑或设备互操作。
- 后续若继续补实机底层能力，应从 `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 或新的显式 live/manual task 进入，不把 D20S closeout 当作实机 evidence。
