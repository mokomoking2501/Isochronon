# D10N Npcap Manual Send Smoke 研究

## 范围

- 任务：`D10N-NPCAP-MANUAL-SEND-SMOKE`。
- 运行阶段：Lockwire native driver / Windows Npcap manual live send / 实机验证入口准备。
- 证据类别：本地 C ABI surface、本地 MoonBit wrapper、本地 CLI；自动验证只覆盖 no-send 安全路径。
- 目标：在 D7S 已有 `pcap_sendpacket` ABI 与 D8N/D9N 手动流程上增加显式允许的 send smoke harness，使人工可以按 `npcap-list-ifaces` -> `npcap-send-smoke --iface NAME --allow-send` 验证底层 send path。
- 非目标：不默认发包，不自动运行 live send，不证明对端收到帧，不生成 pcap/tshark evidence，不证明协议栈互操作或认证。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Npcap live C ABI | `lockwire/driver/native/stub_npcap_windows_live.c` | 已有 `lockwire_native_npcap_open_live`、`lockwire_native_npcap_send_packet`、`lockwire_native_npcap_capture_one`、`lockwire_native_npcap_close_live`；send 成功返回 frame length。 | 采纳 | D10N 不需要新增 C stub，只需要把 send path 作为显式手动 harness 暴露。 |
| MoonBit live adapter | `NativeNpcapLiveAdapter::send_packet` | 包装 `ffi_npcap_send_packet`，失败时抛 `NativeLinkError::SystemError("npcap_send_packet", ...)`。 | 采纳 | 可复用 D7S public wrapper，保持 C ABI surface 不扩张。 |
| Manual capture smoke | `native_npcap_manual_live_smoke()` | 无 interface name 时不打开；给出 interface name 时 open/capture/close。 | 扩展 | D10N 采用同样的 report 风格，但再增加 `manual_send_allowed` 安全阀。 |
| Interface listing CLI | `npcap-list-ifaces` | 输出可复制 `\Device\NPF_{...}` interface name。 | 采纳 | D10N 的 `--iface NAME` 来源应来自 D9N，不猜默认网卡。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 手动 send report | `NativeNpcapManualSendSmokeReport` | `lockwire/driver/native` public API、root facade、CLI | 区分 runtime/surface、manual gate、open/send/close 状态和 live send evidence。 |
| 安全阀 | `manual_send_allowed : Bool` 与 CLI `--allow-send` | function optional param / `lockwire/cmd/main` | 防止自动测试或误操作注入网络帧；只有显式允许才发包。 |
| synthetic frame | package-local deterministic Ethernet frame | `native_npcap_manual_send_smoke()` | 只证明 send path 能把一帧交给 Npcap；不绑定 EtherCAT/PROFINET/CANopen 等协议语义。 |
| 验收边界 | `passes_manual_boundary()` | tests / root facade | 自动测试覆盖 no-send、fallback、root re-export，不需要真实 NIC 或 pcap/tshark。 |

## 风险与开放问题

- 真实 `--allow-send` 会向选定 NIC 注入一帧 synthetic Ethernet frame，必须由人工显式触发。
- `pcap_sendpacket` 成功只证明驱动接受该帧，不证明线缆、交换机、对端或协议栈收到。
- 自动 CI/本地测试不得运行 `--allow-send`，否则会把 live network 依赖混入本地验证。
- D1V 中的 raw frame send/recv、pcap/tshark、设备互操作和认证证据仍然缺失。

## 实现目标

- `lockwire/driver/native/native.mbt`：新增 `NativeNpcapManualSendSmokeReport`、`native_npcap_manual_send_smoke()`、manual boundary checker 和 deterministic smoke frame。
- `lockwire/driver/native/native_test.mbt`：覆盖空 interface、未 `allow_send` 的 no-send 路径。
- `lockwire/driver/native/native_wbtest.mbt`：native 下覆盖 no-send 安全阀不打开 adapter。
- `lockwire/Lockwire.mbt`、`Lockwire_test.mbt`：root facade re-export 与 smoke。
- `lockwire/cmd/main/main.mbt`：新增 `npcap-send-smoke --iface NAME --allow-send` CLI 和输出行。
- `lockwire/README.mbt.md`、`TASKS.md`：记录使用方式、验收和 D1V blocker。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V / D8N / D9N 当前边界。
- `docs/research/d7s-npcap-live-adapter-c-stub-split.md`，访问日期 2026-07-01：Npcap open/send/capture/close ABI surface。
- `docs/research/d8n-npcap-manual-live-smoke.md`，访问日期 2026-07-01：手动 live smoke report 风格与 no-interface 边界。
- `docs/research/d9n-npcap-interface-list-helper.md`，访问日期 2026-07-01：interface name discovery CLI。
- `lockwire/driver/native/stub_npcap_windows_live.c`，访问日期 2026-07-01：`pcap_sendpacket` wrapper 与 handle lifecycle。
- `lockwire/driver/native/native.mbt`、`lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：当前 native wrapper 和 CLI surface。
