# D15N Npcap BPF filter surface 研究

## 范围

- 任务：为 Lockwire-owned Npcap live adapter 增加 BPF filter surface，并让 manual roundtrip / roundtrip-pcap 接受可选 filter expression。
- 运行阶段：native manual live I/O 能力；自动验证只覆盖 no-live / no-allow 与 invalid-handle。
- 证据类别：本地 / 参考现有实现；不声明实机 capture、pcap/tshark、设备互操作或认证 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Npcap loader/live C stub | `lockwire/driver/native/stub_npcap_windows_loader.c`、`stub_npcap_windows_live.c` | 已动态加载 `pcap_open_live`、`pcap_sendpacket`、`pcap_next_ex`、`pcap_close`、`pcap_geterr`，并用 handle table 暴露 open/send/capture/close。 | 采纳同一能力族扩展 | filter 属于 live adapter 能力，应放入现有 Npcap loader/live 文件，不新增独立未归类 C 文件。 |
| D13N roundtrip | `native_npcap_send_capture_roundtrip` | 发送 synthetic Ethernet frame 后用 exact bytes match 判定 roundtrip，但 capture window 不设置 filter。 | 采纳并扩展可选 filter | 实网背景流量会干扰 capture；filter 可把窗口缩到 `ether proto 0x88b5` 等表达式。 |
| D14N roundtrip pcap | `native_npcap_roundtrip_pcap_artifact` | 只有 exact-match roundtrip 成功后写 classic pcap artifact。 | 采纳并传递 filter | artifact 应保留同一 capture filter boundary，便于实机复现。 |
| unsupported fallback | `stub_npcap_unsupported.c`、`ffi_npcap_fallback.mbt` | 非 Windows/native 或 wasm 路径返回 unsupported / fallback。 | 采纳 | 自动测试不能误入 live adapter。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| C ABI | `lockwire_native_npcap_set_filter(fd, expression, optimize, netmask)` | `stub_npcap_windows_live.c` + dynamic loader wrapper | 保持 Lockwire-owned C stubs，动态加载 `pcap_compile` / `pcap_setfilter` / `pcap_freecode`，不链接外部 libpcap。 |
| MoonBit adapter | `NativeNpcapLiveAdapter::set_filter(expression, optimize?, netmask?)` | `lockwire/driver/native/native.mbt` | 和 `open/send_packet/capture_one/close` 方法对齐，错误通过 `NativeLinkError`。 |
| report 字段 | `filter_expression`、`filter_attempted`、`filter_configured` | D13N/D14N reports + CLI output | filter 配置成功与 live roundtrip/capture 成功分离，避免扩大证据。 |
| CLI | `--filter EXPR` | `npcap-roundtrip-smoke`、`npcap-roundtrip-pcap` | 手动实网验证可使用 `ether proto 0x88b5`，默认仍为空 filter。 |

## 风险与开放问题

- BPF 表达式语法由 Npcap/libpcap 解释，本任务不实现 parser。
- filter 配置成功只证明 adapter 能设置 filter，不证明捕获到目标帧。
- filter 配置失败时，manual roundtrip report 应保留 error 信息并跳过 send/capture，不能把 `send_attempted` 记为 true。
- `ether proto 0x88b5` 适用于当前 synthetic frame EtherType；后续协议帧需要按协议更新 filter。
- Linux raw socket/libpcap filter、pcap/tshark live evidence、设备互操作和认证仍由 D1V 后续 blocker 承接。

## 实现目标

- `lockwire/driver/native/stub_npcap_windows_loader.c/.h`：动态加载并包装 `pcap_compile`、`pcap_setfilter`、`pcap_freecode`。
- `lockwire/driver/native/stub_npcap_windows_live.c`、`stub_npcap_unsupported.c`：暴露 `lockwire_native_npcap_set_filter`。
- `ffi_npcap_native.mbt` / `ffi_npcap_fallback.mbt` / `native.mbt`：新增 FFI、adapter 方法、report 字段和 tests。
- `lockwire/cmd/main/main.mbt`、`lockwire/README.mbt.md`：manual roundtrip 命令增加 `--filter`。
- `TASKS.md`：D15N backfill 与 D1V blocker 更新。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V 剩余 blocker 与 D13N/D14N 当前边界。
- `lockwire/driver/native/stub_npcap_windows_loader.c`，访问日期 2026-07-01：Npcap dynamic loading 与 live symbol wrapper。
- `lockwire/driver/native/stub_npcap_windows_live.c`，访问日期 2026-07-01：handle table、open/send/capture/close C ABI。
- `lockwire/driver/native/native.mbt`，访问日期 2026-07-01：D13N/D14N report/API 和 no-allow manual boundary。
