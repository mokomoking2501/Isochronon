# EtherCAT 与 MoonECAT MainDevice 产品闭环

本文定义 Isochronon 中 EtherCAT MainDevice 的目标产品边界。它落实 2026-08-05 已接受的 Q1–Q63 裁决，并受 [ADR-0010](../adr/0010-ethercat-master-product-closure.md)、[ADR-0011](../adr/0011-etg1500-main-device-module-ownership.md) 与 [ADR-0012](../adr/0012-ethercat-configuration-pipeline-and-class-baseline.md) 约束。

当前实现和硬件证据不得从本文的目标描述反推。当前事实见 [能力基线](../status/current-capabilities.md)，执行顺序见 [迁移计划](../migration/architecture-reset.md) 和 `TASKS.md` 的 ECAT2 task tree。

## 完成定义

“完成 EtherCAT”不是全局布尔值，必须分成三层：

1. **Base MainDevice Closure**：以 ETG.1500 Master Class B v1.0.0 requirement set 为最低 implementation baseline，在唯一 production path 上闭合 ENI-driven network plan、network observation/compare、完整 ESM、双向 PDO、Slave-to-Slave copy、基础 CoE/SDO、capability-gated DC、故障停止/恢复、trace/replay 和 Workbench 控制面。
2. **EtherCAT Optional Capability Pack**：FoE、EoE、SoE、ETG.1510 diagnosis interface、ETG.1700 TSN、FSoE、EtherCAT P 等分别选择和交付；ETG.1500 Motion Control/Cable Redundancy 等正式集合只称 versioned **ETG Feature Pack**；Linux、embedded、true zero-copy 是独立 platform/transport track。它们不阻塞 Base MainDevice Closure。
3. **Scoped Evidence**：按 backend、NIC、topology、device profile、operation、environment 和 artifact graph 分别声明 assurance。不存在全局 `EtherCATVerified`、`DeviceVerified` 或 `ProductionReady`。

Base MainDevice Closure 只表示目标 product surface 的 implementation、测试和指定 acceptance 已闭合。它不自动表示 ETG conformance、任意设备、任意 backend、任意周期或认证环境已经验证。

## ETG.1500 baseline 与规范版本

Base 使用 ETG.1500 D(R) 1.0.2 中定义的 **Master Class B v1.0.0** requirement set 作为最低 implementation baseline；文档 revision 与 class version 是两个独立 identity，不得用 document revision 代替 class version。[Class B baseline matrix](ethercat-main-device-class-b-matrix.md) 对每项记录 `required | selected | not-selected | optional delivery pack`、实现 owner、测试与 evidence。

该 baseline 只安排 framework implementation，不把 Isochronon/MoonECAT 或任一 host/embedded release 预先分类为 Master Class B。ETG.1500 明确把 Class B 定位为资源不足以满足 Class A 的最小 MainDevice class；具体 release/device 只有在 exact target、class version、适用 requirement、test/environment 和声明理由全部固定后才可讨论 classification。matrix 闭合最多证明 internally traced baseline implementation；任何 Class B `conformance` 用词还要求 exact CTT/tool/version/environment 下 fresh applicable EtherCAT Conformance Test Tool in-house pass，official ETC certificate 与 third-party interoperability 继续独立。

feature 301 选择 **ENI reading**，不选择 online configuration。full ETG.2100 ENI import 使 conditional feature 101 Service Commands 和 503 Complete Access 提升为 `Required`。MainDevice 启动时继续执行 302/303/305 所需 network observation/compare，但这些读取不生成第二份 network configuration。segmented transfer、SDO Info、explicit device identification 和 sync-window monitoring 等 `should` 项是本 baseline 明确选择的 `Selected` capability；未选择的 `should` 必须在 matrix 记录理由。Class A、具体 release classification、official conformance test/certificate、第三方 interoperability 和 optional delivery pack 继续独立。

## 所有权与唯一生产路径

生产调用链固定为：

```text
CLI / Workbench adapter
  -> IsoProject headless application
  -> exact RunnableRevision + grant when required + one-time RunPermit
  -> Lockwire BackendRegistration / ResolvedBackendBinding / LinkSession
  -> MoonECAT Isochronon Provider Integration
  -> MoonECAT MainDevice Core
```

下列边界为强制要求：

- Lockwire 只拥有帧和字节传输、时间、事件顺序、故障计划、场景、trace/replay、资源预算和 backend lifecycle。
- MoonECAT Configuration Function 拥有 exact ESI/SCI、optional SII 和 engineering-intent→ENI generation；`EtherCAT Network Plan Compiler` 拥有 activated ENI→`EtherCatNetworkPlan` lowering；`datalink` 拥有 frame/PDU/address/WKC/register/SM/FMMU wire truth，`mailbox` 拥有protocol-neutral envelope/channel，`coe` 拥有CoE service语义；MainDevice Core只拥有ESM/PDO/DC执行编排、network observation和typed stack result/terminal facts。
- IsoProject 拥有 project activation、runnable、permit/grant admission、execution session、artifact lifecycle 和 headless use case。
- Workbench 只是 typed adapter，不打开 NIC、不执行协议状态机、不形成第二份 mutable truth。
- `profile_cia402` 等 profile 拥有对象意义和控制状态机；MoonECAT 只提供 address/layout/codec 与 observed protocol facts。

MoonECAT MainDevice 只接受 already-running `EtherCatLinkPort`：提交 exact frame、按 absolute deadline poll、按 absolute instant wait。该 interface 不含 `open_`、`close`、Clock/sleep、FileAccess、interface selector、backend catalog 或 buffer-pool lifecycle。Lockwire adapter 与 deterministic fake 是两个真实 adapter；MoonECAT 自己直接打开 Windows/Linux 网卡的 CLI/backend 不属于目标 production release surface。`006P4` 已删除 `hal.Nic` lifecycle、`MasterConfig.interface_name`、MoonECAT FramePool/ZeroCopy/clock/file 与重复 native backend/capture/evidence path，不保留兼容 alias；`006P5` 已把唯一 compiler/types 迁入 final `network_plan`，`006P6` 已把 general ENI executor迁入 final `main_device` 并接上 provider；`006P7` nested commit `f51963f` 已 breaking 删除 legacy `runtime/protocol/hal/cmd/main/plugin` facade、provider v1 executor/result 和 `legacy_runtime_compatible`，旧路线图/申报书/SII在线方案只保留为历史研究快照。

