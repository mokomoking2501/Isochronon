# 真实 Backend、验证运行与 Assurance

本文定义 AR7 的目标架构。除“当前实现事实”和“首个验证目标”小节外，本文描述的是迁移终态，不能据此声称已经连接设备或取得 live evidence。

## 边界与原则

Lockwire 仍只负责“怎么跑”：帧/字节传输、时间、事件顺序、故障、场景、记录/回放和 backend 替换。PDO、SDO、WKC、EtherCAT SII、ESI、CiA 402、PROFINET 状态机、设备寄存器和工程模型不得进入 Lockwire。

真实运行闭环必须把下列问题分开：

- capability：实现能提供什么机制；
- runnable：本工程和本次配置是否解析为一个冻结的可执行输入；
- assurance：哪些外部证据支持哪个精确 claim；
- authorization：这一次运行是否被允许产生哪些外部副作用；
- truth：运行和独立捕获实际观察到了什么。

禁止用一个全局证据等级、`verified=true`、backend capability 或 UI badge 替代以上任一项。`BackendEvidenceLevel`、`RequiredEvidenceLevel` 和全局 `DeviceVerified` 不属于目标架构。

## 当前实现事实

截至 AR7V，Lockwire 已实现静态 `BackendRegistration` 与运行前冻结的
`ResolvedBackendBinding` 分离：live registration 必须取得 exact binding，binding 的
backend/interface version、owner schema、canonical config 和 digest 进入
`RunConfiguration`，active session 不再捕获或重解析 native config。通用 I/O seam 已
使用 caller-owned absolute deadline、`RxObservation`、TX logical/wire/tailroom 和
`TxAcceptedByBackend`；fault drop 不产生伪 accepted event，实际 accepted event 固定
driver 收到的完整 wire bytes。

Windows `native.npcap` 已在代码和 no-live/native compile tests 中完成 fixed absolute
DLL path + SHA-256、restricted `LoadLibraryExW`、loaded path 与 post-load digest、
`pcap_create -> configure -> activate`、`DLT_EN10MB`、nonblocking absolute deadline、
owner-thread handle、TLS error、per-handle RX metadata，以及 Windows SDK
`MIB_IF_ROW2`/`GetIfEntry2` 对 GUID/LUID/index、current/permanent MAC、Ethernet type、
physical medium、media connected/oper up 和 TX/RX speed 的 exact gate。Npcap 仍诚实
声明为 `Copied`，timestamp 是 Lockwire monotonic observation time，direction 未知时保持
`Unknown`。

AR7B2 已增加 bounded pcapng parser/correlation 与固定 host-tool/process contract；
AR7B3 已增加 IsoProject `VerificationRunApplication`、file/in-memory persistence mapping、
dumpcap streaming capture port，以及 Windows native no-shell process adapter。该 adapter
在 spawn 前后核对固定 absolute path、file version 和 SHA-256，使用显式继承 handle list、
空环境、job-object kill-on-close、有界 stdout/stderr 和 absolute monotonic deadline。

AR7B3 阶段的上述事实只证明 pure/no-live contract、C/FFI 可构建、fixture lifecycle
和 localhost Workbench projection。AR7V 随后对 fixed target
`windows-npcap.i226v-2` 实际打开“以太网 2”、执行 MoonECAT
`inspect-bus-identity`、由 dumpcap 捕获并由独立 verifier/tshark 交叉验证：同一 frozen
bundle 的 `lockwire.windows-npcap.link-io` 与 `moonecat.inspect-bus-identity` 两个
atomic scope 均取得 Passed assessment 和 Ed25519 claim。完整 digest 与现场限制见
[AR7V 实机证据](../research/ar7v-windows-moonecat-device-evidence.md)。这只证明该 exact
runnable/profile/单从站 topology/tool identity/run；不证明 cyclic、timing、zero-copy、
多从站、断线恢复或 production readiness。

ECAT2-V1B把AR7V中混合identity composition/verifier的私有host struct替换为独立
`workbench_server/fixed_npcap_target`。Lockwire现区分可表示offline的
`NativeNpcapInterfaceObservation`与只允许connected/non-zero speed的
`NativeNpcapBindingFacts`；existing live binding/open gate没有放宽。shared target只拥有exact
NPF/GUID/LUID/MAC、opaque link config、loader、binding/catalog和dumpcap/tshark identity，AR7V
identity与full-run使用同一`windows-npcap.i226v-2` truth，不含ESM/PDO/SDO/WKC/CiA 402语义。
preflight按固定顺序验证resolved loader/listing、读取SDK row、只读校验tool hash/version并生成可重开
canonical artifact；artifact固定`native-monotonic` observation time和
`adapter_opened/capture_started/frames_transmitted/live_evidence=false`。2026-08-26 fresh CLI观察
V1V0 fresh refresh再次确认ifIndex 10与固定identity/tool仍exact，但link为Disconnected/0 bps，因此只产生
`link-offline` rejection（artifact `4cb6f0bb94643024ad9edbee6655928375ced7ea92bc029c2c3e8c5ab492c861`），
不生成binding/catalog target，也不解除V1V blocker。

