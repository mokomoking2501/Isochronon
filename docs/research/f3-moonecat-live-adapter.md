# F3 MoonECAT live adapter 研究笔记

## 范围
- 任务：`F3-MOONECAT-LIVE-ADAPTER`
- 目标：实现 `@hal.Nic`（MoonECAT HAL trait）的 lockwire 后端，使 EtherCAT `scan/run/read-sii/state` 能经 lockwire native session 命令行实机运行
- 关键：`pub fn[N : @hal.Nic] scan(N, @hal.Duration)` 是泛型，只要 fieldbus_core 提供一个实现 Nic 的 lockwire 后端即可，无需改 MoonECAT

## 现有实现综述
| 来源 | 位置 | 行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `MoonECAT/hal` | `trait Nic { open_/send/recv/close }` | 开放 trait，泛型 scan 依赖它 | 采纳 | fieldbus_core 实现 Nic 即可桥接 |
| `MoonECAT/runtime` | `pub fn[N:Nic] scan(N, Duration) -> ScanReport` | 泛型 scan | 采纳 | LockwireNic 代入即可 |
| `MoonECAT/hal/mock/virtual_nic.mbt` | `VirtualNic` 实现 Nic 示例 | 采纳 | 模板 |
| `MoonECAT/cmd/main` | `NativeWindowsNpcap`/`NativeLinuxRaw` backend 仅 reject（"moved to provider harness"） | 采纳 | LockwireNic 替代 reject 路径 |
| `fieldbus_core/profinet_live_adapter` (F2/F4) | ProfinetLockwireRawEthernetAdapter | 采纳模式 | 复用 extenum `@live.LiveTransport` open/local_mac/send/recv |
| `lockwire/live_transport` (F4) | `LiveTransport` / `LiveTransportKind` / `live_*` master dispatch | 采纳 | 协议 adapter 只依赖开放 transport 边界 |
| `lockwire/driver/native` (F1/F4) | Npcap/raw-socket live transport plugin | 采纳 | 具体 session 来源由插件通过 `extenum +=` 和 `init` 注册 handler |

## 抽象与接口提案

### 新包 `fieldbus_core/moonecat_live_adapter`
依赖：`mokomoking2501/MoonECAT`（hal/runtime）、`mokomoking2501/lockwire/live_transport`。测试通过 `import "mokomoking2501/lockwire/driver/native" for "test"` 链入 native 插件并触发 handler init。

### LockwireNic（实现 @hal.Nic）
- 字段：`transport : @live.LiveTransport`、`interface_name`、`backend_label`
- `open_with_backend(kind, interface_name, allow_live?)`：通过 `@live.open_live_transport` 以 EtherCAT ethertype `0x88A4` 打开后端，并把 `LiveTransportError` 映射为 `EcError::LinkDown`
- `open_(name)`：默认使用当前链接插件提供的 Npcap kind
- `send(Bytes)->Int`：`@live.live_send`
- `recv(timeout~ : @hal.Duration)->Bytes`：`@live.live_receive`（Duration ns→ms）
- `close()`

### LockwireNic::open_report / scan_report
- 复用 F2 report 模式：backend/interface/live_opened/local_mac_length/device_count/timed_out/error
- `moonecat_live_scan_report_lines`

## 非目标
- 改 MoonECAT 本身（保持 provider-owned，fieldbus_core 实现后端）
- 实机 NIC 收发 evidence（Blocked）
- EtherCAT DC/WKC 认证（MC1F Blocked）

## 验证
- `moon check --target all`
- `moon test fieldbus_core\moonecat_live_adapter --target wasm-gc`
- `cmd.exe /d /s /c "call ""C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat"" && moon test fieldbus_core\moonecat_live_adapter --target native"`
- `moon fmt`、`moon info`
