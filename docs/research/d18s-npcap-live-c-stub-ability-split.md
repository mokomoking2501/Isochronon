# D18S Npcap Live C Stub 能力族拆分研究

## 范围
- 来源文档：`TASKS.md` Lockwire Local Hardening Backlog；用户要求“c stub 拆分多加个任务”。
- 阶段：Lockwire native driver C stub 结构硬化。
- 所需证据：`stub_npcap_windows_live.c` 当前 open/close、send、capture、filter 责任边界；`moon.pkg` native-stub 清单；`native_stub_module_catalog()` 与 catalog 检查脚本。

## 现有实现综述
- D5S/D6S/D7S 已把 Lockwire-owned C stub 与 MoonBit FFI shim 放入可审计 catalog。
- 当前 Npcap loader/listing/live/unsupported 已拆成独立 C 文件，但 `stub_npcap_windows_live.c` 仍同时承载 session、filter、send、capture 等 live adapter 能力。

## 抽象与接口提案
- 保持现有 MoonBit public API、CLI 与 C ABI 函数名不变。
- 将 C 文件或内部模块按 capability 拆分为 session/open-close、filter、send、capture 等边界，并让 catalog 能分别描述 target gate、fallback behavior 与 live boundary。
- 拆分后仍只证明本地 ABI 与手动入口结构；不新增 live NIC、pcap/tshark、Linux raw socket、DMA/AF_XDP 或设备互操作声明。

## 开放问题
- 需要先审查 `stub_npcap_windows_live.c` 的 helper 共享方式，避免拆分后重复 loader/handle/error glue。
- 需要确认 `moon.pkg` native-stub 文件顺序是否影响链接或符号解析。
