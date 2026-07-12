# E5C5 工程工作台 Npcap 接口发现研究

## 范围
- 任务：把 Lockwire 已有的 Windows/Npcap interface discovery 实际接入 IsoProject Workbench，形成 typed current resource、显式 refresh、浏览器 datalist 与 E5C2 action 的 observed-interface 标记。
- 运行阶段：engineering workbench host capability discovery；不进入 PROFINET DCP、Endpoint Mapper、Connect、PrmEnd、AppReady、RT、alarm 或 release，也不进入 EtherCAT scan/state/DC。
- 证据类别：本地架构、本地 MoonBit/C stub、本机 native discovery、本机 sibling 参考实现、HTTP/browser smoke。
- 非目标：不调用 `pcap_open_live`，不打开 adapter，不收发 frame，不扫描现场设备，不生成 pcap/tshark，不认证接口可用于某个协议，不声称 runtime、设备或板级 live evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire typed report | `lockwire/driver/native/native.mbt` | `native_npcap_interface_list_report()` 先运行 runtime probe，再在可用时调用 listing；输出 backend/runtime/listing flags、`NativeNpcapInterfaceInfo{name,description}`、count/digest/error 与 `live_capture_evidence=false`。 | 采纳 | 已是底层事实 owner，workbench 不应重新解析 CLI 文本或复制 Npcap FFI。 |
| Lockwire Windows listing C stub | `lockwire/driver/native/stub_npcap_windows_listing.c` | 动态 loader 就绪后只调用 `pcap_findalldevs`/`pcap_freealldevs`，写入最大 16384 bytes 的 `name<TAB>description`；不调用 open/send/capture。 | 采纳边界 | 能证明主机 interface inventory 被枚举；不能证明 NIC 已打开、链路可用、设备存在或报文可收发。 |
| Lockwire unsupported fallback | `lockwire/driver/native/stub_npcap_unsupported.c`、`ffi_npcap_fallback.mbt` | 非 Windows/native fallback 返回不可用和 typed error，不伪造 interface。 | 采纳 | owner package 应把 unavailable 与 empty/failed 分开，而不是填 synthetic candidate。 |
| Lockwire CLI | `lockwire/cmd/main/main.mbt` | `npcap-list-ifaces` 输出 report header 和逐项 name/description；本机 2026-07-10 native run 返回 9 项、runtime/listing 均 true、capture evidence false。 | 作为 native baseline | 验证底层真实调用可用；workbench backend 应直接调 owner function，不能启动 CLI 子进程。 |
| E5B backend | `isoproject/workbench_backend/server.mbt` | 当前 `GET /api/interfaces` 只返回 `status=planned` 文本和 CLI preview，明确 `server_opens_nic_now=false`。 | 替换 resource 形状 | planned 文本不再满足在线 Workbench inventory；no-open/no-evidence 边界必须保留。 |
| E5C2 live action | `isoproject/workbench_view/live_action.mbt`、`workbench_backend/frontend.mbt` | interface/confirmation 由 operator 手填，空 datalist；action response 固定 `interfaces_observed=false`，exact confirmation 与 `allow_live` 才能形成 handoff-ready。 | 扩展但不放宽 gate | discovery 可标记 exact interface 是否在 current inventory；confirmation 仍必须由 operator 独立输入，不能自动复制或绕过。 |
| 本机 PROFINET backend | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，`profinet_master_backend/server/main.mbt` | `handle_interfaces()` 每次 GET 直接返回 `@rawnet.list_interfaces()` summary；frontend `RefreshInterfaces` 请求 GET 后按非空行填数组。 | 采纳 refresh UX，拒绝数据 contract | 可复用 busy/refresh/selection lifecycle；拒绝无 schema 的行文本、GET side effect、缺少 bounded normalization 与 trust flags。该本地 checkout 无 `origin` remote。 |

## 本机基线
- 命令：`cmd.exe /d /c "call ""C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat"" && moon run --target native lockwire/cmd/main -- npcap-list-ifaces"`。
- 结果：`count=9 runtime_available=true listing_supported=true live_capture_evidence=false`。
- 实际候选包含 `Intel(R) Ethernet Controller I226-V`、`Intel(R) Ethernet Controller I226-V #2`、Wi-Fi、Hyper-V、loopback 等，name 均为 `\Device\NPF_...`。
- 解释：这是 2026-07-10 当前主机 interface listing evidence；不是 adapter open、link-up、PROFINET/EtherCAT device scan、capture 或互操作 evidence。

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Package owner | `mokomoking2501/isoproject/workbench_interface_discovery` | backend composition root + target-independent tests | workbench DTO、normalization 和 current sequence 不属于通用 Lockwire，也不应放入 monolithic server。 |
| Host call | `WorkbenchInterfaceDiscoveryStore::new()` / `refresh()` | 内部唯一调用 `@native.native_npcap_interface_list_report()` | composition root 使用真实 owner function；白盒测试可直接测 private report projection，不扩大 public API。 |
| Snapshot | `WorkbenchInterfaceDiscoverySnapshot` | `GET /api/interfaces`、`POST /api/interfaces/refresh`、browser | 包含 status、sequence、source、runtime/listing flags、raw/retained/dropped/invalid/duplicate/truncated count、digest/error、interfaces 与 trust flags。 |
| Normalization | trim → exact path validation → name/description sort → exact-name dedupe → capacity 64 | private report projection | C listing 顺序和重复项不应造成 UI 抖动；拒绝空/非 `\Device\NPF_`/超长 name，保留 dropped 原因。 |
| Status | `available / empty / unsupported / failed / invalid-owner-report` | snapshot/UI/API | 区分“运行环境不支持”“枚举成功但为空”“底层错误”“owner contract 自相矛盾”，避免把零项都描述成同一失败。 |
| Store lifecycle | startup sequence 1，POST refresh 严格递增；GET 只 copy current | backend singleton | GET 无外部 side effect；刷新行为可审计，多个 browser 看到同一 snapshot。 |
| E5C2 integration | current snapshot `contains_exact(interface_name)` | backend action response enrichment | `interfaces_observed=true` 只表示 exact name 在 current listing；不改变 exact confirmation、allow-live 或 command handoff gate。 |
| Browser | status/count/sequence + refresh icon + observed datalist | inspector live controls | operator 可从真实候选选择 exact path；confirmation 输入不自动填充，保留双重确认。 |
| Trust boundary | explicit no-open/no-scan/no-capture flags | 所有 resource/action/UI | `enumeration_attempted` 与 `interfaces_observed` 不能被误读为 live protocol evidence。 |

