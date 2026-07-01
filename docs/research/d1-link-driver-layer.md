# D1 Link Driver Layer 架构合并研究

## 范围
- 任务：`D1-LINK-DRIVER-LAYER-CATALOG`。
- 运行阶段：dev-loop / research / implementation。
- 证据类别：本地 `MoonECAT/hal`、`MoonECAT/hal/native`、`profinet_master/ffi/*`、`lockwire/core`、`lockwire/trace`。
- 目标澄清：Lockwire 要能接协议栈和主站控制库，形成最小主站 harness；但协议语义仍由 MoonECAT / `profinet_master` 等 provider 包拥有，Lockwire 拥有驱动、运行、测试、trace 接缝。
- 非目标：不把 MoonECAT 或 PROFINET 协议语义反向内置进 `lockwire/core`；D1 catalog 本身不实现真实 Npcap/raw socket/UDP C FFI；不声称 live NIC、设备互操作、pcap/tshark 或认证通过。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire run-test substrate | `docs/lockwire-plan.md` §1/§4/§11 | Lockwire 是 deterministic run-test substrate，目标是在 simulation、replay、fault、real I/O、wasm 后端间切换；`lockwire/hal` 是规划中的底层运行接缝。 | 采纳 | 驱动层应属于 Lockwire，而不是留在每个协议资产中重复形成私有 HAL。 |
| Lockwire core | `lockwire/core/core.mbt` | 已有 `Frame`、`EndpointId`、`Medium`、`Reactor`、`BackendProfile`，但没有 driver catalog 或 HAL/FFI 入口分层。 | 扩展 | D1 只补驱动 catalog 和 gate，不改变 core trait。 |
| MoonECAT HAL | `MoonECAT/hal/hal.mbt`、`MoonECAT/hal/pkg.generated.mbti` | `Nic` 提供 `open_/send/recv/close`，`ZeroCopyNic` 提供 `FramePool`/`FrameRef` 热路径，`EcError` 覆盖 link down、send/recv、timeout、config/not supported。 | 采纳为抽象来源 | 证明 EtherCAT 资产的低层驱动边界是 raw Ethernet + zero-copy frame pool。 |
| MoonECAT native | `MoonECAT/hal/native/moon.pkg`、`native_nic.mbt`、`windows_npcap_ffi.mbt`、`linux_raw_socket_ffi.mbt` | 通过 `targets` + `native-stub` + fallback 分离 Windows Npcap 与 Linux Raw Socket；支持接口枚举、open/send/recv/close、runtime availability、zero-copy native backend。 | 采纳为驱动候选 | D1 应记录 Npcap/raw-socket/zero-copy 能力和 native/runtime gate。 |
| PROFINET rawnet | `profinet_master/ffi/rawnet/rawnet.mbt` | Native-only `RawSocket::open/send/receive/local_mac/set_nonblock/list_interfaces`，并提供 monotonic/highres clock、realtime priority 和 affinity helper。 | 采纳为驱动候选 | PROFINET DCP/RT 依赖 raw Ethernet socket 与 highres timing。 |
| PROFINET udpnet | `profinet_master/ffi/udpnet/udpnet.mbt` | Native-only UDP socket，提供 `open/send_to/receive/close`，用于 CL-RPC / cyclic-IO control path。 | 采纳为驱动候选 | 驱动层必须包含 UDP datagram，不应只抽 raw frame。 |
| PROFINET pcapdump | `profinet_master/ffi/pcapdump/pcapdump.mbt` | Native-only pcap writer，提供 `open/write_packet/write_packet_at/close`。 | 采纳为取证驱动候选 | Lockwire 的跑测一体需要 real I/O 与 recording/forensics 对齐。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 驱动来源 | `LinkDriverSource` | `lockwire/driver` | 区分 MoonECAT HAL、PROFINET rawnet/udpnet/pcapdump，保留来源审计。 |
| 底层能力 | `LinkDriverKind` | `lockwire/driver` | 覆盖 raw Ethernet socket、UDP datagram、packet capture writer、interface listing、high-resolution clock、zero-copy frame pool。 |
| native/runtime gate | `LinkDriverSpec` | tests / `TASKS.md` evidence | 结构化记录 `requires_native`、`requires_runtime`、`has_fallback`、`live_validation_locked`，避免把 catalog 误当 live evidence。 |
| 最小主站接入 | `LinkMasterHarnessDescriptor`、`validate_master_harness_descriptors` | `lockwire/driver` schema；provider companion 包交付实例 | Lockwire 只定义验收形状、driver id 校验和 trace/replay 证据；MoonECAT / PROFINET 具体主站控制库路径由 companion 包导出 descriptor。 |
| 跑测证据 | `native_link_driver_trace_fixture`、`LinkDriverMergeReport` | `lockwire/trace` | 用 deterministic trace/replay/digest 证明驱动 catalog 可进入 Lockwire 证据链。 |

## `extenum` 可行性判断