AR7M7 当时把 exact VT EX CA20 SafeOp project 接入同一
`VerificationRunApplicationEntry`：fresh request/permit 固定 runnable、operation、
resolved backend/config、target/effects 与 link/PDO/WKC 三个 atomic scope；operation port
只经 already-open Lockwire `LinkSession` 调 MoonECAT，独立 verifier 从 CAS 重开 exact
environment/result/trace/pcap 后调用 stack-owned verifier。该composition和CLI在AR7M7时可执行，
但AR7M7本身未打开NIC、启动capture、连接设备或生成SafeOp claim；P2-009/R4现已删除current
project/runner/verifier/CLI，以下内容只描述历史evidence schema。

AR7M7V 已在后续 fresh run 闭合该 exact hardware row：session
`ar7m7-136182921000000` 的 complete bundle
`e3f9ab137770f8de97ea0522668a83a0b0c848e6506d8d1af314b1050876f680`
保存 environment、MoonECAT result `.v2`、Lockwire trace 与 pcapng；independent
verifier/tshark exact join 4188 packets，并确认 1000/1000 LRD response payload 与
1000/1000 WKC。link I/O、SafeOp read-only PDO、WKC 三个 scope 分别得到 Passed
assessment 和 Ed25519 claim。完整 digest、失败演进和边界见
[AR7M7V 实机证据](../research/ar7m7v-moonecat-safeop-hardware-evidence.md)。

两次现场尝试随后在 exact online mapping gate 观察到设备活动 `0x1602/0x1a02` 与
activated ESI `0x1600/0x1a00` 不一致。AR7M8 因此只为该 VT EX CA20 SafeOp composition
显式选择 MoonECAT provider-owned 的 TwinCAT-like `PDO Assignment + PDO Configuration`
PreOp 下载；其他 composition 默认保持关闭。选择进入 frozen provider binding 及下游
runnable/target provenance，active run 不允许切换；CoE 命令和 readback 仍完全由 MoonECAT
拥有，不能进入 Lockwire 或通用 root config。

## 运行目的与准入

IsoProject application 定义两个不同目的：

- `VerificationRun`：在严格授权下产生候选证据，可以在没有既有 `VerificationClaim` 时启动；
- `ProductionRun`：执行业务用途，开始前必须同时满足适用 `AssurancePolicy` 和一次性 `RunPermit`。

Lockwire backend mode 仍只有 `Simulation`、`Replay`、`Native`；fault 是显式装饰器，不是第四种 mode。运行目的不是 Lockwire mode。

准入链为：

```text
ProjectRevisionRecord + BackendComposition
  -> ProjectInspection
  -> ActivatedProjectRevision
  -> RunnableRevision
  -> RunIntent(VerificationRun | ProductionRun)
  -> admission(AssuranceGrant when required + RunPermit)
  -> ExecutionSession
```

`RunnableRevision` 只冻结结构、implementation 和预算，不消费 permit，也不通过自身字段宣称已获验证。run admission 在任何外部 effect 发生前原子校验并消费 permit。ProductionRun 还验证 grant；VerificationRun 不把将要产生的证据当作前置条件。

## 外部副作用与 RunPermit

外部副作用是封闭 exact set：

```text
OpenExternalInterface
TransmitExternalData
MutateVolatileExternalState
MutatePersistentExternalState
DrivePhysicalOutput
InjectPhysicalFault
```

`RunPermit` 至少固定 run purpose、project/runnable pin、provider operation、resolved backend binding、target identity、允许的 exact effect set、有效期和一次性 nonce。permit 不代表 capability、evidence 或 assurance，并且不能由配置、历史运行或 UI 选择推导。

首个 target identity operation 只允许：

- `OpenExternalInterface`；
- `TransmitExternalData`；
- `MutateVolatileExternalState`。

它不得授权 persistent mutation、physical output 或 physical fault injection。capture 打开接口本身也属于 `OpenExternalInterface`，因此必须先消费同一个 permit 并取得 run lease。

不同 effect 的事实必须由其真正 owner 给出 witness：Lockwire 记录 lifecycle 和 I/O truth point，capture 记录外部 packet observation，stack-owned provider 记录具体 operation/协议结果。provider 自己报告成功不能单独形成 accepted claim。

## Scoped assurance

新的窄模块 `mokomoking2501/isoassurance` 只拥有：