## 状态与不变量
- `WorkbenchInterfaceDiscoveryStore::new()` 在 backend startup 执行一次真实 listing，初始 sequence 为 1；资源不存在“伪未刷新” candidate。
- `refresh()` 每次都执行底层 report 并产生 sequence + 1，即使结果为 unsupported、empty、failed 或 invalid-owner-report。
- 合法 owner report 必须满足 `interface_count == interfaces.length()`、digest 非负、evidence label 精确、`live_capture_evidence=false`，并且 unavailable 状态不得携带 interface。
- `available` 要求 retained count > 0；`interfaces_observed` 与 retained count > 0 等价。`empty` 只用于 runtime/listing 成功但 retained count 为 0。
- capacity 为 64；`raw = retained + invalid + duplicate + truncated`。返回数组必须按 name/description 稳定顺序，copy 后 mutation 不得污染 store。
- interface selection 只比较 exact name；description 永远不作为 adapter identity。
- 所有 snapshot 固定 `server_opens_nic_now=false`、`server_executes_live_io_now=false`、`device_scan_performed=false`、`capture_performed=false`、`runtime_observation_verified=false`、`live_evidence_claim=false`。

## 风险与开放问题
- 底层 C listing buffer 为 16384 bytes；如果底层先截断，workbench 只能对已返回 report 再做 64 项上界，不能恢复被 C buffer 丢弃的项。本任务不改 Lockwire ABI。
- Npcap description 可能为空或重复；identity 只使用 exact name，UI display fallback 到 name。
- `native_npcap_runtime_probe()` 内部也会 listing，随后 interface report 再 listing；E5C5 不重构底层 probe，避免把 Workbench 功能变成 Lockwire ABI 变更。
- interface 消失后，已输入的 operator text 不自动清空；UI 只把 observed 状态改为 false，避免 refresh 悄悄改变 live handoff 参数。
- 真实 provider connect/disconnect、link state、device scan、task timing 与 pcap evidence 仍由 E5C3B2/E5V 承接。

## 实现目标
- `isoproject/workbench_interface_discovery/moon.pkg`、`types.mbt`、`discovery.mbt`、`discovery_wbtest.mbt`：typed snapshot/store、真实 host call、bounded normalization、status/trust invariants。
- `isoproject/workbench_backend/moon.pkg`、`server.mbt`、`server_wbtest.mbt`：store ownership、GET current、POST refresh、action observed enrichment 与 asset tests。
- `isoproject/workbench_backend/frontend.mbt`：interface inventory state、datalist/status/sequence、refresh busy/error、exact observed matching，保留独立 confirmation。
- `scripts/workbench-backend-api-smoke.ps1`：initial/refresh sequence、count invariant、actual candidate（可用环境）、action observed flag、no-open/no-evidence boundary 与 cleanup。
- `isoproject/README.mbt.md`、`TASKS.md`：API、操作边界、验证与 E5C3B2/E5V blocker 回填。

## 来源
- `TASKS.md` E5/E5C5/E5V，访问日期 2026-07-10：Workbench live scope 与物理 evidence blocker。
- `docs/Isochronon-architecture.md` §5.1/§5.5，访问日期 2026-07-10：native capability boundary、runtime operator configuration 与 observer truth-source 纪律。
- `lockwire/driver/native/native.mbt`、`stub_npcap_windows_listing.c`、`stub_npcap_unsupported.c`、`native_test.mbt`，访问日期 2026-07-10：typed report、`pcap_findalldevs` owner、fallback 与 no-live invariant。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-10：现有 `npcap-list-ifaces` CLI 与本机 native baseline。
- `isoproject/workbench_view/live_action.mbt`、`isoproject/workbench_backend/{server,frontend}.mbt`，访问日期 2026-07-10：当前 planned endpoint、operator input、gate 与 browser lifecycle。
- 本机 sibling `C:\Users\afate\profinet`，commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，无 `origin` remote，访问日期 2026-07-10：已检查 `profinet_master_backend/server/main.mbt`、`profinet_master_frontend/app/main.mbt` 的 interface request/refresh/line parsing；只采纳 UX lifecycle。
