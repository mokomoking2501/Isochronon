# D12N Npcap FramePool Capture Smoke 研究

## 范围

- 任务：`D12N-NPCAP-FRAME-POOL-CAPTURE-SMOKE`。
- 运行阶段：Lockwire native driver / Windows Npcap manual capture / Lockwire FramePool slot lifecycle。
- 证据类别：本地 C ABI surface、本地 MoonBit wrapper、本地 CLI；自动验证只覆盖 no-capture 安全路径。
- 目标：把 D8N 的 manual capture 与 D4Z 的 FramePool slot lifecycle 串成一个显式允许的手动 smoke，使人工可以按 `npcap-list-ifaces` -> `npcap-capture-frame-pool --iface NAME --allow-capture` 验证捕获帧进入 Lockwire FramePool slot 并可读回。
- 非目标：不默认打开网卡，不自动运行 live capture，不声称 DMA/AF_XDP/true zero-copy，不运行 pcap/tshark，不证明对端设备、协议栈互操作或认证。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| FramePool local smoke | `NativeFramePool::create/acquire_rx/write/mark_received/read_into/release/destroy` | D4Z 已证明 Lockwire-owned C stub 能管理预分配 slot、状态、length、read/write/copy/free_count。 | 采纳 | D12N 可复用现有 FramePool ABI，不新增 C stub。 |
| Npcap capture | `NativeNpcapLiveAdapter::open/capture_one/close` | D8N 已能在手动给定 interface name 时尝试 open/capture/close。 | 采纳 | D12N 只在显式 `allow_capture` 下复用 capture path。 |
| Capture artifact runner | `native_npcap_capture_pcap_artifact()` | D11N 已实现 no-allow 安全阀、capture evidence 与 artifact evidence 分离。 | 采纳 report 风格 | D12N 应同样区分 live capture 与 FramePool capture evidence。 |
| CLI interface discovery | `npcap-list-ifaces` | 输出可复制 `\Device\NPF_{...}` interface name。 | 采纳 | FramePool capture CLI 不猜默认接口。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| frame-pool capture report | `NativeNpcapFramePoolCaptureReport` | `lockwire/driver/native` public API、root facade、CLI | 同时记录 capture、FramePool slot、write/read digest 和 evidence 边界。 |
| 安全阀 | `manual_capture_allowed : Bool` 与 CLI `--allow-capture` | function optional param / `lockwire/cmd/main` | 防止自动测试或误操作打开网卡并制造 live evidence claim。 |
| slot 验收 | `frame_pool_attempted`、`frame_pool_capture_evidence`、`live_frame_pool_evidence` | tests / report line | 明确“捕获帧被写入并读回”与“真实 zero-copy/DMA”不是一回事。 |
| 验收边界 | `passes_manual_boundary()` | tests / root facade | 自动测试覆盖 no-capture，不依赖真实 NIC。 |

## 风险与开放问题

- 把 captured `Bytes` 写入 FramePool slot 仍是一次 copy，不等于 DMA ring、AF_XDP UMEM、Npcap packet buffer pinning 或 true zero-copy。
- 如果 capture timeout 没有帧，runner 不尝试 FramePool evidence，只返回 `captured_frame_bytes=0`。
- 自动验证不得传 `--allow-capture`，否则会把 live NIC 依赖混入本地验证。
- D1V 中的真实 raw frame send/recv 闭环、Linux raw socket、pcap/tshark、设备互操作、DMA/AF_XDP 和认证证据仍然缺失。

## 实现目标

- `lockwire/driver/native/native.mbt`：新增 `NativeNpcapFramePoolCaptureReport`、`native_npcap_capture_frame_pool()` 与 manual boundary checker。
- `lockwire/driver/native/native_test.mbt`：覆盖缺 interface、未 `allow_capture` 的 no-capture 路径。
- `lockwire/driver/native/native_wbtest.mbt`：native 下覆盖 no-capture 安全阀不打开 adapter、不写 FramePool。
- `lockwire/Lockwire.mbt`、`Lockwire_test.mbt`：root facade re-export 与 smoke。
- `lockwire/cmd/main/main.mbt`：新增 `npcap-capture-frame-pool --iface NAME --allow-capture` CLI 和输出行。
- `lockwire/README.mbt.md`、`TASKS.md`：记录使用方式、验收和 D1V blocker。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V / D4Z / D8N / D11N 当前边界。
- `docs/research/d4z-zero-copy-frame-pool-smoke.md`，访问日期 2026-07-01：FramePool slot lifecycle 与非 true-zero-copy 边界。
- `docs/research/d8n-npcap-manual-live-smoke.md`，访问日期 2026-07-01：手动 capture report 风格。
- `docs/research/d11n-npcap-manual-capture-pcap-artifact.md`，访问日期 2026-07-01：manual capture 安全阀与 evidence 分离。
- `lockwire/driver/native/native.mbt`、`lockwire/driver/native/stub_frame_pool.c`、`lockwire/driver/native/stub_npcap_windows_live.c`，访问日期 2026-07-01：FramePool、capture 和 close 行为。
