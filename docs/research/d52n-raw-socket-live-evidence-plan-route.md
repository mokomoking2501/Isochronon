# D52N raw-socket live evidence plan route 研究记录

## 背景

D21N 已在 `scripts/native-live-preflight.ps1` 中支持 `-Adapter raw-socket`、`raw-socket-list-ifaces`、`raw-socket-smoke` 与 `raw-socket-roundtrip-pcap`。但 D40-D50 后续 readiness gate、live evidence plan、bundle、session 与 guarded-run checker 仍以 Npcap 为默认且部分硬编码 `npcap` / `<NPF_INTERFACE_NAME>`。

这导致当前底层实机验证链路不对称：raw-socket C ABI 和手动 runner 已存在，但不能像 Npcap 一样生成经过检查的 no-live live-plan/handoff artifact。目标不是直接执行 Linux `CAP_NET_RAW` 实跑，而是把 raw-socket 作为同等可规划 provider route。

## 现有实现审计

- `scripts/native-live-preflight.ps1` 已有 `-Adapter auto|npcap|raw-socket|both`，并能在 no-live 路径运行 raw-socket interface discovery 与缺 interface/allow 的 dry-run。
- `scripts/check-native-preflight-manifest.ps1` 已能在 live evidence 字段策略里检查 `raw socket manual smoke` 和 `raw socket roundtrip pcap artifact`，但缺少 raw-socket discovery/no-live dry-run policy。
- `scripts/native-readiness-gate.ps1` 只接受 `npcap|auto|both`，并总是要求 Npcap discovery/no-live dry-run。
- `scripts/native-live-evidence-plan.ps1` 只接受 `npcap`，只解析 Npcap stdout，且只使用 `<NPF_INTERFACE_NAME>` placeholder。
- `scripts/check-native-live-evidence-plan.ps1`、`scripts/run-native-live-evidence-bundle.ps1` 仍硬编码 plan runner `-Adapter npcap`。
- `scripts/native-live-evidence-bundle.ps1` 与 `scripts/native-live-evidence-session.ps1` 没有 adapter 参数；checker 侧仍要求候选 interface 数量至少为 1 或与 `min_npcap_interface_count` 比较。

## 设计裁决

采用脚本层 adapter-specific policy，而不是新增 MoonBit public API：

- readiness gate 根据 adapter 选择 Npcap policy、raw-socket policy 或两者。
- raw-socket readiness 的默认 `min_raw_socket_interface_count=0`，因为当前 Windows native fallback 合理输出 `count=0`，这不应阻塞 no-live plan 生成。
- live evidence plan 增加 raw-socket parser 与 `<RAW_SOCKET_INTERFACE_NAME>` placeholder；如果用户显式传入未发现的接口名，则生成 `ready-unlisted-interface`，由 checker 的 `-AllowUnlistedInterface` 明确放行。
- raw-socket capture-only 不强制 pcap/TShark policy；当前 preflight 只有 send+capture roundtrip 才生成 raw-socket pcap artifact。
- bundle/session/guarded-run 传播 adapter，并把 candidate count 下限改为 adapter-specific policy。

## 验收边界

本任务只证明 raw-socket no-live readiness、plan、bundle/session 与 guarded dry-run artifact 可以被生成和二次检查。它不证明：

- 当前机器已打开真实 NIC。
- Linux `CAP_NET_RAW` / root 权限已实跑。
- raw frame 真实收发闭环。
- pcap/TShark oracle 已在 raw-socket 路径上验证通过。
- 设备互操作、DMA/AF_XDP/live zero-copy 或认证 evidence。

D1V 仍继续锁定真实 raw/live evidence。
