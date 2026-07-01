# D36S Npcap C Stub Session/Common 拆分研究

## 范围

- 来源文档：`TASKS.md`、`docs/research/d18s-npcap-live-c-stub-ability-split.md`。
- 阶段：Lockwire native driver / C stub 结构硬化。
- 所需证据：本地源码、`moon.pkg` native-stub 清单、`stub_catalog.mbt`、`scripts/check-native-stub-catalog.ps1`、MoonBit native package tests。

## 现有实现综述

- D18S 已经把 Npcap live send/filter/capture 从 `stub_npcap_windows_live.c` 拆成独立能力文件。
- 当前剩余风险是 session/open-close 文件仍同时承载 handle table、handle helper、MoonBit bytes 到 C string helper 与 public ABI 导出。
- 本任务只做 C stub 职责边界硬化，不新增 live NIC、pcap/tshark、Linux raw socket 权限实跑或设备互操作 evidence。

## 抽象与接口提案

- 将 Npcap live public ABI 与 shared helper 分层：`stub_npcap_windows_live.c` 保留 `live_adapter_implemented/open_live/close_live`，common/helper 文件承载 handle table 和字符串转换 helper。
- 在 `stub_npcap_windows.h` 中只声明 helper contract，不让 header 成为 public ABI roster 的事实来源。
- 在 `scripts/check-native-stub-catalog.ps1` 中固定 Npcap public symbol owner、common/helper no-export、include lattice、platform gate 与 unsupported fallback mirror。
- `native_test.mbt` 保留 catalog 结构断言，确保 `moon.pkg`、catalog 与脚本规则同步漂移。

## 开放问题

- common/helper 文件是否命名为 `stub_npcap_windows_common.c`，还是拆成 `session_common`，实现前需要根据现有 catalog 命名风格裁决。
- handle table 的 allocate/release helper 是否只供 live open/close 使用，还是也供 send/filter/capture 间接使用；实现时应避免复制状态数组。