- `AssurancePolicy`；
- `AssuranceAssessment`；
- scoped `VerificationClaim`；
- signed revocation/supersession；
- deterministic `AssuranceGrant`；
- canonical signature bytes、Ed25519 verification 和 trust decision。

它不得拥有协议解码、capture、filesystem、project、Workbench、NIC、tshark 调用或 private-key storage。第一版签名算法固定为 Ed25519；不建立 algorithm negotiation。测试 signer 产生的内容不得进入 accepted trust bundle。

assessment 是封闭状态：

```text
Passed | Failed | Incomplete | Untrusted
```

只有 `Passed` 可以签发 claim。claim 必须原子限定 scope、subject pins、operation、environment、artifact/blob digests、verifier identity、policy revision 和有效期。首批 scope 至少分为：

- `lockwire.windows-npcap.link-io`；
- `moonecat.inspect-bus-identity`。

一次 VerificationRun 可以让同一个 frozen bundle 支撑多个 atomic scope，但 request 必须在运行前显式固定 1..16 个 exact expected scope；verifier 必须返回完整、无重复的同一 scope set，每个 `Passed` assessment 分别签发一个 claim。不得用 aggregate/global scope、声明顺序、latest-wins 或重复 live run 代替这组原子事实。

identity claim 不授权 cyclic exchange。`AssurancePolicy` 对一组 exact claims 做显式匹配；不存在“最高等级”或 latest-wins。`AssuranceGrant` 是短期、确定性派生工件，只对 exact runnable、operation、environment 和 policy 有效。revocation/supersession 是 append-only signed record。

policy canonical schema v2 不把 runnable subject 放进 `ClaimRequirement`：requirement
只固定 claim operation、environment 和 verifier，policy 另行固定 admission
operation/environment。derive grant 时才把请求的 exact runnable digest 与每项 requirement
合成完整 claim scope，从而避免 `policy digest -> runnable digest -> policy digest` 循环。
wrong runnable/admission、missing/duplicate/unconsumed claim 或 disposition 都 fail closed；
superseded old claim 只有在 signed disposition 的 owner、policy、scope、时序和 exact
replacement 全部一致时才算已消费。

concrete policy 由 deployment/composition root 构造并可确定性重建，ProjectDocument 与
RunProfilePlan 只持有 exact `AssurancePolicyRef`。placeholder id/digest 不能作为
ProductionRun 输入。首个固定 target policy 为
`policy.moonecat.windows-npcap.identity` revision `1`，只允许 identity admission，
同时要求上述 link 与 identity 两项 atomic claims；它不授权 cyclic exchange。

有效 claim 强引用全部证据 blob。任一 blob 缺失、digest 错误或被 quarantine 都阻止新 grant。claim 固定的 blob 不得被 GC。

AR7C 已把该规则落实为 provider-neutral `isoproject/production_admission`。application
只消费 composition 显式提供的最多 32 个 exact claim/disposition digest，不按目录枚举或
latest-wins：先 resolve 每份 claim 的完整传递 graph，再重建 claim、assessment 与 signed
disposition，核对 node kind/domain digest/direct reference、Passed scope/policy/verifier/
artifact consistency 和 signature/time。随后派生 `AssuranceGrant`，以
`AssuranceGrantNode` 强引用 selected claims，执行 `admit_assurance(ProductionRun)`，并对
同一 runnable/provider operation/backend/binding/configuration/target/effect tuple 校验和
消费 one-time `RunPermit`。permit 校验通过后、消费前持久化 pin 所有 admitted claims，
使其完整证据闭包不被后续 GC 删除。immutable `ProductionAdmissionReceipt` 记录两种独立准入事实；
它不表示 provider operation 已执行或成功。

首个 concrete AR7C proof 从固定 AR7V file CAS 重开 link/identity 两份 accepted claims，
在不打开 NIC、不连接设备、不执行 operation 的情况下生成 policy digest
`7658529c90a8d2c295c70da0be36d07ec978639517b6a145840fd33a7faf34c4` 的 60 秒 grant，
消费单独 5 秒 ProductionRun permit，并产生 bounded Workbench read projection。它只证明
identity production admission seam，不把 identity claim 升格为 cyclic/timing claim。

## 独立 verifier

VerificationRun 的 runtime/provider 进程拥有 NIC 权限，但不得拥有签名私钥。独立 verifier executable：

- 不拥有 NIC 权限；
- 从 composition 固定的 artifact/CAS root 读取已提交工件；
- 通过 canonical stdin request 接收 artifact ID/digest；
- 输出 typed assessment，stderr 只用于有界诊断；
- 按 request digest 幂等；
- 可导入 stack-owned assurance decoder，但不导入 live runner；
- 只有在完整验证通过后访问独立保管的 signing key。