## MoonECAT 深模块与依赖方向

目标 package seam 固定为：

```text
engineering/device_description (ESI | SCI bundle)     engineering/sii
              │                                             │
              └─> device_profile                             │

engineering/configuration_tool (optional) ───────────────> engineering/eni

coe ──> mailbox ──> datalink
foe/eoe/soe/aoe/voe optional delivery packages ──> mailbox

network_plan ──> engineering/eni + device_profile
                 + datalink + mailbox + coe
                 + typed project/link requirements

main_device/link_port
main_device ──> main_device/link_port + network_plan + datalink + mailbox + coe
isochronon_provider ──> network_plan + main_device + main_device/link_port
                        + Lockwire LinkSession
```

- `engineering/device_description` 用一个 bounded `DeviceDescriptionBundle` interface 区分 ESI 与 SCI。ESI 可以显式引用 exact module/dictionary/diagnosis companion closure；SCI 是 fixed、self-contained configuration，但仍必须声明 exact matching ESI identity/pin，且不得引用这些 companion。二者均禁止任意路径、fallback 和未消费 companion。`device_profile` 保留 closed-world candidate→preview→activate typed projection catalog。
- `engineering/configuration_tool` 是可选 ENI generation module；Base 不选择 online configuration。`engineering/eni` 只拥有 bounded ETG.2100 schema-v1.7 document/candidate。`network_plan` 从 activated ENI 和 exact profile/project/link requirements lowering runtime plan；它不从 live SII scan 生成配置。host 可解析 XML，embedded 只消费 canonical activated asset/precompiled plan。
- `datalink` 隐藏 frame/PDU/address/WKC/register/SM/FMMU wire complexity；不拥有 link lifecycle。
- `mailbox` 只拥有 protocol-neutral header/type/error、SM geometry、`MailboxClientChannel` 和 dispatcher；不拥有 SII parser 或 CoE/FoE/EoE/SoE。
- `coe` 只拥有 typed bounded codec 和 resumable SDO/Info/Abort/Emergency machine。
- optional application protocol package只在运行前 selected catalog 中注册自己的 typed
  plan-fragment compiler/executor；Base `network_plan` 不 import 全部 optional implementation。
- `datalink`、`mailbox`、`coe` 分别拥有自己被 executor 消费的 immutable plan fragment；`network_plan` 只聚合，不复制三套 DTO。
- `main_device` 只消费 plan/link port，拥有 ESM/PDO/DC/mailbox scheduler、network observation、safe stop 与 cleanup。006B–006E 是内部状态 slice，不增加 public executor facade。
- `isochronon_provider` 只拥有 operation/manifest、typed project/link requirement translation、Lockwire adapter、result normalization 和 assurance decoder；不得实现第二套 Configuration Function、plan compiler、ESM/PDO/CoE engine。

截至root R4，frame/PDU/address/WKC/register/SM/FMMU、唯一mailbox channel/dispatcher、
resumable Base CoE machine、network-plan v4、final MainDevice ESM/PDO/DC/multi-device recovery和
provider-owned Lockwire adapter均已归入final owner。旧public runtime/provider-v1/protocol/hal/CLI
facade及历史SafeOp r2 executor/project/runner/verifier/CLI已breaking删除；current catalog只保留
identity r1与final run-cyclic r5/result v4。旧SafeOp artifact/claim仅由generic CAS和显式`Historical...`
固定字节decoder只读，不构成current operation capability。

## Provider operation taxonomy

不得把所有行为压进一个字符串命令或万能 `run`。首批 stack-owned operation 至少包括：

| Operation family | Purpose | Typical effects |
| --- | --- | --- |
| inspect bus identity | 读取有序 topology 和 exact identity | open interface、transmit frame、volatile device mutation |
| commission network | 读取/比较/按显式策略写 station、mailbox、PDO/DC config | transmit frame、mutate device configuration |
| run cyclic | 完整 ESM、process image、PDO/WKC、可选 DC、受控 cleanup | `TransmitExternalData`；RxPDO 时另含 `DrivePhysicalOutput` |
| diagnose | AL、DL counter、error register、topology 和 runtime facts | transmit frame |
| mailbox transfer | typed SDO/SDO Info/Emergency；optional capability pack 可增加 FoE/EoE/SoE | read 或显式 write effect |

每个 operation 必须拥有独立 identity、policy、bounded input、effect set、result schema、capture filter、assurance decoder 和 cleanup contract。CLI 与 Workbench 必须调用相同 application entry，不 spawn provider CLI。

当前实现已把这些字段收敛为 MoonECAT-owned immutable
`ProductionOperationContract` 与 closed `ProductionOperationCatalog`。catalog 当前只宣告
`inspect-bus-identity` r1 和
`moonecat.run-cyclic` r5 / `moonecat.run-cyclic-result.v4`；其七个protocol assurance scope已分离
ESM/OP、Base CoE、RxPDO、TxPDO、WKC、DC register configuration与DC register lock。family enum只是封闭路由词汇，
不等于 capability。root composition 持有 exact contract，provider manifest、composition 和
runnable provenance 固定其 digest；requirements/budget 在运行前核对，result schema、capture
filter、assurance scope 和 cleanup 只从该 contract 投影。nested 六成员 effect enum 必须通过
root exhaustive typed match 映射到 `OperationEffect`，禁止 label/string fallback。CLI、
VerificationRun、ProductionAdmission 与 RunPermit 都使用 immutable target 的同一 effect
projection；catalog 变化只能产生新 composition/runnable，不能热切换 active session。

