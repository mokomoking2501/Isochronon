# D72 底层 live 验证交接总包

## 背景

D70 已把 Windows/Npcap、Linux raw/UDP/pcap、STM32/ThreadX 三目标链路交接包聚合成 no-live suite。D71 已把 `fieldbus_core/cmd/main harness-handoffs` 输出固化为 provider harness manifest，并把 `fieldbus_core/*_harness` 对 `lockwire/driver/native` 的直接 import 降为字符串 descriptor。

本轮根据边界审查继续收口：MoonECAT 的 protocol/runtime 与 profinet_master 的 dcp/rpc/frame 等协议包保持 sans-I/O；`lockwire` 不认识具体协议栈，协议栈也不依赖 `lockwire`；组合只发生在 `fieldbus_core` provider harness seam。

## 设计裁决

`scripts/bottom-layer-live-verification-kit.ps1` 是 D70 和 D71 的顶层 no-live 交接包。它只运行既有 handoff generator/checker，不打开 NIC、不执行 provider live I/O、不运行 Linux raw socket 权限实跑、不编译或烧录 STM32/ThreadX。

输出 schema 为 `isochronon.bottom-layer-live-verification-kit.v1`，包含：

- `multitarget_suite`：D70 suite summary path、SHA256、digest、status 与 target count。
- `provider_manifest`：D71 manifest path、SHA256、digest、provider count、handoff count 与 evidence slot count。
- `composition_boundary`：显式记录 `lockwire` 与协议栈双向无依赖，组合边界是 `fieldbus_core provider harness`。
- `provider_live_cli_migration`：记录 MoonECAT `list-if/scan` 与 profinet `dcp/rpc-b4*/pcap-baseline` live CLI 应迁到 `fieldbus_core/*_harness` 入口。
- `blocked_live_evidence`：记录 `windows-npcap-live`、`linux-raw-live`、`stm32-threadx-board`、`pcap-tshark-oracle`、`device-interoperability` 五个仍需实机或外部 oracle 的 blocker。
- command stdout/stderr、commands text、artifact SHA256 与 `kit_digest`。

## 校验器

`scripts/check-bottom-layer-live-verification-kit.ps1` 校验：

- schema/status/no-live flags/live evidence claim。
- D70 suite hash/digest/status/target count/no-live flags。
- D71 manifest hash/digest/provider/handoff/evidence slot/no-live flags。
- 四条 command log 的 exit code、stdout/stderr bytes 与 SHA256。
- checker stdout 中的 PASS marker。
- `fieldbus_core` seam、协议栈零 `lockwire` 依赖声明和 live CLI 迁移目标。
- blocked live evidence id 覆盖与 kit digest 复算。

## 验证边界

本任务证明“本地可复跑验证交接链”已经能把底层目标和 provider harness seam 合并成一个可审计总包。它不证明：

- Npcap 或 Linux raw socket 真实收发。
- STM32/ThreadX BSP build、flash、MAC/CAN/UART live smoke。
- Wireshark/TShark 对真实 pcap artifact 的解析。
- EtherCAT/PROFINET/CANopen 设备互操作、认证或真实 AR/EtherCAT session。

这些仍保留在 locked live validation/backlog 中，由未来实机 runner 或现场 operator 补证据。
