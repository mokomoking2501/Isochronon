# AR7B1 Windows/Npcap 绑定加固研究

## 范围与证据边界

本任务只加固 `BackendRegistration`、运行前解析的 `ResolvedBackendBinding`、Npcap 原生边界和通用 TX/RX contract。所有测试均为 pure/no-live fixture 或 mock lifecycle；不枚举、打开或收发任何真实网卡，不把已知的“以太网 2”信息当作本轮观测证据。

Npcap 在本阶段明确保持 `Copied`。`TxAcceptedByBackend` 只表示 `pcap_sendpacket` 已接受缓冲区，不表示帧已经上网线；真实 wire/capture 证据仍由后续 `AR7B2`/`AR7V` 建立。

## Existing Implementation Survey

### 架构与通用运行时

- `docs/architecture/real-backend-and-assurance.md` 已区分静态 `BackendRegistration` 与运行前冻结的 `ResolvedBackendBinding`，但 `lockwire/runtime` 的 registration factory 仍直接闭包捕获 `NativeLinkSessionConfig`。
- `BackendDriver::poll_fn` 和 `LinkSession::poll_rx` 没有 caller-owned absolute deadline；RX 只返回 `Bytes`，丢失 captured/original length、timestamp/clock domain、direction、backend sequence 和 buffer provenance。
- `TxLease` 只有 capacity/used length，不能区分 logical length、wire length 与 tailroom；trace 仍用 `TxCompleted`，语义强于真实 backend acknowledgement。
- `RunConfiguration` 只钉住 backend catalog digest，没有钉住本次运行解析出的 interface、loader 和 capture 配置。

### Windows/Npcap 原生实现

- `stub_npcap_windows_loader.c` 使用进程全局 `SetDllDirectoryA` 和 bare `LoadLibraryA("wpcap.dll")`，既不能声明精确二进制，也会改变进程 DLL 搜索行为。
- 打开路径仍为 `pcap_open_live`，没有 `pcap_create -> configure -> activate` 的可审计配置阶段，也没有 activation 后的 `pcap_datalink == DLT_EN10MB` gate。
- `stub_npcap_windows_local_mac.c` 手写旧 adapter layout 并动态加载 `iphlpapi.dll`；它没有以 Windows SDK `MIB_IF_ROW2` 同时验证 current/permanent MAC、GUID/LUID、media/link/speed。
- capture timestamp 是进程全局变量；last-error 也是进程全局状态。handle table 没有 owner thread、backend sequence 或 per-handle RX metadata。
- capture API 用 relative timeout 推导截止时间，provider adapter 还会忽略上层 timeout；close/error/cancel 的线程与幂等语义没有封闭。

### 现有可复用能力

- `lockwire/runtime` 已有 backend catalog、运行配置 digest、lease owner/generation 检查、固定 decorator order 和 trace/fault composition，可在现有 seam 上深化而不新建第二套 backend。
- `lockwire/driver/native` 已有 Npcap/raw-socket/UDP session、FFI source ownership oracle、fallback mirror 与 all-target tests；它们适合承载 native-only implementation 和 no-live source-policy evidence。
- `isocontent` 已提供 domain-separated canonical bytes/digest，可直接用于 binding 的 defensive copy 与 immutable identity。

## 官方接口依据