root `ECAT2-R2`现在只通过provider-owned
`vt_ex_ca20_20250705_full_run_plan_template()`建立独立full-run revision/manifest/runnable closure：
ProjectDocument固定exact profile/provider、4 ms task/link和四个运行前preset，template再以canonical
ProjectRevisionRecord digest编译同一immutable network-plan v4。Simulation、Replay、
Fault-over-Simulation与Native选择产生不同Runnable/composition digest，但共享同一project、asset、
manifest、operation和network-plan truth。该bounded run-cyclic r5仍作为operation-only task，
不伪装成持续RunnerAdapter；没有LinkSession、RunPermit、output authority、grant或execution。
root只核对template/plan/result/provenance identity，不读取或重建ESI/SCI/SII/ENI/PDO/SDO/WKC/
AL/DC/CopyInfo。历史SafeOp r2 artifact/assessment/claim graph保持CAS只读且不重签；其current
project/manifest/runner/verifier/API已经删除。

root `ECAT2-V1D`继续只消费该template持有的opaque `ProviderBaseCoeReadProbe`。asset bundle、
provider manifest v3/revision 3、composition与`MoonEcatFullRunProgram`都显式固定probe digest；program
只允许等于provider completion budget的exact 8-cycle execution。operation adapter把descriptor原样交回
MoonECAT的single-program executor，root/Workbench不构造或读取SDO index、subindex、payload与预期值。

root `ECAT2-R3B1`在该closure上新增唯一full-run VerificationRun operation adapter，但不新增
EtherCAT语义owner。caller先从exact composition构造immutable `MoonEcatFullRunProgram`；program
canonical digest固定composition/runnable/operation/network-plan、bounded cycle count和run nonce，
并完整进入Lockwire session identity。因此actual `RunConfiguration.digest`、request和fresh consumed
permit共同固定同一program，任何mode/session/config/program substitution都在provider effect前拒绝。
permit消费后root只把already-running `LinkSession`与single-use output authority交给MoonECAT
provider-owned bounded safe-cycle seam；成功与协议失败均保留P2-010 terminal artifact，finish/abort
另保留Lockwire trace，全部进入同一VerificationRun bundle。Simulation、Replay、Fault-over-Simulation
和no-live Native fixture共用这一entry；Native fixture不打开Npcap、不连接设备，所有live/runtime/
physical-output/wire-timing事实保持false。R3B2把同一entry接入显式`EtherCatVerifyRun`，但只允许
server在listen前选择exact operation-only revision并持有fresh launch closure；client只能提交expected
pins，不能从只读ProductionAdmission projection、client permit/grant或Production `StartRun`反推
VerificationRun authority。request id与返回session均一次性；terminal mismatch仍保留bundle evidence。

## 工程输入与 EtherCatNetworkPlan

一个 ProjectRevision 可以声明多个 `EtherCatBusInstance`。每条 bus：

- 绑定一个 exact link requirement/backend selection；
- 持有有序 `ProviderDeviceInstanceBinding` 集合；
- 每个实例固定 physical position、configured station address、vendor/product/revision、optional serial、exact profile pin 和 project role ownership；
- 可以声明编译时 optional/Hot Connect group，但不得允许运行中 process-image offset 漂移。

规范配置流水线分成两段：

```text
DeviceDescriptionBundle (ESI | SCI) + optional SII + engineering intent
  -> optional EtherCAT Configuration Function
  -> ENI candidate / preview / activation
  -> EtherCAT Network Plan Compiler + exact project/profile/link requirements
  -> immutable EtherCatNetworkPlan
  -> MainDevice Core + already-running EtherCatLinkPort
```

Base 从 activated ENI 开始；前一段 Configuration Function 可由 Workbench、厂商工具或外部工具提供，
但不得绕过 ENI seam 直接把 ESI/SII/live observation 变成 active plan。输入真相分工如下：

| Input | Role |
| --- | --- |
| ESI bundle | bounded provider-owned device-type capability asset；root ESI 可包含多个 model/revision，并带 exact companion closure |
| SCI bundle | 与 ESI 共用 schema但表示 fixed SubDevice configuration；self-contained、不可再编辑、必须带 matching ESI pin，不是 ESI alias |
| SII | SubDevice EEPROM/interface 的 observed/offline typed facts；full decoder服务 optional online Configuration Function，不能与 ESI metadata 或 ESC register image 混为一物 |
| ProjectRevision | 用户已激活的工程意图和实例/topology 声明 |
| ENI | 完整、bounded、digest-pinned 的 ETG.2100 network-configuration candidate；必须 preview/activate，不因文件存在自动成为 runtime truth |
| EtherCAT Network Observation | 现场 topology/identity/config/EEPROM facts 和 diff；不自动修改 ProjectRevision/ENI/plan |
| EtherCatNetworkPlan | Network Plan Compiler 从 activated ENI lowering 的 immutable runtime truth |

`ConfigurationModel` 与 `engineering/eni_summary` 仍只保存 identity 和 SM/FMMU/PDO/DC count summary，其正式名称只能是 ENI validation summary，不能作为 full ENI import、boot/run 或 plan-completeness 证据。MoonECAT `engineering/eni` 已独立消费 local ETG.2100 V1.0.3/schema V1.7/sample，保存完整 `Master/Slave InitCmds`、`Cyclic`、`ProcessImage`、SM/FMMU service commands、`PollTime/StatusBitAddr`，并以 bounded canonical asset 和 candidate→preview→activate 拒绝 unknown/duplicate/misplaced/overflow/unconsumed entry；`cmd/eni_json --kind eni --canonical` 只是 host file adapter。`006P5` 的 final Network Plan Compiler 已把 exact activated closure 编入 immutable plan，`006P6` final MainDevice已执行general plan，`006C`进一步固定immutable mailbox service plan和internal input隔离；summary 没有升级入口。

`EtherCatNetworkPlan` 必须固定并 digest：

- bus/device topology 和 identity policy；`PreviousPort` 是 bounded candidate list，不是四条上限，
  不同前序设备可以使用同名 A-D port，runnable plan 必须解析唯一 selected endpoint；
