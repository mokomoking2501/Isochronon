# D16N Npcap frame template surface 研究

## 范围

- 任务：把 manual Npcap send / roundtrip 的固定 synthetic Ethernet frame 抽成可参数化 frame template。
- 运行阶段：native manual live I/O 的输入帧准备层；自动验证只覆盖 no-live / no-allow 和纯 builder。
- 证据类别：本地 / 参考现有实现；不声明实机 send/capture、pcap/tshark、设备互操作或认证 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D10N send smoke | `native_npcap_manual_send_smoke` | 使用固定 `native_npcap_default_send_smoke_frame()`，只记录 `frame_len` / `frame_digest`，`--allow-send` 缺失时不打开 adapter。 | 采纳 safety boundary，扩展 frame 输入 | 安全阀和 report 语义已经稳定，适合只替换帧来源。 |
| D13N/D14N roundtrip | `native_npcap_send_capture_roundtrip`、`native_npcap_roundtrip_pcap_artifact` | 发送固定 synthetic frame，并用 exact bytes match 判定 capture/pcap evidence。 | 采纳 exact-match 语义 | frame template 不能削弱 exact bytes match；发送什么就匹配什么。 |
| D15N filter surface | CLI `--filter EXPR` | 手动实网路径可用 BPF filter 降低背景流量干扰，默认不设置 filter。 | 采纳并配合 EtherType 参数 | EtherType 可变后，filter example 也需要能随帧模板调整。 |
| pcapng synthetic frame | `lockwire/trace/pcapng.mbt` `synthetic_ethernet_frame` | 用 Array[Byte] 构造 Ethernet header + payload，再 `Bytes::from_array`。 | 采纳构造方式 | 可复用本仓库已有 Bytes construction 风格。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Frame builder | `native_npcap_make_ethernet_smoke_frame(ethertype?, dst_mac?, src_mac?, payload?)` | `lockwire/driver/native/native.mbt` | 纯 MoonBit builder，native/wasm 都可测试；默认值保持既有 60-byte smoke frame。 |
| Manual API | `frame? : Bytes = b""` optional | send / roundtrip / roundtrip-pcap functions | 旧调用不变；非空 frame 覆盖默认 smoke frame。 |
| CLI | `--ethertype HEX`、`--dst-mac HEX`、`--src-mac HEX`、`--payload-hex HEX` | `npcap-send-smoke`、`npcap-roundtrip-smoke`、`npcap-roundtrip-pcap` | 手动实机验证可以切换 synthetic EtherType、MAC 和 payload，不耦合 EtherCAT/PROFINET 协议栈。 |
| Report | 继续使用 `frame_len` / `frame_digest` | 现有 reports | 避免扩大 public report surface；digest 已足够区分 template。 |

## 风险与开放问题

- 本任务不生成协议正确的 EtherCAT/PROFINET/CANopen payload，只提供 raw Ethernet smoke frame template。
- `--payload-hex` 只接受偶数长度 hex；payload 过短时 builder 补零到最小 Ethernet frame 长度。
- 自定义 MAC / EtherType 只能帮助人工验证底层 send/capture path，不证明对端设备接受、协议栈状态机通过或认证合规。
- live NIC、pcap/tshark、设备互操作、Linux raw socket、DMA/AF_XDP 和认证 evidence 仍由 D1V/D2V blocker 承接。

## 实现目标

- `lockwire/driver/native/native.mbt`：新增 frame builder，manual send/roundtrip/roundtrip-pcap 接受 optional frame。
- `lockwire/driver/native/native_test.mbt`、`native_wbtest.mbt`：覆盖默认兼容、自定义 EtherType/MAC/payload、no-allow 不 open/send。
- `lockwire/cmd/main/main.mbt`：解析 frame template CLI 参数并传入 manual send/roundtrip。
- `lockwire/README.mbt.md`：记录 `--ethertype` / `--payload-hex` 用法和非 live evidence 边界。
- `TASKS.md`：D16N backfill。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V blocker 与 D10N-D15N 当前边界。
- `lockwire/driver/native/native.mbt`，访问日期 2026-07-01：固定 `native_npcap_default_send_smoke_frame()`、manual send/roundtrip report。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：当前 CLI parser、help text 与 no-allow output。
- `lockwire/trace/pcapng.mbt`，访问日期 2026-07-01：Array[Byte] -> `Bytes::from_array` 的 synthetic Ethernet frame 构造方式。