- Microsoft `LoadLibraryExW` 说明 `LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR`/`LOAD_LIBRARY_SEARCH_SYSTEM32` 可约束单次加载的搜索目录，并指出 `SetDllDirectory` 会影响进程搜索路径且不是线程安全方案：<https://learn.microsoft.com/zh-cn/windows/win32/api/libloaderapi/nf-libloaderapi-loadlibraryexw>
- Microsoft `GetIfEntry2` 要求用 `MIB_IF_ROW2.InterfaceLuid` 或 `InterfaceIndex` 选择唯一接口：<https://learn.microsoft.com/en-us/windows-hardware/drivers/network/getifentry2>
- `MIB_IF_ROW2` 由 SDK 定义 current/permanent physical address、GUID、LUID、media/link 和 transmit/receive speed；`InterfaceIndex` 本身不应视作持久 identity：<https://learn.microsoft.com/en-us/windows-hardware/drivers/network/mib-if-row2>
- Npcap 要求先 `pcap_create`，在未 activation 的 handle 上配置参数，再 `pcap_activate`；activation 失败后 caller 仍须 `pcap_close`：<https://npcap.com/guide/wpcap/pcap_create.html>、<https://npcap.com/guide/wpcap/pcap_activate.html>
- `pcap_set_immediate_mode`、`pcap_set_buffer_size`、`pcap_set_tstamp_type` 都是 activation 前配置：<https://npcap.com/guide/wpcap/pcap_set_immediate_mode.html>、<https://npcap.com/guide/wpcap/pcap_set_buffer_size.html>、<https://npcap.com/guide/wpcap/pcap_set_tstamp_type.html>
- `pcap_datalink` 只能在 activation 后读取，且官方明确禁止假定任意 capture 都是 `DLT_EN10MB`，因此 Lockwire 必须显式拒绝非 Ethernet link type：<https://npcap.com/guide/wpcap/pcap_datalink.html>
- Npcap 总览明确指出 packet buffer timeout 不能保证 read 在期限内返回，因此 runtime deadline 不能等同于 `pcap_set_timeout`；应配合 nonblocking poll 和 monotonic absolute deadline：<https://npcap.com/guide/wpcap/pcap.html>

## Abstraction And Interface Proposal

### 1. 静态注册与运行绑定

`BackendRegistration` 只保留 backend id、interface version、mode、clock domain、capabilities 和接受 binding 的 factory。新增 immutable `ResolvedBackendBinding`：

- `backend_id` 与 `interface_version` 必须精确匹配 registration；
- `schema_id` 标识 owner-defined canonical configuration；
- `canonical_config` defensive copy，并用 `isocontent` domain-separated digest 钉住；
- `RunConfiguration` 显式持有并把 binding digest 纳入自身 digest；active session 不允许重新解析或切换。

非 native backend 可使用空配置的 static binding；native registration 不再捕获 `NativeLinkSessionConfig`，而是在 construct 时解析 exact binding。

### 2. 通用 TX/RX contract

- `BackendDriver::poll_fn(deadline)`、`LinkBackend::poll_rx(deadline~)` 和 `LinkSession::poll_rx(deadline~)` 统一使用同一 clock domain 的 absolute `DomainInstant`；domain 不同或 deadline 早于当前时间时 fail/立即无结果，绝不退回隐式 relative timeout。
- 新增 `RxObservation`，记录 payload、captured/original/logical length、timestamp、direction、backend sequence 和 `RxBufferProvenance`；所有字段在 adopt 前验证。
- `RxLease` 持有 observation，`read()` 继续返回 payload，`observation()` 提供完整 transport facts。
- `TxLease` 暴露 logical length、wire length、tailroom。Ethernet backend 以 `minimum_wire_octets=60` 在提交前补零（不含 FCS），logical payload 保持不变；空间不足时拒绝，不静默截断。
- trace 把 `TxCompleted` 改为 `TxAcceptedByBackend`，避免把 backend acknowledgement 误写成 wire completion。

### 3. Npcap owner-defined binding

Npcap binding 的 canonical record 至少包含 exact NPF GUID、expected current/permanent 6-byte MAC、interface LUID/index 辅助字段、link/media/speed facts、absolute `wpcap.dll`/`Packet.dll` 路径与完整 SHA-256、snaplen/promiscuous/read timeout/buffer/immediate/timestamp/filter 配置。解析必须拒绝：

- 空、相对、非目标 basename 或不同目录的 DLL path；
- 非 64 hex digest；
- current/permanent MAC 缺失、非 6 bytes、不相等或与 expected identity 不符；
- 非 `\\Device\\NPF_{GUID}` 的 interface、source-MAC override、非 Ethernet/link-down；
- registration/binding backend id、interface version 或 schema mismatch。

### 4. Windows 原生生命周期

- loader 使用 exact absolute wide path 和 `LoadLibraryExW` restricted flags，先加载 `Packet.dll` 再加载 `wpcap.dll`，验证 actual module path 与 declared digest；删除 `SetDllDirectoryA`、bare DLL load 和 per-call `GetModuleHandle`。
- `pcap_create` 后按固定顺序设置 snaplen/promiscuous/timeout/buffer/immediate/timestamp，activation 后要求 `DLT_EN10MB == 1`，再设 nonblocking/filter。
- interface identity 只使用 Windows SDK `MIB_IF_ROW2/GetIfEntry2`，不保留 handwritten adapter struct。
- 每个 handle 由一个 owner thread open/send/poll/close；跨线程只允许 future cancel seam。last error 使用 TLS，RX timestamp/length/sequence 放在 handle slot。
- open 的任意中间失败都关闭已创建资源；finish/abort/cleanup 可重复调用且只执行一次实际 close。