- ENI `Master:Info` exact destination/source/effective EtherType（缺失时固定 ETG.2100 default `0x88A4`）与 resolved link MAC/type/MTU requirements；mismatch 产生新 ENI/revision 或 fail closed，不静默改写；
- station address strategy 的最终结果；
- mailbox、SM/FMMU 和 PDO assignment/configuration；
- process-image offsets/slices；
- global/per-device/per-transition `InitCmds` 全序，包括 global `BeforeSlave=true`、device commands、
  global `BeforeSlave=false` 三阶段，及 `Requires`、command-specific physical/logical address、
  Data/DataLength exclusive shape、expected WKC（ENI `Cnt`）、Retries、Validate/mask/timeout 和
  deadline；该 expected WKC 不得与 mailbox service `Cnt` 混名；
- CoE InitCmd typed closure；未选择 FoE/EoE/SoE/AoE/VoE/Hot Connect/multiple-task capability 的 ENI 即使能 parse，也必须在 activation 拒绝相关 active content；
- Cyclic frame/command/state/task restriction、ProcessImage、feature 1201 `CopyInfo` directed bit-slice
  graph 和 per-datagram expected WKC；optional `Cyclic/CycleTime` 存在时按 μs 与 project exact
  match，缺失时由 project cycle 唯一补足并记录 provenance；
- ESM target/rollback、safe output policy、watchdog；
- FreeRun/DC mode、cycle、deadline、SYNC0/shift/reference clock；
- mailbox SM address/length、inbox service policy、arbitration、resource limits、trace policy
  和 cleanup budget。inbox policy 只能是 ENI/project 明确选择的 `PollTime` 或
  `StatusBitAddr`；active run 不根据当前负载或设备响应临时切换。

candidate 必须经过 preview 和 explicit activate。active run 固定原 plan；project、DeviceDescriptionBundle、ENI、backend、mapping 或 topology 变化只能产生新 revision/runnable。Network Observation mismatch 只能阻止运行或形成新 engineering proposal，不能原地修补 plan。

## Device-description/ENI command 与配置下载

ESI/SCI/ENI 中的 command 不是任意代码执行入口。Configuration Function 只能把 selected、bounded command 生成到 ENI；Network Plan Compiler 再按 transition stage、global-before/device/global-after order、`BeforeSlave`/`Requires`、object family、payload shape、count、timeout 和 total budget 验证 activated command closure。MainDevice 只执行 plan 中的 typed closure。

PDO Assignment/Configuration 保留四种 pre-run immutable selection：Preserve、Assignment、Configuration、Both。任何下载后都必须 online exact readback；缺失、重复、越界或 mismatch 阻止进入目标 ESM state。

应用对象、drive enable、firmware update 或厂商私有 destructive write 必须由独立 typed operation/effect 授权，不能因为 XML 中存在 command 就自动执行。

## ESM、输出安全与 cleanup

Base MainDevice 必须支持 Init→PreOp→SafeOp→OP 和受控 OP→SafeOp→PreOp→Init。SafeOp是ESM
阶段与safe-output gate，不再额外暴露一套SafeOp-only verification operation。

写 RxPDO/output 时：

1. generic one-time `RunPermit` 的 exact effects 必须包含
   `DrivePhysicalOutput`；不得新建协议私有权限旁路。
2. 进入 OP 前先装载 project-declared safe output image。
3. mapping、state、watchdog 和连续 WKC 未稳定前保持 safe image。
4. 显式 arm 后才在 cycle boundary 接管 controller output。
5. MoonECAT 不自动执行 CiA 402 controlword/mode/target sequence；该 sequence 属于可选 profile/controller。

link loss、WKC mismatch、AL error、deadline miss、DC unlock 和 mailbox exhaustion 必须分类。故障响应先切 safe output，再按 policy 进入 SafeOp/PreOp/Init；不得静默继续或透明恢复旧输出。

停止顺序固定为停止应用输出、提交 safe image、退出 OP、deactivate DC、状态回退、关闭 LinkSession/capture、提交 terminal artifact。cleanup 失败必须是 `Incomplete`。reconnect 必须重新 lease、scan、validate、取得 fresh permit 并显式 re-arm，禁止旧 session 自动恢复 output。

同一 physical bus/NIC 只有一个 active owner。diagnosis 和 mailbox 通过同一 provider session scheduler 执行，不能另开竞争 transport。

## Cyclic PDO 与 WKC

MoonECAT compiler 根据 process image 产生 immutable LRD/LWR/LRW 或 bounded multi-datagram schedule。active run 不使用启发式切换。

- 一条 bus 只有一个 canonical process image；device/task 使用 immutable bounded slice。
- controller output 在 cycle boundary 原子采样；完整且通过 shape/WKC gate 的 input 在 cycle 后原子发布。
- expected WKC 按每个 datagram 的 command、addressed FMMU 和 direction 计算，不用 slave count 近似。
- 每周期保存 expected/actual WKC、cycle ordinal、input/output digest 和明确 timing domain。
- 大 process image 在运行前拆成 bounded datagram plan；超过 MTU、frame count、deadline 或 resource limit 时编译失败，不做 IP 式分片。
- period、deadline、overrun、consecutive-fault threshold 和 task schedule 属于 RunProfilePlan 与 provider validation；overrun 不触发 catch-up burst。

VerificationRun 使用 lossless bounded trace。ProductionRun 可以使用 bounded sampling/summary，但 drop、truncation、overflow 和 unobserved interval 必须显式记录。

ETG.1500 feature 1201 Slave-to-Slave Communication 是 Base Required，不因 FSoE/Hot Connect
optional track 而消失。Network Plan Compiler 必须验证每条 ENI `CopyInfo` 的 `SrcBitOffs`、
`DstBitOffs`、`BitSize`、process-image bounds、source/destination direction 和 destination 单一 owner；
与 application-owned output slice 冲突时编译失败。MainDevice 只在完整 input snapshot shape/WKC
全部有效并原子发布后，将 copy 写入下一 cycle 的 output image，使最大 transfer time 不超过两个
communication cycle；source invalid、partial cycle 或 WKC mismatch 不发布 copy，进入现有 safe policy。
任何 copy destination 都是实际 RxPDO/output effect，必须复用 project ownership、safe image、
`DrivePhysicalOutput`/RunPermit gate，不能因为 ENI 存在而绕过授权。