Workbench、runtime、provider 和 application server 都不能签发 claim。除固定的 dumpcap、tshark 和 verifier executable 外，主流程不 spawn project/provider CLI，也不执行 project 提供的路径或符号。

## Backend composition 与冻结绑定

必须区分：

- `BackendRegistration`：静态 implementation identity、interface version、机制与 factory；
- `ResolvedBackendBinding`：运行前解析的 interface、backend config、filter policy、DLL/tool identity 和 digest。

Project/composition 只按 provider `ExecutionRequirements` 选择 exact binding；删除 `RunnerBackendRoute[]` 和 provider 复制的 concrete backend 路由。`RunnableRevision` 固定 selected provider operation requirements digest 和 resolved binding digest。active session 期间不得重解析或切换；配置只允许运行前变化。

`ProjectDocument` 保持 provider-neutral。`ProjectRevisionStore` 持久化的不可变单元深化为 `ProjectRevisionRecord`：canonical document 加本 revision 实际选择的 provider asset closure、每项 digest 和 composition pin。额外未选 catalog entry 不进入 closure，也不能影响 activation 或 digest。

## Link I/O 语义

TX lease 显式区分：

- `capacity`；
- `logical_length`；
- `wire_length`；
- `tailroom`。

Ethernet backend 可以在有 tailroom 时原地把短帧补到不含 FCS 的 60 bytes。Npcap 当前和 AR7 目标第一版都必须诚实标为 `Copied`；只有具备 DMA、AF_XDP 或等价完整链路证据的 backend 才能声明相应 zero-copy 机制。

RX 不再只返回 `Bytes`，而返回 `RxObservation`，至少包含 captured/original/logical length、timestamp 和 clock domain、optional observed direction、backend sequence 和 buffer provenance。方向只能是 `Ingress | Egress | Unknown`；backend 不得捏造方向。

所有 receive 都使用调用者传入的 absolute deadline。backend 不得隐藏 `receive_timeout_ms`、扩大预算或把一次超时变成完整 action retry。

TX truth point 分开记录：

- `TxSubmitted`：runtime 把 frame 交给 backend；
- `TxAcceptedByBackend`：backend 调用成功返回；
- capture observation：独立捕获看到相同 canonical frame。

`TxAcceptedByBackend` 不是 wire-completed。一个 capture packet 可以同时支持 TX accepted 的外部关联和 stack-owned local-TX-echo 分类。

每个 native handle 由一个 owner thread 驱动。cancel token 可以跨线程发出，但禁止跨线程 close handle。loader/inventory 可全局 thread-safe；last error 和 RX metadata 必须是 per-handle 或 thread-local，不能使用 process-global last timestamp。

`finish`、`abort` 和 cleanup 必须幂等，总是尝试 close。cleanup 失败也必须产生 terminal `Incomplete`，不能遗失已经发生的 effects。

provider operation的execute、backend terminal和abort通过bounded
`VerificationOperationStepResult`原子返回零到16个content-addressed artifact及optional failure
detail。execute/reach失败时application先保留partial provider/trace artifact，再执行abort；abort
返回后port必须释放handle，即使同一result报告cleanup incomplete。application把全部可得artifact
写入同一frozen VerificationRun bundle并标记原stage或cleanup为`Incomplete`。`open_backend`在尚未
产生handle/evidence前失败仍使用typed exception；不得用exception-only路径丢弃已经形成的stack
terminal artifact，也不得把provider artifact和Lockwire trace合成第二种私有bundle。

current MoonECAT full-run adapter在打开session前生成immutable bounded cycle program。program
digest固定exact composition/runnable/operation/network-plan、cycle count与run nonce，并作为完整
Lockwire session identity进入`RunConfiguration.digest`；VerificationRun request与fresh one-time
permit同时绑定该configuration digest和session nonce。adapter再次核对actual running session、request、
consumed permit、mode、program和provider output-authority receipt，拒绝任一替换。provider-owned
safe-cycle完成或失败后返回P2-010 terminal artifact，LinkSession finish/abort独立返回Lockwire trace，
两者由上述multi-artifact lifecycle写入同一bundle。当前headless/CLI只覆盖deterministic simulation、
replay、fault和no-live Native contract；不启动Npcap、dumpcap或真实capture/device，不产生Passed
assessment/claim。
R3B2已用pre-listen exact revision、server-owned authority与独立`EtherCatVerifyRun`闭合Workbench
active-project gate、HTTP/UI和terminal read model；不能复用Production `StartRun`或把只读admission
projection恢复成permit。该路径当前仍调用上述no-live Native fixture，不打开Npcap/dumpcap/device。

## Windows/Npcap backend

AR7B 必须深化现有 `native.npcap`，不得新建重复的 `windows_npcap` backend。目标改造包括：

