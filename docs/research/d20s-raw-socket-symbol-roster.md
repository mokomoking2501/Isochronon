# D20S Raw Socket Symbol Roster 研究

## 范围

- 任务：`D20S-SPLIT-RAW-SOCKET-C-SYMBOL-ROSTER`
- 范畴：`lockwire/driver/native` C FFI 导出 symbol 可追踪性
- 证据类型：本地代码、MoonBit catalog/test 常量

## 现有实现综述

- `lockwire/driver/native/stub_catalog.mbt` 已新增 `native_stub_raw_socket_symbol_roster()`，集中声明 raw socket 导出入口。
- `lockwire/driver/native/native_test.mbt` 已新增测试，校验 `stub_raw_socket_linux` 模块与 roster 的一致性边界（文件归属+symbol 统一清单）。
- `lockwire/driver/native/stub_raw_socket_linux*.c`（拆分后的文件）与 `stub_raw_socket_unsupported.c` 分别覆盖 Linux 与非 Linux 后备路径，但本任务仅做非行为性可追踪性约束。

## 抽象与接口提案（固化）

固定 roster（不可替代）：

- `lockwire_native_raw_socket_adapter_implemented`
- `lockwire_native_raw_socket_list_interfaces_text`
- `lockwire_native_raw_socket_open`
- `lockwire_native_raw_socket_send_packet`
- `lockwire_native_raw_socket_capture_one`
- `lockwire_native_raw_socket_close`

## 约束

- `native.stub.raw_socket_linux` 模块新增/重命名文件时，必须同步更新：
  1. `native_stub_raw_socket_symbol_roster()`
  2. `native_test` 对 roster 的引用断言
  3. `native_stub_module_catalog` 的 module/c文件映射

## 备注

- 该 roster 作为 `D20S-SPLIT-RAW-SOCKET-C-ABI-MIRROR` 的前置闸门使用，不引入 live NIC 证据；后续真实发送/接收验证仍受 `D1V` 锁定。