Npcap 必须标记为 `Copied`。process-image hot loop 无额外 allocation、borrowed buffer 和 end-to-end zero-copy 是三个不同声明；只有 DMA/AF_XDP 或等价真实链路证据才能声明最后一项。

## Mailbox 与 object access

Base MainDevice 的 CoE surface 至少包含：

- SDO upload/download；
- segmented transfer；
- complete access；
- SDO Info；
- Emergency observation；
- MainDevice 对 SubDevice SyncManager RMSM 的 Repeat/RepeatAck 与 write-message retry
  驱动。

每个 request 固定 device、index、subindex、direction、expected size/type、deadline 和 effect。root/Workbench 不构造 CoE payload。

`RMSM` 是 SubDevice 侧每个 read mailbox SyncManager channel 的 resilient mailbox
state machine。MoonECAT 的 MainDevice 对象固定命名为 `MailboxClientChannel`，不得以
`Rmsm` 或兼容 alias 对外。它按设备绑定 plan/session/generation，分别持有 MainDevice TX
`Cnt`、last observed SubDevice TX `Cnt`（MainDevice RX sequence）和 Repeat recovery。只有发送新的 mailbox message
才推进 TX `Cnt`；同一 mailbox service message 的重传必须复用 canonical mailbox
header/payload 和相同 `Cnt`。外层 EtherCAT PDU index由当前scheduler/index source提供给
`MailboxClientChannel::next_wire_step`并成为channel-owned
pending step的一部分；transport executor不得再次分配index，response timeout也不得自动转换
成新`Cnt`的第二次download。

protocol-neutral mailbox subsystem 与 CoE service machine 分层。每设备唯一
`MailboxClientChannel` 持有 SM availability、TX `Cnt`、last observed SubDevice TX `Cnt`、
Repeat recovery、pending canonical mailbox message 和 wire-step state；不得在 handler、
dispatcher 或 CoE machine 复制这些 truth。`MailboxDispatcher` 只消费 channel 已完成 shape/
sequence 验证的 `MailboxFrame`，先处理 ERR，再按 mailbox type/CoE service 路由到 bounded
inbound queue；“Mailbox Handler”只可作为 channel 集合 + dispatcher 的 subsystem 名称，
不是第三个有状态 owner。CoE machine 只消费/产生 CoE message。Emergency 由中央 dispatcher
持续接收，在 idle、SDO/SDO Info 等待或 segmented transfer 期间都不能丢失，也不能只是某个
同步 SDO API 的 callback。FoE/EoE/SoE 可在 optional pack 中接入同一 dispatcher，但 Base
CoE v1 不支持同一设备并行执行多个 mailbox protocol service。

`EtherCatNetworkPlan` 必须按 ETG.2100 固定输入邮箱服务方式：

- `PollTime`：plan 保存 ENI 中经过正值/overflow/resource validation 的原始毫秒值和
  checked canonical interval ns；runtime 只用当前 session clock 推导 absolute poll
  deadline，不猜单位、不相对 sleep、不在 missed interval 后 catch-up burst；
- `StatusBitAddr`：以 ENI `Master:MailboxStates:StartAddr` 为 internal mailbox-state
  bitset 的 logical base，按每个 SubDevice 的 bit offset 编译 exact FMMU bit mapping、
  cyclic datagram/WKC plan 和 bounded sparse bitset slice。`MailboxStates:Count` 是参与检查的
  SubDevice 数，不是连续 bit 长度；slice 长度按最大 unique bit offset 计算。它不是 application PDO input，也不是
  每站一个 ESC/PDO byte，不得改变 Object Contract slice 或作为应用数据发布。

cyclic operation 中的 mailbox 使用同一 session 的 bounded low-priority window/queue。
调度单位不是“完整 SDO transaction”，也不是现有 `mailbox_send` 的 poll loop，而是恰好
一个 EtherCAT transport transaction：SM status read、mailbox write、mailbox read、Repeat
control read、Repeat write、RepeatAck read 各自是独立 action。每个 action 只有一个 datagram
request-response，验证 exact command/address/length/WKC/correlation，并分别消耗 attempted-wire
和 mailbox-action budget；读取已发布 internal mailbox-state bitset 只是一项无 wire 的纯状态
转换。SDO logical state 可以跨周期保留，但 EtherCAT datagram 不得跨周期 outstanding。只有在
`now + per_wire_timeout <= cutoff` 时才能开始 action；否则 defer/cancel/fail。已开始 action
违反 deadline、留下 ambiguous outstanding 或破坏 channel integrity 时，不继续下一 PDO，
而是进入 P2-005 的统一 safe cleanup。

每周期先原子发布完整 PDO snapshot，再 inbound-first、按 device round-robin 推进
`max_mailbox_wire_actions_per_cycle`。`mailbox_queue_capacity`、scheduler transition、retained
result 和 Emergency 都必须有被 executor 实际消费的独立 bound；不得只把未执行的数字写进
plan digest。periodic SDO 只是同一 request schedule 的 task，不建立 sleep loop、平行协议
API 或第二 transport。

normal/segmented codec 必须按实际 mailbox capacity 构造首帧和后续 segment，短 segment
保留规范最小长度和 padding；SDO Info 必须验证 opcode、`Incomplete`/`FragmentsLeft`
一致性、后续 `FragmentsLeft` 的预期递减和累计 payload
不超过 plan bound。startup PDO download 与 cyclic request 复用同一
Base CoE machine，但分别由 PreOp coordinator 和 cyclic scheduler 拥有 lifecycle。

OD cache 必须绑定 profile、observed identity、session 和 read provenance；revision/reconnect 后失效。

FoE、EoE、SoE、AoE、VoE 和 ETG.8200 Mailbox Gateway 是独立 optional capability pack。FoE/Boot 还必须固定
destructive effect、file digest、Boot-state lifecycle 和 power-loss recovery，不能借 Base
MainDevice 的普通 SDO 权限执行。Mailbox Gateway 的 UDP/TCP/raw mailbox routing 不能进入
root/Workbench Base CoE surface。