- 用 `pcap_create -> configure -> pcap_activate` 替代 `pcap_open_live`；
- 显式配置并记录 snaplen、promiscuous mode、read timeout、buffer、immediate mode 和 timestamp request/applied facts；
- activation 后要求 `pcap_datalink == DLT_EN10MB`；该名称表示 Ethernet link-layer header，不表示 10 Mbps，100 Mbps 接口仍使用它；
- fixed composition-owned absolute `wpcap.dll`/`Packet.dll` path 和 SHA-256；
- `LoadLibraryExW` restricted search，验证实际 loaded module path/digest；禁止 `SetDllDirectoryA`、bare `LoadLibraryA("wpcap.dll")` 和 bare `GetModuleHandleA`；
- one-time thread-safe symbol resolution；
- 使用官方 `MIB_IF_ROW2`/`GetIfEntry2` 按 GUID/LUID 读取 current/permanent MAC、link state、media/connect state、TX/RX speed；不再手写 `IP_ADAPTER_INFO` layout；
- 首次验证要求 6-byte current MAC 等于 permanent MAC，不提供 source-MAC override。

backend 只把重新观察到的 interface identity/MAC 作为 typed binding fact 提供给 stack-owned frame context，不提供 protocol-specific source-address policy 或 caller override。

## Stack-owned provider integration

具体协议栈拥有自己的 device profile catalog、instance binding、operation policy/result schema、wire decoder、capture filter 和 assurance decoder。主架构只依赖下列 provider-neutral contract：

- closed-world typed asset selection 和 exact per-revision closure；
- `DeviceProfile` 与 `ProviderDeviceInstanceBinding` 分离；
- `ExecutionRequirements`、operation policy 和 effect witnesses；
- typed result artifact schema；
- bounded operation、single absolute deadline 和 explicit retry/poll policy；
- stack-owned observation normalization/assurance decoder。

ProjectDocument、Lockwire、Workbench core/frontend 都不得解析具体协议 profile、设备 identity 或 capture payload。首个 Windows/Npcap/MoonECAT target 的 ESI、ordered topology、identity operation、echo 和 capture policy 已独立记录在 [AR7 Windows/Npcap/MoonECAT 验证目标设计](../research/ar7-windows-npcap-moonecat-verification-target.md)，不构成通用 architecture API。

### MoonECAT SafeOp/PDO 扩展

以下纵切是AR7M7V已提交artifact/claim的历史设计，不是current executable capability。
当时SafeOp/PDO纵切遵守stack-owned integration边界：MoonECAT拥有ESI projection、
CoE discovery、SM/FMMU 配置、PDO layout、WKC 计算、ESM transition、result schema 和
assurance decoder；root composition 只固定这些 public asset 的 identity/digest，并把它们
装入后续的 exact project revision、runnable 和 verification request。root、IsoProject 与
Lockwire 不读取 projection 内的 EtherCAT 字段，也不自行解释 PDO/SDO/WKC。

首个扩展目标固定用户 ESI `VT_EX_CA20_20250705.xml` 的 exact canonical projection、
physical position 0、station `0x1001`、SafeOp、4 ms 周期和 1000 cycles。它只允许
read-only TxPDO 观测；不进入 OP，不写 RxPDO/output，不启用 DC，不执行 reconnect，
也不进行 CiA 402 状态机或寄存器写入。配置或 asset 只能在运行前切换；active session
继续受 frozen binding 约束。

PDO startup 下载是 MoonECAT provider config 的可选项，而不是 Lockwire medium
decorator 或 IsoProject 通用协议字段。Assignment 与 Configuration 可独立选择、默认全关；
当前 exact VT EX CA20 SafeOp bundle 因现场 mapping mismatch 显式选择两项都开。MoonECAT
在 target planning 阶段验证 activated ESI 的 bounded command closure，只在 PreOp 写入所选
PDO object，随后仍以 online assignment/map exact readback 作为进入 SafeOp 的必要条件。

现场 trace 进一步证明，分段下载与 exact readback 已耗用原 15 s operation deadline，无法再
覆盖 process mapping、1000×4 ms 只读周期与 cleanup。AR7M9 因此把 runnable/request 固定为
30 s、permit 固定为 35 s。AR7M10 消除 trace O(n²) 后的 fresh run 又证明：1088 次 setup
transaction 加 983 个 cycle 已占用 8192 provider evidence events、约 20712 trace events 和
至少 4142 个 capture frame。AR7M11 因而把 exact SafeOp composition 固定为 12288 provider
evidence events、32768 trace events、8192 frames，并把 Lockwire verification capture 固定为
8192 packets/16384 blocks；30 s、16 MiB、2 ms 单事务上限和全部
zero-drop/full-consumption gate 不变。root 只通过 MoonECAT stack-owned factory 选择 evidence
容量，不重建协议字段。runner 和 independent verifier 都必须在副作用/assessment 前检查
exact runnable/capture/evidence budget 一致。

