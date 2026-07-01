# D13N Npcap send/capture roundtrip smoke 研究记录

## 背景

本轮目标是在已有 Lockwire-owned C stub / MoonBit FFI 能力边界上补一个更接近实机的最小闭环入口：手动打开 Npcap adapter，发送一帧 Lockwire synthetic Ethernet frame，再在同一 adapter 上尝试捕获若干次，并用字节级匹配判断是否捕获到同一帧。

该任务只解决“随时连网卡做最小 raw frame roundtrip smoke”的入口形状，不替代真实 pcap/tshark、设备互操作、Linux raw socket、DMA/AF_XDP 或认证证据。

## 已有实现

- D7S 已经把 Npcap live adapter 的 C ABI surface 拆出：open/send/capture/close 均由 Lockwire native stub 拥有。
- D8N 已经有 `NativeNpcapManualLiveSmokeReport` 与 `npcap-live-smoke --iface NAME`，证明显式 interface 才会尝试 open/capture/close。
- D10N 已经有 `NativeNpcapManualSendSmokeReport` 与 `npcap-send-smoke --iface NAME --allow-send`，证明发送必须经过单独 `--allow-send` 安全阀。
- D12N 已经有 `NativeNpcapFramePoolCaptureReport` 与 `npcap-capture-frame-pool --iface NAME --allow-capture`，证明 capture 可接入 Lockwire FramePool copied slot lifecycle，但明确不等同 DMA/AF_XDP/true zero-copy。
- 自动测试中的 no-live / no-allow 路径必须继续保持：缺 interface 或缺许可时不得打开网卡、发送、捕获或写 artifact。

## 抽象裁决

新增 `NativeNpcapSendCaptureRoundtripReport`，字段需要覆盖：

- manual gate：`manual_interface_required`、`manual_send_allowed`、`manual_capture_allowed`。
- adapter 行为：`attempted_open`、`opened`、`closed`。
- send 行为：`send_attempted`、`sent_len`、`frame_len`、`frame_digest`。
- capture 行为：`capture_attempted`、`capture_attempts`、`captured_frame_bytes`、`captured_frame_digest`。
- roundtrip verdict：`captured_matches_sent_frame`、`live_send_evidence`、`live_capture_evidence`、`live_roundtrip_evidence`。

`live_roundtrip_evidence` 只能在成功发送完整 synthetic frame、捕获到字节完全相同的 frame、并完成 close 后为 true。只捕获到任意帧不能算 roundtrip 证据。

## CLI 入口

新增手动命令：

```bash
moon run --target native lockwire/cmd/main -- npcap-roundtrip-smoke --iface "\\Device\\NPF_{...}" --allow-send --allow-capture --timeout-ms 100 --attempts 3
```

默认或自动验证命令只允许不带双许可运行，例如：

```bash
moon run --target wasm-gc lockwire/cmd/main -- npcap-roundtrip-smoke --iface dummy
```

该路径必须返回 `attempted_open=false`、`send_attempted=false`、`capture_attempted=false`、`live_roundtrip_evidence=false`。

## 风险与边界

- 同一 NIC 上发送的 outbound frame 不一定会被 Npcap 捕获到，取决于驱动、Npcap 配置、网卡 offload 和系统策略。
- 同一 capture window 可能捕获到无关流量，因此 roundtrip 判定必须使用 synthetic frame 的完整字节匹配，而不是只看 captured bytes。
- 当前不加入 BPF filter、pcap/tshark diff、外部设备应答或长时间 soak。
- 该任务完成后，D1V 仍然锁定真实 Npcap/libpcap raw frame 收发闭环证据、Linux raw socket、live zero-copy/DMA/AF_XDP、pcap/tshark/live evidence、设备互操作和认证证据。