### 5. 本任务验证

采用 pure binding fixture、mock driver、deadline/domain negative test、lease padding/tailroom test、observation defensive-copy test、idempotent lifecycle test、source-token/function policy 和 all-target package tests。Windows native 编译只证明 SDK/FFI 边界可构建，不执行 `allow_live_open=true`，不触发 Npcap loader 或 interface open。

## 实现结果

- `lockwire/runtime` 已将静态 `BackendRegistration` 与 immutable `ResolvedBackendBinding` 分离；registration factory 只接受 exact backend/interface identity 的 binding，`RunConfiguration` 把 binding schema/digest 纳入运行 digest，并禁止 live backend 缺省绑定。
- runtime TX/RX seam 已统一为 caller-owned absolute `DomainInstant` deadline 与 typed `RxObservation`；RX 对 captured/original/logical length、clock domain、direction、sequence、buffer provenance 做 adopt 前校验和 defensive copy，late/domain-mismatched observation fail closed。
- `TxLease` 已分离 logical/wire length 与 tailroom；Ethernet backend 以 60 octets（不含 FCS）补零，trace 改为 `TxAcceptedByBackend`，只在实际 driver 接受精确 wire bytes 后记录，fault drop 不生成 accepted 事件。
- `lockwire/driver/native` 新增 strict `lockwire.native-link-session.v2` binding codec，固定 NPF GUID/LUID/index、current/permanent MAC、media/link/speed、Npcap 配置、exact same-directory DLL path 与 SHA-256；legacy bare Npcap open fail closed。
- Windows loader 已改为 exact wide path + pre/post-load SHA-256 + `LoadLibraryExW(LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32)`，进程内只允许钉住一组 loader identity；打开路径固定为 `pcap_create -> configure -> activate -> DLT_EN10MB -> nonblock/filter`。
- interface identity 只使用 SDK `MIB_IF_ROW2/GetIfEntry2`；Npcap handle token 带 generation 与 owner thread，handle 表及 RX metadata 读写使用 SRW lock，close 对同一 token 幂等；last-error 使用 TLS，RX metadata 为 per-handle。
- `provider_moonecat`、`provider_profinet`、embedded/backends 与 external runtime consumer 已迁移到新 binding/deadline seam；root facade 和公开 `.mbti` 已刷新。

## Audit And Validation

- fresh-eyes audit/review：最终 `PASS`，Critical/High/Medium/Low 均为 0。审计中修复了 fault drop 错记 TX accepted、accepted digest 未钉住 padding 后 wire bytes、pending/late RX 绕过 deadline/domain、DLL load 后 TOCTOU digest、QPC 乘法溢出、handle generation 溢出、binding UTF-8/GUID/LUID/path/NUL/media 校验不足，以及 handle metadata 未与 alloc/close 使用同一 SRW lock。
- `moon check --target all`：`PASS`，workspace 52 个既有 nested deprecation warnings、0 errors。
- `moon test --target all`：wasm `2975/2975`、wasm-gc `2975/2975`、JS `2976/2976`、native `3121/3121`。
- 定向验证：native driver native `85/85`；runtime 四目标各 `15/15`；native token/function/phase/FFI scan 四目标分别各 `6/6`、`5/5`、`6/6`、`6/6`；external runtime consumer wasm/wasm-gc/JS `710/710`、native `731/731`。
- `scripts/check-native-stub-catalog.ps1`：31 modules、49 declared/catalog/ledger C files，`PASS`；`scripts/check-package-boundaries.ps1`：82 packages、198 Lockwire sources、50/50 required generated interfaces、所有违规计数 0，`PASS`。
- `moon fmt`、`moon info`、`git diff --check` 与旧 loader/token source search 均 `PASS`。本任务没有枚举/打开网卡、加载 Npcap DLL、发送/接收 frame、连接设备或产生 pcap/timing/device evidence；Npcap 仍明确为 `Copied`，`TxAcceptedByBackend` 不等价于 wire completion。