dumpcap 的 30 s `-a duration` 是 capture autostop，不得同时作为 Windows child process 与
pipe EOF 的零余量强杀时刻。AR7M12 将 capture/provider/ready deadline 继续固定为 30 s，
但为 process exit、stdout/stderr EOF 与最终 ISB drain 增加不可配置的 5 s finalize grace；
grace 不延长采集窗口或 provider operation。final exit 仍必须是 code 0、非 timed-out、双
stream complete，随后 parser 的 ISB zero-drop/no-truncation/full-consumption gate 才可通过。

验证结果至少分离为 `moonecat.safeop-readonly-pdo` 与 `moonecat.safeop-wkc` 两个
atomic scope。单次 WKC mismatch 必须保留为事实且使 WKC scope 失败，但 PDO 采集可继续；
连续 3 次 mismatch 才中止 operation。link I/O、PDO、WKC、DC 和 CiA 402 不得合并成
一个总线“已验证”结论。AR7M5 的 embedded bundle 本身只是 no-live composition asset，
不产生 permit、assessment、claim 或硬件能力声明。AR7M7 将该 asset 接入统一
VerificationRun lifecycle，但仍只证明 executable composition；只有 AR7M7V 的 fresh
exact artifact graph 才对 link/PDO/WKC 三个 scope 形成现场 assessment/claim。

SafeOp canonical result `.v2` 内嵌同一次 operation 的 bounded identity artifact。
MoonECAT external verifier 必须独立重开该 artifact，匹配 exact topology/policy/profile，
再将 identity effect TX digest 与同一 native trace 的前缀对齐，并从 WKC=1 APRD response
重组 16-byte SII raw identity；任何 digest、target 或 trace join 漂移都在 PDO/WKC
disposition 之前 fail closed。root 不读取或回传 `identity_result_digest`，且该前置 join
不会额外生成 identity scope 或复用历史 identity claim。

该一次性 operation 使用 operation-only project deployment：selected `TaskBinding` 仍固定
4 ms timing、2 ms deadline、link requirement、`native.npcap` backend 与 bounded budget，
但其 `protocol_role_binding_ids` 为空，因此编译出的 `RunProfilePlan` 不产生
`RunnerAssignment`。工程中仍保留 `ethercat-controller` protocol role，专用于证明
`ProviderDeviceInstanceBinding` 的 device/role/provider 所有权。SafeOp operation id 由
composition、后续 `VerificationRun` request 和 one-time `RunPermit` 单独固定；它不是
`RunnerAdapter`，也不能借零 assignment 规避持续协议任务必须显式 assignment 的规则。
project、asset 或 backend 只能在运行前重新解析；active session 固定原 runnable/binding。

## Capture 与 packet correlation

VerificationRun 同时拥有 backend 和独立 capture，并由一个 cooperative interface lease 约束。Windows 第一版使用 named mutex 协调 Isochronon runtime 和其 dumpcap child；这不是物理 NIC exclusivity。发现与 provider operation policy 冲突的外部 traffic contamination 必须使 assessment 失败或 incomplete。

host composition 启动固定绝对路径/digest 的 dumpcap，以 `-w -` 从 stdout 接收 pcapng。parser 读到 Section Header Block 和目标 Interface Description Block 后才报告 capture ready；stderr 只作有界诊断。capture budget 至少显式固定：

- 一个 interface；
- provider-owned fixed BPF；
- full snaplen；
- 最长 30 seconds；
- process/pipe finalize 最多额外 5 seconds，capture window 不延长；
- 最多 8192 packets / 16384 blocks；
- 最多 16 MiB；
- provider-specific packet shape/version policy。

BPF 文本属于 provider operation/capture policy asset，不进入 ProjectDocument 或 generic Lockwire config。Lockwire 只编译它并记录 canonical digest。

`lockwire/capture/pcapng` 是纯 parser，负责 bounded SHB/IDB/EPB、length、timestamp、drop/truncation 和 blob facts；stack-owned assurance decoder 负责协议 semantics。合法 capture 必须同时满足：valid pcapng、dumpcap 正常结束、零 drops、无 truncation/overflow、全部 packet 和 I/O trace event 被消费。存在未消费的合法额外 packet 或 event 也不得静默忽略。

packet correlation 使用 canonical frame bytes/digest、global capture ordinal 和 trace relation。direction 只是 optional supporting fact；歧义必须得到 `Incomplete`。capture clock domain 与 runtime monotonic/device clock 分开，未建立受验证转换时禁止跨时钟相减或排序，timestamp 只作辅助。timing claim 留给 AR7T。