- 可行位置：driver/provider 的开放诊断、证据、统计、artifact vocabulary。例如后续 `LinkDriverDiagnosticKind` 可由 `lockwire/driver_vocab` 拥有内建词汇，MoonECAT 或 PROFINET companion 包用 `pub(all) extenum @driver_vocab.LinkDriverDiagnosticKind += { ... }` 追加 provider-specific 诊断；核心匹配内建构造子并用 `_` 跳过未知扩展。
- 不适合位置：`LinkDriverKind`、`LinkDriverRuntime`、协议状态机和最小主站 acceptance gate。这些字段是 Lockwire 调度、覆盖率和审计的封闭分类，新增一类底层能力应触发编译期审查和测试更新；如果改成 `extenum`，核心必须 wildcard 兜底，会削弱漏分支检测。D1R 已移除 `LinkMasterStackKind`，因为协议栈集合不是 Lockwire 应穷尽的封闭状态空间。
- 与 virtual package 的配合方式：`implement` provider 包仍只作为 `overrides` 选择的世界实现；可被普通 consumer import 的扩展词汇和 evidence helper 放 companion vocabulary 包。K2 已验证当前工具链下 virtual slot 直接返回 `extenum` 扩展值存在 link 风险，因此 D1 不应让 slot 接口直接承诺开放枚举返回值。
- 对 D1/D1R 的当前结论：本轮保留封闭 driver catalog 是正确的；主站 provider 集合改用 `provider_id` / `stack_id` 开放字符串和 provider-owned descriptor；`extenum` 应作为下一层 provider evidence/diagnostic 扩展点，而不是替换 driver catalog 本体。

## 风险与开放问题
- D1 是 architecture/catalog/harness 层，不是可发送真实 UDP/raw/Npcap frame 的 adapter。
- 最小主站的协议状态机、DCP/RPC/CoE/ESM 等仍归协议栈 provider 所有；Lockwire 负责接入、调度、trace、replay、fault 和 native gate。
- 用户已裁决 Lockwire 自己拥有 C stubs；后续以 `lockwire/driver/native` 承接，不再要求协议资产 provider 拥有公共底层驱动。
- 具体最小主站 harness 不应继续在 Lockwire 内深耦合协议栈交付件；更适合由 MoonECAT / PROFINET provider 包导出 descriptor，Lockwire 只消费 schema、driver runtime 和 trace evidence。
- Windows Npcap、Linux raw socket、UDP socket、pcapdump 和 highres timer 的 runtime 权限、动态库、设备接口名仍需 native smoke 与 live evidence；D1N 只先落成本地 pcap writer/highres C ABI。
- `lockwire` 不应 import `MoonECAT/` 或 `profinet_master/`；否则底层 substrate 会被协议资产反向污染。
- `extenum` 不应进入封闭 driver 分类或协议状态空间；仅用于插件 evidence/diagnostic 这类 skip-unknown 语义正确的开放词汇。

## 实现目标
- `lockwire/driver/driver.mbt`：新增 link driver catalog、低层能力、native/runtime gate、provider-owned master harness descriptor schema、trace fixture 和 report。
- `lockwire/driver/driver_test.mbt`：覆盖 raw Ethernet、UDP、Npcap/pcap、zero-copy、provider descriptor validator、protocol-import-free、replay/digest。
- `fieldbus_core/moonecat_master_harness/`、`fieldbus_core/profinet_master_harness/`：交付具体 provider descriptor，避免 Lockwire 内置协议栈集合。
- `lockwire/Lockwire.mbt`：re-export driver 层 public API。
- `TASKS.md`：归档 D1，保留 native FFI smoke / live runtime 验证锁定项。
- `docs/research/d1n-lockwire-native-link-stubs.md`：记录 Lockwire-owned C stub 第一阶段实现与 PcapPlusPlus/MoonECAT/profinet_master 参考审计。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-06-30：Lockwire 跑测一体、RealBackend、`lockwire/hal` 和 NicMedium 迁移目标。
- `docs/Isochronon-architecture.md` §5.4，访问日期 2026-06-30：`extenum` 开放词汇表 / 封闭状态空间二分规则。
- `docs/research/k2-plugin-call-chain-smoke.md`，访问日期 2026-06-30：virtual package、`implement` / `overrides`、companion vocabulary 与 `extenum` 工具链约束。
- `lockwire/plugin_vocab/plugin_vocab.mbt`、`lockwire/plugin_mock_vocab/plugin_mock_vocab.mbt`，访问日期 2026-06-30：本仓库已验证的 core-owned `extenum` 与 companion package 扩展形状。
- `lockwire/core/core.mbt`，访问日期 2026-06-30：当前 core/Medium/Reactor/BackendProfile 边界。
- `MoonECAT/hal/hal.mbt`、`MoonECAT/hal/pkg.generated.mbti`，访问日期 2026-06-30：`Nic`、`ZeroCopyNic`、`FramePool`、`EcError`。
- `MoonECAT/hal/native/moon.pkg`、`native_nic.mbt`、`native_zero_copy_nic.mbt`、`windows_npcap_ffi.mbt`、`linux_raw_socket_ffi.mbt`，访问日期 2026-06-30：Npcap/raw socket/zero-copy native 分层和 target gate。
- `profinet_master/ffi/rawnet/rawnet.mbt`、`udpnet/udpnet.mbt`、`pcapdump/pcapdump.mbt`，访问日期 2026-06-30：raw Ethernet、UDP、pcap writer 和 highres timing FFI 入口。
