# D8N Npcap Manual Live Smoke 研究

## 范围

- 任务：`D8N-NPCAP-MANUAL-LIVE-SMOKE-HARNESS`。
- 运行阶段：Lockwire native driver / Windows Npcap manual live validation harness。
- 证据类别：本地 `lockwire/driver/native`、本地 CLI、D7S Npcap live adapter surface、参考资产 MoonECAT/profinet_master/PcapPlusPlus。
- 目标：把 D7S 的 `open_live/capture_one/close_live` ABI surface 包成显式手动 smoke harness，使开发者提供接口名后可以立即尝试真实 Npcap open/capture/close。
- 非目标：默认测试不打开真实 NIC，不发送 frame，不生成 pcap/tshark evidence，不把 timeout/no packet 伪装成实网通过，不解除 D1V blocker。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D7S live adapter surface | `lockwire/driver/native/native.mbt`、`stub_npcap_windows_live.c` | 已有 `NativeNpcapLiveAdapter::open/send_packet/capture_one/close` 与 `NativeNpcapLiveAdapterReport`，但没有一键手动 smoke 入口。 | 采纳并封装 | D8N 应复用已验证 ABI，不再扩大 C surface。 |
| D3N runtime probe | `native_npcap_runtime_probe()` | 可列出接口并报告 runtime availability，`live_capture_evidence=false`。 | 采纳 | 手动 smoke 可以先显示 surface/runtime 状态，但不能替代实网打开证据。 |
| MoonECAT native HAL | `MoonECAT/hal/native/platform_stub.c`、`windows_npcap_ffi.mbt` | live 验证由调用方提供接口名后 open/capture/send。 | 采纳调用模式 | Lockwire 也应要求显式接口名，避免默认测试碰真实 NIC。 |
| PROFINET rawnet | `profinet_master/ffi/rawnet/rawnet_windows.c`、`rawnet.mbt` | receive timeout 返回 empty bytes，非错误；真实 evidence 由外层 runner/日志判断。 | 采纳 | D8N capture timeout 应记录为 opened/no-packet，而不是失败或 live evidence。 |
| PcapPlusPlus live device | `References/pcapplusplus/Pcap++/src/PcapLiveDevice.cpp`、`Pcap++/header/PcapLiveDevice.h` | live device open/close 与 capture/send 分层，调用方决定设备、timeout、过滤器。 | 采纳分层经验 | D8N 只做 harness/report，不把过滤器、send、pcap writer 一次性并入。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 手动 smoke report | `NativeNpcapManualLiveSmokeReport` | `lockwire/driver/native` public API | 明确记录 interface、attempted/opened/captured/closed、last error 与 `live_capture_evidence`。 |
| 默认安全边界 | 空 `interface_name` 返回 skipped report | tests / CLI default | 默认路径不调用 `pcap_open_live`，避免 CI 或普通 `moon test` 依赖真实 NIC。 |
| 手动运行入口 | `native_npcap_manual_live_smoke(interface_name, ...)` | root facade 与 `lockwire/cmd/main` | 提供随时连网卡验证的最短调用链，同时保持 D1V 真证据 blocker。 |
| CLI 输出 | `npcap-live-smoke --iface NAME --timeout-ms N` | `lockwire/cmd/main` | 用户可以先用 `native_npcap_list_interfaces_text()` 或后续命令找接口，再手动传入。 |

## 风险与开放问题

- 没有接口名时必须保持 skipped，不得打开 NIC。
- 打开成功但 timeout 无包只能证明 open/capture/close 路径跑过，不能证明 live capture evidence。
- 捕获到 frame 才能把 `live_capture_evidence=true`；但该结果需要 pcap/tshark 或外部日志补强后才能关闭 D1V。
- 后续仍需要真实 send/recv、pcap artifact、tshark 校验、过滤器、Linux raw socket 和 live zero-copy。

## 实现目标

- `lockwire/driver/native/native.mbt`：新增 `NativeNpcapManualLiveSmokeReport` 与 `native_npcap_manual_live_smoke()`。
- `lockwire/driver/native/native_test.mbt`、`native_wbtest.mbt`：覆盖空 interface skipped、native surface/manual report 边界，不打开真实 NIC。
- `lockwire/Lockwire.mbt`、`Lockwire_test.mbt`：root facade re-export 与 smoke report 覆盖。
- `lockwire/cmd/main/main.mbt`、README：新增 `npcap-live-smoke --iface NAME --timeout-ms N` 手动命令与安全说明。
- `TASKS.md`：D8N 完成后归档，D1V blocker 保留。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V blocker 与 D7S 完成证据。
- `docs/research/d7s-npcap-live-adapter-c-stub-split.md`，访问日期 2026-07-01：D7S surface-only 边界。
- `lockwire/driver/native/native.mbt`、`stub_npcap_windows_live.c`、`ffi_npcap_*`，访问日期 2026-07-01：当前 Npcap live adapter ABI。
- `MoonECAT/hal/native/platform_stub.c`、`MoonECAT/hal/native/windows_npcap_ffi.mbt`，访问日期 2026-07-01：显式接口名 live open/capture/send 参考。
- `profinet_master/ffi/rawnet/rawnet_windows.c`、`profinet_master/ffi/rawnet/rawnet.mbt`，访问日期 2026-07-01：receive timeout 与 handle lifecycle 参考。
- `References/pcapplusplus`，URL `https://github.com/seladb/PcapPlusPlus`，commit/tag `fdbf506990d605c2fc25f719b950c520ac12eb2a`，访问日期 2026-07-01：已检查 `Pcap++/src/PcapLiveDevice.cpp`、`Pcap++/header/PcapLiveDevice.h` 的 live device open/capture/close 分层。