固定字段/边界的 tshark 是额外交叉 oracle；stack-owned raw decoder 仍是 normative provider decoder。二者不一致时 assessment 为 Failed/Incomplete。tshark/dumpcap path、version 和完整 digest 由 composition 固定，禁止 shell 拼接。

pcapng 是独立 content-addressed capture blob，不是运行或 replay 的单一真相。`RunTraceArtifact`/`RunArtifactBundle` 保留运行 truth；由 capture 构造 ReplayArtifact 需要 trace、pcap 和显式 mapping，不能直接把 pcap 当 replay。

AR7B2 已落地 pure/no-live `lockwire/capture/pcapng`：bounded streaming readiness、单 section/interface parser、defensive capture/packet facts、provider-owned immutable BPF asset、固定绝对路径/version/SHA-256 及 domain-separated digest 的 host tool identity、无 shell typed process port、显式 trace-event/capture-ordinal correlation 与 trace+pcap+mapping 三重 pin replay artifact。AR7B3 的 `lockwire/capture/native_process` 实现该 process port，`isoproject/verification_run` 以 dumpcap stdout 流式等待 exact target IDB 并在退出后完整 drain；`--ifname` 未用于 physical capture，因为本机 dumpcap help 明确它只适用于 pipe capture。AR7V 已闭合 fixed tshark/verifier concrete composition 和真实工具 success path，并要求 child process exit 后在 bounded deadline 内 drain stdout/stderr 到真实 EOF；测试仍保留 fixed-identity、pipe lifecycle 与 fake pcapng 的 fail-closed 覆盖。dumpcap 当前把系统与自身 drop 聚合进必需的 `isb_ifdrop`，因此 parser 要求该字段存在且为零；optional `isb_osdrop` 出现时也必须为零。

## 生命周期与失败工件

live verification 的固定顺序是：

```text
validate grant when applicable
  -> validate exact RunPermit and durable session nonce
  -> acquire cooperative run/interface lease
  -> re-check trusted clock/session and atomically consume RunPermit
  -> start capture
  -> sample environment
  -> wait capture ready
  -> open backend
  -> execute provider operation
  -> reach backend terminal and close
  -> finalize capture
  -> commit immutable RunArtifactBundle and capture blob
  -> invoke independent verifier
  -> append assessment and optional signed claim
```

permit 消费前拒绝只写 authorization audit，不伪造 run artifact。application 在 lease
前后都检查现有 journal session，且 session identity 等于 permit nonce；因此重启后重建
同 nonce permit 也在任何外部 effect 前 fail closed。permit 一旦消费，任何 execution、
cleanup 或 bundle freeze 前 persistence 失败都必须提交 `Incomplete` terminal bundle。
host crash 不恢复 live session；lease 被释放/过期，原 permit 不可重用。

assurance assessment/claim 在 frozen run bundle 之后单独 append，禁止改写 bundle。verifier
拒绝、输出不匹配或不可用时 append 独立 `Incomplete` assessment，而不是把已冻结的
execution bundle 改写成另一 digest；只有 `Passed` assessment 才能进入 optional claim
issuer。corrupt CAS blob 被 quarantine；不得用同一 digest 覆盖“修复”。

## 文件存储

仍只有三个领域持久端口：`ProjectRevisionStore`、`RunJournalStore`、`ArtifactStore`。基础文件系统实现必须支持：

- immutable `ProjectRevisionRecord`；
- checksum-framed append journal；
- content-addressed blobs、assessment、claims 和 revocation；
- staging -> flush -> commit visibility；
- crash recovery、pin-aware retention/GC 和 corruption quarantine。

atomic rename 可以作为平台优化，但不能是唯一正确性前提；SQLite 只能是可重建索引，不是第四个 truth。live run 前预留本次预算，运行中不做 GC。

当前 file adapter 使用 immutable staged parts + 最后 flush 的 checksum commit marker；
marker 同时固定 operation attributes 和每个 part checksum。`StorageFileSystem` 是
infrastructure capability，不计入三个 domain store。Memory implementation 用 durable
snapshot/fault injection 覆盖 embedded/basic-filesystem power-cut contract；native host
directory implementation 对实际文件执行 flush。recovery 只报告并 quarantine，不自动
恢复 live。claim graph resolution 是新 grant 前的 fail-closed storage gate，claim pin 与
run artifact 分别作为传递/永久 GC root。

## Headless application 与 Workbench

`VerificationRunApplication` 属于 IsoProject application layer，并被 CLI 和 Workbench
通过同一 `VerificationRunEntryPoint` 直接调用。它固定 admission、capture、environment、
backend/provider、cleanup、bundle、verifier、assessment 和 optional claim 顺序；provider
wrapper 只接受已经消费且逐字段匹配的 receipt，不再拥有 permit consumption。Workbench
server 不 spawn provider CLI，不重新实现 lifecycle、capture、verifier 或 claim policy。

