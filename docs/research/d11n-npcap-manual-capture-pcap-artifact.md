# D11N Npcap Manual Capture Pcap Artifact 研究

## 范围

- 任务：`D11N-NPCAP-MANUAL-CAPTURE-PCAP-ARTIFACT`。
- 运行阶段：Lockwire native driver / Windows Npcap manual capture / classic pcap artifact。
- 证据类别：本地 C ABI surface、本地 MoonBit wrapper、本地 CLI；自动验证只覆盖 no-capture 安全路径。
- 目标：把 D8N 的 manual capture 与 D1N 的 classic pcap writer 串成一个显式允许的 artifact runner，使人工可以按 `npcap-list-ifaces` -> `npcap-capture-pcap --iface NAME --out PATH --allow-capture` 生成可归档 pcap。
- 非目标：不默认打开网卡，不自动运行 live capture，不默认创建文件，不运行 tshark，不证明对端设备、协议栈互操作或认证。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Pcap writer | `NativePcapWriter::open/write_packet/write_packet_at/close` | 已能写 classic pcap header 与 packet record，本地 native wbtest 不需要 live NIC。 | 采纳 | D11N 可复用现有 artifact writer，不新增 C ABI。 |
| Npcap capture | `NativeNpcapLiveAdapter::open/capture_one/close` | D8N 已能在手动给定 interface name 时尝试 open/capture/close。 | 采纳 | D11N 只在显式 `allow_capture` 下复用 capture path。 |
| Manual live report | `NativeNpcapManualLiveSmokeReport` | 记录 open/capture/close 与 `live_capture_evidence`，但不写 artifact。 | 扩展 | 新 report 需要区分 capture evidence 与 pcap artifact evidence。 |
| CLI interface discovery | `npcap-list-ifaces` | 输出可复制 `\Device\NPF_{...}` interface name。 | 采纳 | capture artifact CLI 不猜默认接口。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| artifact report | `NativeNpcapCapturePcapArtifactReport` | `lockwire/driver/native` public API、root facade、CLI | 同时记录 capture、writer、artifact path 和 evidence 边界。 |
| 安全阀 | `manual_capture_allowed : Bool` 与 CLI `--allow-capture` | function optional param / `lockwire/cmd/main` | 防止自动测试或误操作打开网卡并创建文件。 |
| artifact 输出 | `output_path : String` | CLI `--out PATH` | 明确 artifact 位置；缺失时不打开网卡、不写文件。 |
| 验收边界 | `passes_manual_boundary()` | tests / root facade | 自动测试覆盖 no-capture，不依赖真实 NIC 或 tshark。 |

## 风险与开放问题

- `pcap` 文件被写出不等于 `tshark` 解析成功，也不等于协议栈互操作成功。
- 如果 capture timeout 没有帧，runner 不写 artifact，只返回 `captured_frame_bytes=0`。
- 自动验证不得传 `--allow-capture`，否则会把 live NIC 依赖混入本地验证。
- D1V 中的 pcap/tshark、真实收发闭环、Linux raw socket、设备互操作和认证证据仍然缺失。

## 实现目标

- `lockwire/driver/native/native.mbt`：新增 `NativeNpcapCapturePcapArtifactReport`、`native_npcap_capture_pcap_artifact()` 与 manual boundary checker。
- `lockwire/driver/native/native_test.mbt`：覆盖缺 interface、缺 output path、未 `allow_capture` 的 no-capture 路径。
- `lockwire/driver/native/native_wbtest.mbt`：native 下覆盖 no-capture 安全阀不打开 adapter、不写文件。
- `lockwire/Lockwire.mbt`、`Lockwire_test.mbt`：root facade re-export 与 smoke。
- `lockwire/cmd/main/main.mbt`：新增 `npcap-capture-pcap --iface NAME --out PATH --allow-capture` CLI 和输出行。
- `lockwire/README.mbt.md`、`TASKS.md`：记录使用方式、验收和 D1V blocker。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V / D8N / D10N 当前边界。
- `docs/research/d1n-lockwire-native-link-stubs.md`，访问日期 2026-07-01：classic pcap writer 的本地 smoke 边界。
- `docs/research/d8n-npcap-manual-live-smoke.md`，访问日期 2026-07-01：手动 capture report 风格。
- `docs/research/d9n-npcap-interface-list-helper.md`，访问日期 2026-07-01：interface name discovery CLI。
- `lockwire/driver/native/native.mbt`、`lockwire/driver/native/stub_pcap.c`、`lockwire/driver/native/stub_npcap_windows_live.c`，访问日期 2026-07-01：pcap writer、capture 和 close 行为。
