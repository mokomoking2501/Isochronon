# D17N Npcap capture filter surface 研究

## 范围

- 任务：把 D15N 的 BPF filter surface 扩展到 capture-only 手动入口。
- 运行阶段：native manual capture I/O 能力；自动验证只覆盖 no-live / no-allow 与 invalid-handle。
- 证据类别：本地 / 参考现有实现；不声明实机 capture、pcap/tshark、设备互操作或认证 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D15N filter surface | `NativeNpcapLiveAdapter::set_filter`、`native_npcap_send_capture_roundtrip` | roundtrip / roundtrip-pcap 可在 open 后、send/capture 前设置 BPF filter，并独立记录 `filter_attempted` / `filter_configured`。 | 采纳 | capture-only 入口应复用同一 adapter method 和 report 语义，不新增 C ABI。 |
| D8N manual live smoke | `native_npcap_manual_live_smoke` | 提供 open/capture/close 手动入口，缺 iface 时不打开 adapter，但没有 filter 字段。 | 扩展 | 实机快速抓一帧同样需要按 EtherType 或协议表达式过滤背景流量。 |
| D11N capture pcap artifact | `native_npcap_capture_pcap_artifact` | 显式 `--allow-capture` 后捕获一帧并写 classic pcap，缺 iface/out/allow 时不打开 adapter。 | 扩展 | 手动 pcap artifact 是后续 tshark/外部工具入口，应能限定 capture window。 |
| D12N capture FramePool | `native_npcap_capture_frame_pool` | 显式 `--allow-capture` 后捕获一帧并写入本地 FramePool copied slot。 | 扩展 | FramePool capture 也应使用同一过滤入口，避免实网背景帧污染本地 slot evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Capture filter | `filter_expression? : String = ""` | `native_npcap_manual_live_smoke`、`native_npcap_capture_pcap_artifact`、`native_npcap_capture_frame_pool` | 保持旧调用兼容；非空 filter 只在 open 成功后尝试配置。 |
| Report 字段 | `filter_expression`、`filter_attempted`、`filter_configured` | 三条 capture-only reports | 与 D15N roundtrip reports 一致，避免把 filter 成功误当 capture 成功。 |
| CLI | `[--filter EXPR]` | `npcap-live-smoke`、`npcap-capture-pcap`、`npcap-capture-frame-pool` | 手动连网卡验证时可用 `ether proto 0x88b5`、`ether proto 0x8892` 等表达式。 |
| Failure behavior | filter 失败则 close adapter 并跳过 capture | report + boundary checks | 避免在用户指定过滤失败时捕获背景流量并产生误导 evidence。 |

## 风险与开放问题

- BPF 表达式语法仍由 Npcap/libpcap 解释，本任务不实现 parser。
- filter 配置成功只证明 adapter 可设置 filter，不证明捕获到目标帧。
- filter 配置失败应保留错误码/消息、`capture_attempted=false`，并且仍尝试 close adapter。
- live NIC、pcap/tshark、设备互操作、Linux raw socket、DMA/AF_XDP 和认证 evidence 仍由 D1V/D2V blocker 承接。

## 实现目标

- `lockwire/driver/native/native.mbt`：三条 capture-only report/API 增加 filter fields 和 open 后 filter 配置逻辑。
- `lockwire/driver/native/native_test.mbt`、`Lockwire_test.mbt`：覆盖 no-allow/no-interface filter 不尝试和 report boundary。
- `lockwire/cmd/main/main.mbt`：三条 capture-only CLI 增加 `--filter` parser、help 与输出字段。
- `lockwire/README.mbt.md`：记录 capture-only `--filter` 手动用法和非 live evidence 边界。
- `TASKS.md`：D17N backfill。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V blocker、D8N/D11N/D12N/D15N/D16N 当前边界。
- `lockwire/driver/native/native.mbt`，访问日期 2026-07-01：capture-only reports/API 与 D15N roundtrip filter 语义。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：capture-only CLI parser/help/output 当前缺少 `--filter`。
- `lockwire/README.mbt.md`，访问日期 2026-07-01：manual Npcap workflow 与 live evidence 边界说明。
