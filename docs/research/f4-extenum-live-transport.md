# F4 extenum live-transport 插件化研究笔记

## 范围
- 任务：`F4-EXTENUM-LIVE-TRANSPORT-PLUGIN`
- 目标：把 F2（profinet_live_adapter）与 F3（moonecat_live_adapter）从直接 `import "mokomoking2501/lockwire/driver/native"` 重构为 extenum 插件化 live-transport 边界，使协议 adapter 只依赖开放 ADT，具体后端（Windows npcap / Linux raw socket / 未来 STM32-ThreadX ETH）在自身包内扩展变体并注册 handler，从而让 Profinet/EtherCAT 命令行实机入口与后端实现彻底解耦。
- 关键：用户明确要求“用 extenum 特性实现插件化”，并指向 `lockwire/plugin_mock_vocab/plugin_mock_vocab.mbt` 本地示例与 `References/extenum_test`（bobzhang/extenum_test）作为范式。

## extenum 范式（来自 References/extenum_test）
- `pub(all) extenum Foo { CoreCase }` 为开放 ADT，case 可携带 payload。
- `pub(all) extenum @pkg.Foo += { PluginCase(PayloadType) }` 跨包扩展变体。
- 行为分派：core 维护可变全局 `Array[...->T? raise E]` handler 表 + `register_*(h)` + master walk；每个 handler 返回 `None`（“非我变体”）或 `Some(v)`。
- 插件在 `fn init { register_*(handler_fn) }` 中注册——包被链接即触发 init。
- 对 extenum 的 `match` 必须带 `_` 通配（外部变体对 core 未知）。
- 黑盒测试 `_test.mbt` 用 `import { "..." @native } for "test"` 链入具体插件并触发其 init（extenum_test 已证明）。

## 抽象与接口
| 边界 | 位置 | 说明 |
| --- | --- | --- |
| 开放 transport handle | `lockwire/live_transport` `pub(all) extenum LiveTransport { NoTransport }` | 插件追加 session 携带 case |
| 开放后端判别 | `pub(all) extenum LiveTransportKind { NoKind }` | CLI/测试按类型安全 tag 选后端 |
| 开放错误 | `pub(all) suberror LiveTransportError { OpenFailed; IoFailed; RecvTimeout; NoHandler }` | 插件可追加变体 |
| open 请求 | `pub(all) struct LiveTransportOpen { kind, interface_name, ethertype, promiscuous, allow_live, open_timeout_ms, snaplen }` + `make(...)` | 无 derive（含 extenum 字段） |
| handler registry | 12 个：open/send/receive/close/local_mac/live_opened/kind_label/now_millis/highres_micros/sleep_until/win_rt_supported/win_rt_set_affinity | `None` 跳过、`Some` 命中、首命中返回 |
| native 插件 | `lockwire/driver/native/live_transport_plugin.mbt` | `extenum @live.LiveTransportKind += {NpcapKind;RawSocketKind}`、`extenum @live.LiveTransport += {NpcapLink(session,mac,opened);RawSocketLink(...)}`；`init` 注册全部 handler；`NativeLinkError`→`LiveTransportError::IoFailed(op,code,msg)` |

## 实现
- `profinet_live_adapter`：`ProfinetLockwireRawEthernetAdapter` 持 `transport : @live.LiveTransport`；`::open(kind, interface_name, allow_live?, open_timeout_ms?, snaplen?)` 调 `@live.open_live_transport`；send/receive/close/local_mac/live_opened 全部走 `@live.live_*`；`live_dcp.mbt` 错误类型改 `@live.LiveTransportError`、时钟改 `@live.live_now_millis`、`live_scan_dcp_report(kind : @live.LiveTransportKind, ...)`；黑盒 `_test.mbt` 用 `@native.NpcapKind`/`RawSocketKind`。
- `moonecat_live_adapter`：`LockwireNic` 持 `transport : @live.LiveTransport`；`open_with_backend(kind, interface_name, allow_live?)` 以 EtherCAT ethertype 0x88A4 调 `@live.open_live_transport`，`LiveTransportError`→`EcError::LinkDown`；`@hal.Nic` 的 send/recv/close 走 `@live.live_send/live_receive/live_close`（recv 把超时换算 ms）；trait `open_` 没有 backend kind/allow-live 参数，因此明确 raise `ConfigMismatch`，要求 composition root 使用 `open_with_backend`；`moonecat_live_scan_report(kind : @live.LiveTransportKind, ...)` 调 `@runtime.scan` 泛型；黑盒 `_test.mbt`。移除 `MoonEcatLiveBackend` enum。
- `fieldbus_core/cmd/main`：新增 `moonecat-live-scan --iface <name> [--backend npcap|raw-socket] [--timeout-ms <ms>] [--allow-live]` 命令（`--timeout-ms` 经 `to_int64()*1_000_000L` 转 ns），补 `print_help` 行；`moon.pkg` 加 `@mcat` import。**（2026-07-08 stale：`moonecat-live-scan`/`profinet-live-scan` 两命令已从 `fieldbus_core/cmd/main` 迁至 `isoproject/cmd/main`，见 `docs/research/boundary-import-refactor-fieldbus-protocol.md` WS2；`fieldbus_core/cmd/main` 已不再 import `@mcat`/`@live`/`@native`。）**

## 验证
- `moon check --target all`：0 errors / 0 warnings。
- `moon test --target wasm-gc`：3266/3266 passed（含 F2 6 + F3 6 黑盒测试）。
- `cmd.exe /d /s /c "call ""C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat"" && moon test lockwire\driver\native fieldbus_core\profinet_live_adapter fieldbus_core\moonecat_live_adapter --target native"`：94/94 passed，确认 native C 编译需要先加载 VS toolchain 环境。
- `moon fmt` + `moon info`：`moonecat_live_adapter` mbti 重生成为 `LockwireNic{transport,interface_name,backend_label}`、`open_with_backend(LiveTransportKind,...)`、`moonecat_live_scan_report(LiveTransportKind,...)`，无 `MoonEcatLiveBackend`。
- `moon run fieldbus_core/cmd/main --target wasm-gc -- moonecat-live-scan --iface eth0`：`schema=moonecat.live-scan.v1 / backend=npcap / live_opened=false / device_count=0 / error_code=-1 / error_message=link down`；`--backend raw-socket` → `backend=raw-socket`；`profinet-live-scan` 回归正常（`error_code=-90 manual live open permission required`）。
- `git diff --check`：仅 LF/CRLF autocrlf 警告，无实质空白错误。

## 边界与不声称
- 已验证 wasm-gc no-live contract、插件分派链和 vcvars64 native 编译/测试；本轮仍未传真实 interface + `--allow-live` 执行 NIC open。
- 不声称真实 NIC 收发、Linux raw 权限实跑、STM32/ThreadX 烧录、pcap/tshark、设备互操作或认证 evidence——仍由 D57V/MC1F/L2D 等 Blocked/Deferred 任务承接。
- extenum 约束已固化：开放变体 `match` 必须带 `_`、extenum 不能 `derive(Eq/Debug)`、含 extenum 字段的 struct 不能 derive、`for "test"` import 触发插件 init。
- harness manifest（`*_master_harness/harness.mbt`）的 `provider_wrapper_symbol` 字符串为未校验元数据（无测试断言，`moon test` 全通过），未在本次改动；如需对齐 extenum 入口可后续单独裁决。
- PROFINET AR 会话已由上位机分支托管，本次未触及。