ETG.1510 Master Diagnosis Interface 与 ETG.8200 Gateway 可以分包，但不是无依赖并列项：
一旦选择 ETG.1510 client access，ETG.1510 §6 要求的 ETG.8200 Mailbox Gateway 在该
optional selection closure 中提升为 `Required`。catalog/compiler 必须在运行前解析这个条件依赖，
不能只因 `master_od` 数据结构存在就宣称 diagnosis interface。

## Distributed Clocks 与时间证据

DC 是 Base MainDevice 的 capability-gated standard mode；不支持 DC 的 topology 可以使用 FreeRun。

- reference clock 由 compiled plan 和 observed capability确定并固定；不得运行中无记录切换。
- cycle、SYNC0、shift、activation 和 readback 进入 plan/provenance；online mismatch 阻止 OP。
- MoonECAT 拥有 EtherCAT DC register/protocol/servo 计算。
- Lockwire 拥有 host monotonic/runtime timestamp 记录和受验证 clock conversion facts。
- 没有 conversion proof 时禁止跨 DC/host/capture clock 计算 latency、jitter 或顺序。
- production DC unlock 不透明降级为 FreeRun；先安全停止，再用新 plan/permit 重启。

DC register configuration、sync lock、host scheduler jitter、wire timing 和 external measurement 是不同 assurance scope，不能互相替代。

ETG.1700 CP 12/3/4 不进入 Base MainDevice。Lockwire 的通用 802.1AS/TSN runtime、timestamp 和 stream-scheduling facts 由 `ethercat_tsn` optional pack 消费；该 MoonECAT pack 拥有 EtherCAT OUI/segment/stream selector、VLAN/traffic-class adaptation、可能跨 cycle 的 turnaround、DC epoch 与 gPTP epoch conversion。ETG.1700 V0.9.1 是 draft，不能产生 stable conformance claim。

## 多从站、Hot Connect 与恢复

implementation acceptance 必须覆盖多型号、多实例、有序 topology、multi-datagram、per-datagram WKC 和 deterministic simulation/replay/fault matrix。

multi-slave hardware evidence 至少需要一条两节点真实链和两个 exact profile。单从站
VT EX CA20 证据只能支持该 target/scope；不得重新引入全局 `DeviceVerified` 标记。

mandatory device 缺失、顺序错误或 strong identity mismatch 必须阻止运行。optional group 缺失只能选择预编译的 degraded plan，不能移动其他 process-image offsets。运行中新设备不能自动加入 active image。

008 nested commit `c8a5294` 已在同一 final MainDevice 上以两个不同 ESI model 组成 A/B/A，
证明 full/degraded immutable plan 只在运行前选择，simulation/replay/fault 保持同一 core，
并覆盖 topology/identity/SII/mapping、multi-datagram/WKC、mixed emulation/OpOnly、mailbox、AL、
DC、CopyInfo、partial SO、cancel/cleanup 和 caller-owned fresh session/context/authority。该提交不实现
in-session recovery executor；active `<HotConnect>` 继续 fail closed。ETG.1500 Hot Connect pack 的
`0.0.0/still needs to be defined` 也不能被运行前 plan alternatives 冒充。

现场恢复矩阵至少覆盖 cable pull、device power/reset、WKC short、mailbox timeout、AL error、DC drift、capture backpressure、cancel 和 cleanup interruption。发送 RxPDO frame 只证明 transmission；output effect 必须由 TxPDO/input feedback、object readback 或外部物理 oracle 独立证明。

1000 cycles 只属于 smoke。持续回归和 release soak 必须另有 duration、fault budget、drop、deadline、temperature/load/environment 和 artifact acceptance。

## Object semantics 与 Workbench

MoonECAT provider normalization 输出 address/layout/codec 和 typed protocol observation。`profile_cia402` 等 profile 把 observation 解释为 logical Object Contract；`isoconformance` 产生 object/global-protocol verdict。MoonECAT 的 AL/WKC/DC/mailbox fault 不能冒充应用对象 verdict。

Workbench 至少按下列 read/action surface 分离：

- Bus/Topology；
- Profile/Mapping；
- Commissioning；
- Run/Stop；
- PDO process image；
- SDO/OD；
- Diagnostics；
- DC/Timing；
- Capture/Evidence。

浏览器只提交 typed intent。server 复核 exact active revision、operation/effect、permit/grant 和 target，再调用 headless application。network inspection 只产生 `EtherCatNetworkObservation`/diff；用户必须经 Configuration Function/ENI preview 显式 activate 新 revision。live stream 复用现有 bounded journal/cursor/reconnect 模型，不建立 EtherCAT 私有 mutable truth。

ECAT2-R3/R3B2 已实现该 typed adapter：`workbench_api` 公开九分区 aggregate、十五个 closed action kind
和 canonical request/response；application 只持 provider-neutral registration，并把 current active
`ProjectRevisionRecord` 与 trusted `ProductionAdmissionReadModel` 交给 composition gate。默认
default Workbench只注册 R2 full-run candidate而不激活它，因此`active_project_selected=false`，action 的active-project、
production-admission、permit、grant、provider-session/action-registration gate至少一项失败且
`executed=false`。显式`moonecat-full-run-verification` selector则在listen前安装exact revision和
server-owned R3B1 launch；`EtherCatVerifyRun`产生terminal no-live bundle、九个Incomplete assessment与
零claim，并拒绝client authority、request/session replay、Production `StartRun`和project replacement
后的stale intent。HTTP/Hurl/typed-client/lifecycle和Edge extension真实browser click均已通过；
这不是V1/V2/V3现场证据，也不是continuous runner。

## Assurance、平台和发布

首批 atomic scope 至少分离：link、identity、mapping、ESM、TxPDO、RxPDO transmission/effect、WKC、mailbox、DC configuration/lock、timing 和 recovery。

