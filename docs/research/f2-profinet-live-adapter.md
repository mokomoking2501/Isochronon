# F2 PROFINET live adapter 研究笔记

## 范围
- 任务：`F2-PROFINET-LIVE-ADAPTER`
- 目标：实现 provider wrapper，把 profinet_master 的 DCP/协议帧逻辑接到 lockwire native session，使 `profinet scan/get/set` 能命令行实机运行（Windows Npcap / Linux raw socket）
- 证据类别：本地 `moonbit test`（wasm-gc fallback 证明 contract 与桥接逻辑形状）；真实 NIC 收发仍 Blocked

## 现有实现综述
| 来源 | 位置 | 行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- | 
| `profinet_master/scan_native.mbt` | `scan_dcp_devices`/`scan_dcp_devices_text` | 返回空数组 + handoff text，无实机 I/O；`legacy_package=deleted:rawnet` | 采纳 | 协议帧编码已齐，缺 lockwire session 收发 |
| `profinet_master/dcp` | `encode_identify_request`/`parse_response`/`summarize_response` | 完整 DCP 请求编码与响应解析 | 采纳 | live path 直接复用 |
| `profinet_master/dcp/common.mbt` | `encode_dcp_ethernet_frame` | 输出完整以太网帧（dst+src+ethertype+header+payload） | 采纳 | 直接 send_frame |
| `profinet_master/frame` | `MacAddress`/`IPv4Address` | MAC/IP 类型 | 采纳 | 请求构造用 |
| `lockwire/driver/native/link_session.mbt` | `NativeNpcapLinkSession::open/send_frame/receive_frame/close` | platform-gated session；`allow_live_open` 安全阀 | 采纳 | F1 已补 local_mac/last_capture/nonblock/try_capture |
| `fieldbus_core/profinet_master_harness/harness.mbt` | `ProfinetLockwireRawEthernetAdapter::open_windows_npcap` 等仅是 binding 表字符串 | 采纳为真实实现 | 这正是「除协议栈相关功能均被 lockwire 替代」的剩余 wrapper |

## 抽象与接口提案

### 新包 `fieldbus_core/profinet_live_adapter`
依赖：`mokomoking2501/lockwire`（session）、`mokomoking2501/profinet_master`（dcp/frame）、`mokomoking2501/profinet_master/dcp`、`mokomoking2501/profinet_master/frame`。

### ProfinetLockwireRawEthernetAdapter
- `open_windows_npcap(iface, allow_live) -> Self raise`：构造 `NativeLinkSessionConfig{kind=Npcap, allow_live_open, ethertype=0x8892, promiscuous}`，开 `NativeNpcapLinkSession`，读 `local_mac`。
- `open_linux_raw_socket(iface, allow_live) -> Self raise`：对称 raw-socket。
- `local_mac() -> Bytes`：F1 能力。
- `send_ethernet(frame) -> Int`：session.send_frame。
- `receive_ethernet(timeout_ms) -> Bytes`：session.receive_frame。
- `close()`。

### ProfinetLockwireClockAdapter
- `new()`：绑定 `monotonic_millis`/`highres_micros`/`sleep_until_micros`。
- `now_micros()`/`now_millis()`/`sleep_until(deadline_micros)`。

### live scan
- `live_scan_dcp(iface, adapter, timeout_ms, xid) -> Array[DeviceSummary]`：
  1. source_mac = adapter.local_mac()（或 fallback）
  2. dst = broadcast
  3. `encode_identify_request` → frame bytes
  4. adapter.send_ethernet(frame)
  5. loop capture until timeout：`parse_response` 成功 → `summarize_response`，push
  6. 返回 summaries
- `live_get_dcp`/`live_set_name`/`live_set_ip` 对称：`encode_get_request`/`encode_set_name_request`/`encode_set_ip_request` + send + observe capture。

### 安全阀
- 所有 `open_*` 默认 `allow_live=false` → raise；CLI 必须传 `--allow-live`。
- wasm-gc fallback：session.open 永远 raise（FFI 返回 -1），证明 no-live 默认。

## 非目标
- PROFINET AR 会话（上位机分支托管）
- EtherCAT live（F3 单独任务，复用同一 lockwire session）
- 实机 NIC 收发 evidence（Blocked）

## 验证
- `moon check`、`moon test`（wasm-gc fallback 证明桥接逻辑、安全阀、contract）、`moon fmt`、`moon info`、`git diff --check`