operator-facing native live executable 的 argv dispatch 也是运行前安全边界。fixed `ar7v`
只把零个用户参数解释为 live execute；assessment/bundle inspection 只接受各自 exact flag 加
一个非空 digest。unknown、缺值、额外、重复或混合参数必须在读取 host clock、打开 CAS、
构造 session/permit/target、spawn capture/verifier 或打开 NIC 前拒绝。CLI 形状 gate 不能替代
内部 exact permit，也不能靠宽松 option lookup fallback 到 live operation。历史fixed `ar7m7`
SafeOp executable只接受零个用户参数；P2-009/R4已删除该binary和SafeOp verifier branch，
current tree不提供兼容alias或重跑入口。

V1B的`fixed_npcap_preflight`是独立no-open CLI，只接受无参数或`--help`。unknown、extra、
interface、project path、upload或execute形状都在host observation前拒绝；默认命令即使得到Ready也只
返回preflight artifact，不创建permit、不调用`pcap_create`、不spawn dumpcap/tshark、不发送frame。
Rejected返回non-zero并保留typed issue，不能fallback到`ar7v` live execution。

Workbench 分别显示 configured、permit、capture、run、assessment、claim、grant 和 artifact 状态，不合成为全局“verified”绿灯，也不提供绕过 permit/grant 的 override button。provider-specific detail 通过编译期注册的有界 projection 显示；frontend/core 不解析具体协议。

E5V 的现场显示不形成第二个执行入口。deployment 固定一个 immutable AR7VF snapshot
descriptor；composition 只读重开 exact CAS graph，重新校验 authorization、bundle、
evidence、assessment、claim、grant 和 trace/pcap correlation，再投影 Verification v3。
server 只允许启动前选择 `none` 或 `ar7vf-fixed`，不接受项目路径、任意 digest、latest
lookup、上传、重跑、签名或 admission。AR7C historical grant 在该 projection 中保留
issued/expiry，但没有同进程真实 receipt 时 Production Admission 必须保持
`not-observed`。

所有 binding/config 切换只允许运行前发生。project replacement 不影响 active session。

## Embedded、PROFINET 与 802.1AS

嵌入式目标是 headless runtime，使用相同 canonical artifact 和基本文件系统，不要求 Workbench 常驻。设备在运行前预留空间，运行中不 GC；生产用途导入 trust bundle、scoped claims、policy，并仍需本机一次性 permit。内部 trace 不是独立 wire evidence，AR7EV 需要外部 TAP/capture/hardware truth point。

MoonECAT integration 最终位于 `MoonECAT/isochronon_provider`；PROFINET integration 位于 `profinet_master/isochronon_provider`。CANopen、Modbus、Zenoh 同理归各自 stack module。实验阶段不保留根 `provider_*` compatibility re-export。

IEEE 802.1AS/gPTP 可以位于 Lockwire Ethernet/time-sync 子系统，但其真实 timestamp、servo、BMCA/port state 和 measurement assurance 是独立 AR7T。不同 clock domain 没有受验证转换时不得产生 timing/latency claim。60802 和 PROFINET TSN profile 继续位于各自 provider/profile。

## 迁移与非声明

AR7 按一任务一提交拆分 assurance/file store、Npcap hardening、MoonECAT profile/provider integration、VerificationRun application/capture/verifier、真实设备证据、ProductionRun gate、embedded、PROFINET 和 802.1AS。breaking migration 不保留 `Legacy`、`V2`、`#deprecated` 或根 provider re-export。

AR7V 只允许对 `windows-npcap.i226v-2`、exact identity runnable/profile/单从站 topology
和该次 artifact graph 声明 link/identity 两个 atomic scope 已通过。AR7M7V 只允许对同一
target、exact SafeOp operation-only runnable 和另一份 fresh artifact graph 声明 link I/O、
read-only PDO、WKC 三 scope 已通过。即使已有这五个 scoped claim，仍不得声称：

- 任意 provider connected、完整 runtime verified 或跨 target 的 device identity；
- 多从站 topology、OP/RxPDO/output、DC、通用 mailbox/SDO 或 drive control verified；
- 4 ms 周期精度、jitter/deadline 或 SafeOp PDO 到 Object Contract/CiA 402 语义的动态 verdict；
- wire-completed TX、零丢包以外的缺席结论；
- DMA/AF_XDP/end-to-end zero-copy；
- timing、hardware timestamp 或 802.1AS accuracy；
- 现场断线恢复、互操作认证或 production readiness。

AR7EV/AR7PV/AR7TV 等 target 仍必须各自取得 exact evidence；AR7V/AR7M7V claim 不能解除
它们的 hardware blocker。