首个 full-runtime hardware slice 继续使用 fixed “以太网 2”/Npcap/VT EX CA20，但必须在 breaking owner/API cleanup、final Workbench binding 和 external consumer 全部闭合后，产生新的 exact runnable、permit、capture、result、assessment 和 claim；历史 SafeOp claim 不能重签或升级。OP/output live run 还必须在副作用前满足 safe image、机械安全条件和 output effect oracle。任何随后改变 exact production executor、plan schema、operation contract 或 provider adapter 的提交都使相关 live evidence 需要重新执行。

V1的live assurance plan按owner分离：Lockwire只证明exact link I/O；MoonECAT只证明ESM/OP、RxPDO
transmission、TxPDO observation、per-datagram WKC、Base CoE和DC register facts；profile/application owner
单独证明safe image对应的外部output effect。V1A1已把run-cyclic升为r5并补齐ESM与Base CoE；V1A2
又由root组合link与profile effect scope，并把CiA 402 manifest作为第二个exact project profile选择。
V1A固定的current replacement共有九项：Lockwire的`lockwire.windows-npcap.link-io`；MoonECAT的
`moonecat.esm-op`、`moonecat.cyclic-rxpdo`、`moonecat.cyclic-txpdo`、`moonecat.cyclic-wkc`、
`moonecat.base-coe`、`moonecat.dc-register-configuration`与`moonecat.dc-register-lock`；以及
`profile_cia402`拥有的`cia402.safe-output-effect`。前七项非DC scope属于V1 track，两个DC register
scope属于V2 track；它们仍处于同一exact expected set，因此V1 verifier必须把尚未现场闭合的V2项
保持Incomplete，而不是删scope换取全绿。MoonECAT operation只拥有其中七个protocol scope并升r5，
result wire未改变时保持`moonecat.run-cyclic-result.v4`；root typed plan另外固定owner、track、
environment、operation/profile provenance及自身digest。provider manifest不得吸收link或CiA 402
semantics，profile effect也不得由provider artifact或pcap自行签发。
current provider manifest为v3/revision 3并固定opaque Base CoE probe digest；assurance policy为revision 2，完整九项进入
VerificationRun request/bundle。deterministic/no-live fixture与Workbench只返回九个Incomplete和零claim，
不把scope-plan闭合升级为V1/V2现场证据。
交付顺序固定为scope plan→no-open fixed-target preflight→guarded live entry/independent verifier→fresh
hardware run；不得先跑现场再用文档或verifier补签缺失scope。

V1B现已完成第二步：`fixed_npcap_target`从AR7V抽出protocol-neutral host truth，并由identity/full-run
共享同一target identity；closed CLI只observe/hash/resolve并产生canonical no-open artifact。当前fresh
V1V0在V1D后再次fresh观察“以太网 2”，仍为Disconnected/0 bps，所以结果是exact `link-offline`
rejection（artifact `4cb6f0bb94643024ad9edbee6655928375ced7ea92bc029c2c3e8c5ab492c861`）；loader和fixed
dumpcap/tshark identity均通过不等于链路ready。下一步V1C只能消费future fresh Ready artifact并在open
前再次reobserve；不得把V1B artifact、历史claim或client digest当作live authority。

V1C按owner和副作用时序固定拆成四个连续提交，而不是一个同时修改profile、composition、native
runtime和Workbench的巨型入口：V1C1由`profile_cia402`拥有oracle identity、safe-output effect
expectation、per-run request、canonical observation与replaceable port；V1C2由root composition拥有
机械安全manifest、compiled safe-image exact join、短期有效期和server-owned execute-once guard；V1C3
只在capture ready之后消费guard、fresh reobserve并open真实`LinkSession`，随后复用R3B1 operation adapter，
并在terminal前把V1C1 oracle observation与exact external evidence payload一同加入bundle，再完成dumpcap和
file CAS；V1C4固定独立verifier/issuer、closed CLI与Workbench pre-listen registration。
V1C1显式区分independent physical sensor、independent hardwired feedback与`TransportEvidenceOnly`：最后一种
即使报告confirmed也不能使`cia402.safe-output-effect`获得physical-effect Pass。四项共同构成原V1C，
V1V仍是唯一允许产生fresh hardware assessment/claim的任务。

V1C1现已闭合profile-owned contract：request必须pin exact observation clock domain与fresh not-before/deadline；
observation及opaque external evidence payload必须以joined result出现，missing/mismatched evidence、stale observation、
effect/evidence-class mismatch和non-canonical reopen均fail closed。该contract本身不部署sensor、不创建assessment/claim，
也不解除V1V hardware gate。

V1C2现已闭合root-owned static guard contract：compiled safe image严格复现MainDevice的total output zero-fill与
device slice copy，manifest同时pin exact project revision、runnable、network plan、program/session、future V1B Ready
preflight/derived target、resolved binding/catalog、V1C1 expectation/oracle、procedure/evidence digest和四项全true机械安全
确认，有效期最多15分钟。默认入口只产生`live_executed=false`的immutable dry-run report；只有server持有的mutable
`MoonEcatFullRunExecuteGuard`在窗口内收到explicit execute-once才能生成receipt，guard故意没有reopen API，manifest、
report和receipt才可strict digest-pinned reopen。receipt既不是generic `RunPermit`也不是output authority，V1C2不创建
`LinkSession`、capture或frame I/O；当前single-use只覆盖同一process/object生命周期，restart后不得从bytes恢复guard。
下一Open项V1C3必须在capture ready后消费该guard、fresh reobserve，再组合permit/output authority并open真实session；
需要跨process防重放时必须在live open前通过durable CAS/新manifest重新建立authority，不能复用旧receipt。

