# D31L Linux raw socket roundtrip pcap artifact 研究

## 范围

- 任务：`D31L-RAW-SOCKET-ROUNDTRIP-PCAP-ARTIFACT`。
- 运行阶段：Lockwire native Linux raw socket 手动验证入口。
- 证据类别：本地代码 / CLI surface / no-live safety tests；不包含本轮 Linux `CAP_NET_RAW` 权限实跑、真实网卡或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| raw socket ABI | `lockwire/driver/native/stub_raw_socket_linux_*.c`、`ffi_raw_socket_native.mbt` | 已提供 Linux `AF_PACKET`/`SOCK_RAW` open/send/capture/close 与非 Linux unsupported fallback。 | 采纳 | D31 不新增 C ABI，只复用已有 raw socket 能力。 |
| raw socket manual smoke | `native_raw_socket_manual_smoke()`、`raw-socket-smoke` | 显式 `--iface` 加 `--allow-send` / `--allow-capture` 后可尝试 send/capture，并用 exact frame match 设置 `live_roundtrip_evidence`。 | 采纳 | D31 在 exact-match roundtrip 且 close 成功后写 pcap artifact，避免 capture-only 未保存 payload 的问题。 |
| pcap writer | `NativePcapWriter`、`write_single_packet_pcap()` | 已能把一帧写成 classic pcap，供 D24/D29 checker 与 TShark 解析。 | 采纳 | raw socket pcap artifact 应复用同一 writer，保持 checker 入口一致。 |
| Npcap roundtrip pcap | `native_npcap_roundtrip_pcap_artifact()`、`npcap-roundtrip-pcap` | 只有 interface/out/双 allow 都满足且 `live_roundtrip_evidence=true` 后才写 synthetic frame pcap。 | 采纳 | D31 应镜像这条安全边界，避免 raw socket 路径比 Npcap 路径更宽。 |
| preflight runner | `scripts/native-live-preflight.ps1` | 已能记录 Npcap pcap command 与 checker stdout/stderr/hash；raw socket 目前只跑 `raw-socket-smoke`。 | 扩展 | D31 把 raw socket pcap artifact 纳入 raw adapter + 双 allow 的 live/manual plan。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| raw socket artifact report | `NativeRawSocketRoundtripPcapArtifactReport` | `lockwire/driver/native` public API | 表达 send/capture/pcap 三段证据，字段与 Npcap roundtrip pcap 对齐。 |
| manual API | `native_raw_socket_roundtrip_pcap_artifact(...)` | root facade 与 native package | 复用 existing raw smoke 和 pcap writer，不新增 C stub。 |
| CLI entry | `raw-socket-roundtrip-pcap --iface NAME --out PATH --allow-send --allow-capture` | `lockwire/cmd/main` | Linux 实机时可直接生成 artifact，再接 D24/D29 checker。 |
| preflight integration | `raw socket roundtrip pcap artifact` command | `scripts/native-live-preflight.ps1` | raw adapter 也能进入 manifest/log/checker 证据包，而不是只 stdout smoke。 |

## 风险与开放问题

- 本轮 Windows/wasm/no-allow 验证只能证明安全阀和 API/CLI 形状；Linux raw socket 权限和真实 frame evidence 仍属于 `D1V` locked validation。
- `raw-socket-roundtrip-pcap` 只在 exact sent-frame match 且 close 成功后写 pcap；如果现场只能 capture foreign traffic，需要另拆 capture-only raw pcap artifact，因为当前 manual smoke report 不保留 captured bytes。
- raw socket filter/BPF 目前不在本轮范围；EtherType 通过 socket open 参数和 synthetic frame template 控制。

## 实现目标

- `lockwire/driver/native/native.mbt`：新增 raw socket roundtrip pcap report、manual API 和 no-live boundary predicate。
- `lockwire/Lockwire.mbt`：re-export 新 report/API。
- `lockwire/cmd/main/main.mbt`：新增 `raw-socket-roundtrip-pcap` CLI、help text 和输出行。
- `scripts/native-live-preflight.ps1`：在 raw socket + 双 allow 路径追加 pcap artifact command 和 checker gate。
- `scripts/check-native-preflight-manifest.ps1`：live evidence field policy 识别 raw socket pcap artifact 输出字段。
- `lockwire/README.mbt.md`、`TASKS.md`：记录命令和证据边界。

## 来源

- `lockwire/driver/native/native.mbt`，访问日期 2026-07-01：raw socket manual smoke、Npcap roundtrip pcap artifact 和 pcap writer helper。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：native manual CLI dispatch 与输出行模式。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：live/manual runner matrix 与 pcap checker gate。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：live evidence stdout field policy。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的 Linux raw socket/pcap/tshark blocker。