V1C3现已闭合native entry与evidence lifecycle：generic VerificationRun backend-open breaking改为
evidence-preserving result，因此guard/manifest/receipt、fresh target reobserve及partial-open trace即使在session open前后
失败也进入Incomplete bundle；completed result才转移handle。guarded operation只在application完成capture-ready后消费
guard，再reobserve并取得caller-owned running `LinkSession`，随后原样委托R3B1 provider adapter。V1C1 oracle在每次
provider step返回后调用，不论该step成功或失败；request、observation与external evidence在terminal/abort前加入同一
bundle，避免“副作用后失败反而没有物理效果观察”。fixed native package组合exact V1B preflight bytes、dumpcap、named
interface lease、fresh permit/config/program、native session和basic filesystem `FileVerificationPersistence`；session nonce
通过journal/CAS在permit consume前拒绝restart replay。`execute_once(false)`在capture/NIC前拒绝，真实effectful入口没有
注册到CLI/HTTP/Workbench；V1C3自带verifier固定九项Incomplete且不签claim。injected NativeMode测试覆盖success、
provider/oracle/reobserve/open failure、post-capture cancel、cleanup、逐artifact CAS reopen与reboot replay，但不是设备、
pcap、timing或physical-effect evidence。

V1C4现已闭合software entry与independent verification：immutable deployment descriptor固定verifier/tshark/key/
nine-scope plan/field set并进入bundle；V1D加入原始nonce受content address保护的canonical Program artifact后，
full-run verifier从file CAS strict reopen exact policy、无重复九scope和13/14项
owner graph，以MoonECAT decoder与tshark逐packet互验，再按ENI frame/command ordinal、index、WKC及LRD/LWR payload
把每个provider cyclic fact关联到具体capture PDU。RxPDO固定为controller-to-device output/LWR，TxPDO固定为
device-to-controller input/LRD；WKC不依赖CoE。V1D之后Base CoE同时要求外部CoE projection与provider-owned
descriptor对exact plan/terminal/cycle/result/object/value的完整success match，不再由root接受任意generic无错误
application result。issuer在sign前用固定binary hash重跑完整graph，只签byte-exact重算出的Passed assessment，
两个V2 DC项保持Incomplete且不能被单独伪造为Passed后签名。signer key、deployment public key与shared trust pin exact join，
V1D重建后的current verifier release SHA-256固定为`fccfb1dbd845a58bfad506bdb97b86c698c45d372258d56afd6410cd97ef3c0e`；
V1C4旧digest只描述当时提交，不能用于current deployment。

closed native CLI默认dry-run并先持久化exact preflight；execute只读取同一preflight上的15分钟内`safety.ready`，
随后仍fresh reobserve。Workbench在listener前安装同一server-owned single-use launch，client不能提交manifest、permit、
grant或filesystem path。当前directory file oracle被固定为`TransportEvidenceOnly`，绝不能由CLI identity/ready/response
文件升级为independent physical sensor，因此production launch在没有V1V真实eligible oracle adapter时继续fail closed；
stage-aware CLI对capture/backend completed报告已发生live effect，对provider post-permit failure或effectful异常只报告
`live_executed=unknown`，不会伪报false。V1C4关闭不等于hardware closure；只有
随后V1V在fresh Ready link、现场机械安全确认和真实external physical/hardwired oracle部署下运行，才可产生新的
OP/PDO/SDO/profile assessment与claim。V1V0 current fresh preflight仍为Disconnected/0 bps，未打开NIC或发送frame。

V1D已闭合该缺口：MoonECAT nested `c7d793d`拥有bounded read-only descriptor、request构造、deadline/result bound、
exact success matcher和fixture identity object；root full-run program在同一safe PDO/terminal lifecycle内调用该seam，
no-live fixture实际产生唯一successful application CoE result。simulation/replay/fault/native-contract仍不构成现场证据；
V1V必须用fresh Ready链路、pcap/tshark和external physical-effect oracle重跑，startup traffic或历史artifact不能替代。

平台顺序固定为：Windows/Npcap product slice，随后 Linux raw，再到 embedded target。embedded 使用相同 canonical artifact 和基本文件系统，不要求数据库或 Workbench。每个平台独立声明 evidence；Windows 不能替代 Linux/embedded。

自有从站闭环、第三方 interoperability 和 ETG certification 是三个不同 qualification track。package release 只能在 public `.mbti`、SemVer、workspace 外 consumer、依赖 pin 和发布文档闭合后执行。

## 当前非声明

截至 2026-08-26，accepted historical evidence只包含：

- fixed Windows/Npcap/MoonECAT identity operation 的 link/identity scopes；
- 同一 fixed target 的 SafeOp read-only TxPDO/WKC scopes，1000/1000 cycle exact。

P2-004/005 已分别完成 no-live ESM 与双向 cyclic implementation；2026-08-24 的 ETG.1000/
1500/2000/2010/2100 二审发现的legacy feature 103反向ack已由final P6 all-path no-ack修正，
006B已闭合MainDevice mailbox client channel，006C已闭合exact immutable inbox policy和internal
MailboxStates plan，006D已闭合resumable logical service machine，006E `cef0aab`已闭合final
MainDevice cyclic/startup arbitration；007 `af9051f`已闭合deterministic DC configuration/readback/
lock/unlock cleanup与scoped facts；008 `c8a5294`已闭合deterministic multi-device/fault/cleanup/
fresh-restart matrix。root现已为full MainDevice r4建立provider-template-backed
project/manifest/operation-only runnable/network-plan closure；R3B1又以同一adapter完成四mode
deterministic/no-live safe-cycle execution、fresh fixture permit/output authority和terminal artifact；
R3B2已绑定pre-listen exact Workbench verification launch，并闭合HTTP/Hurl/lifecycle与真实browser
click验收；但尚未执行V1现场run。P2-009/R4 breaking cleanup和R3 typed read/action
surface已完成，新硬件evidence仍未闭合，因此仍不得声称OP、RxPDO/output、通用live
SDO、product/live Slave-to-Slave copy、Base MainDevice Closure、Class B baseline closure/classification、DC hardware/wire/external timing与clock conversion、真实多从站/Hot Connect/reconnect/soak、object-level
CiA 402 verdict、Linux、embedded、true zero-copy、第三方互操作、ETG certification 或全局
production readiness。

全量参考资料二审确定的P1–P7 owner cutover、006B–006E内部slice、007 DC、008
multi-device recovery和008A provider template均已完成；root R2已消费final interface。nested
P2-009提交`934c7ef`与root R4又完成breaking residual cleanup。optional online Configuration
Function/full SII parser不阻塞ENI-driven Base。
