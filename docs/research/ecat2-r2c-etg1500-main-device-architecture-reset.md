# ECAT2-R2C ETG.1500 MainDevice 架构复审研究

## Scope

- Task：使用新增 `MoonECAT/References/` 全量资料，对 EtherCAT 产品等级、工程输入、
  MoonECAT package seam、Isochronon adapter、可选协议包和 evidence 顺序做二次结构审查。
- Runtime stage：architecture/task planning only；不实现 codec、channel、ESM/PDO/DC，
  不打开 `LinkSession`、NIC/capture，不读取设备或改变现场状态。
- Evidence class：本地 ETG specification/guide/schema、当前公开 `.mbti`、`moon.pkg` 依赖、
  source ownership 和 task/docs comparison；不产生 implementation、live、timing、
  interoperability 或 certification evidence。

## Reference Version Matrix

| Concern | Selected local reference | Use in this reset | Claim limit |
| --- | --- | --- | --- |
| DLL service/protocol | ETG.1000.3/.4 Chinese V1.0.2 C01 | frame/datagram/address/WKC/SM/FMMU 和 protocol-neutral mailbox 分层 | 译文用于导航；后续 wire fixture 仍逐字段核对 canonical PDF/spec |
| AL service/protocol | ETG.1000.5/.6 Chinese V1.0.2 C01 | ESM、SII、process data、CoE/EoE/FoE/SoE application protocol 分层 | 不从文档存在推导当前 implementation |
| protocol enhancements | ETG.1020 V1.5.0 | mailbox/CoE extension、explicit identification、error/restart、synchronization constraints | 只有 matrix 明确选择的 enhancement 进入 Base target |
| MainDevice product profile | ETG.1500 D(R) 1.0.2，内部 Master Class A/B version 1.0.0 | Base closure requirement traceability | 只定义 target；没有 matrix/implementation/evidence 前不声明 Class B |
| diagnosis interface | ETG.1510 V1.0.0 | Master OD/diagnosis optional product surface；client access conditional requires ETG.8200 Gateway | 当前 `DiagnosticSurface` 不等同 ETG.1510 conformance |
| EtherCAT TSN | ETG.1700 draft V0.9.1 | CP 12/3、CP 12/4 stream adaptation 和 DC/gPTP relation | draft optional pack；不进入 Base closure 或 802.1AS assurance claim |
| Mailbox Gateway | ETG.8200 V1.0.0 | ETG.1510 client access conditional dependency and external mailbox routing | optional only；不进入 root/Workbench Base CoE surface |
| ESI | ETG.2000 V1.0.18 + local ESI schema V1.21 | provider-owned bounded device-type engineering input | parser subset 不等于完整 schema support |
| SII | ETG.2010 V1.0.3 | online/offline SubDevice information model、SM/FMMU/PDO/DC/timeout facts | ESI metadata 与 ESC register image 必须继续区分 |
| ENI | ETG.2100 V1.0.3 + local ENI schema V1.7 | complete activated network-configuration candidate | 当前 count/identity summary 不得称为 ENI import |
| implementation guidance | ETG.2200 V3.2.2 | Configuration Tool、MainDevice、SubDevice role separation | guide 不替代 normative service/protocol clauses |
| conformance | ETG.7010 V1.2.4 | implementation、interoperability、official test/certificate 分离 | 当前 unit/replay/live evidence 均不构成 ETG certificate |

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| MainDevice class definition | `MoonECAT/References/ETG1500_V1i0i2_D_R_MasterClasses/ETG1500_V1i0i2_D_R_MasterClasses.md` §4–§6 | network initialization、ESM、cyclic process data 和 acyclic parameter access 是 MainDevice 主任务；Configuration Function 收集 ESI/SII/register/OD 并生成 ENI；Class B 要求核心 ESM/PDO/config-compare/EEPROM/mailbox/RMSM/polling/CoE/Emergency | Adopt | 当前 `Base Master Closed` 没有 class/version，完成定义不可外部核对 |
| DLL vs AL layering | ETG.1000.3/.4 §5.6、ETG.1000.5/.6 §5.6 | generic mailbox transfer/RMSM 属于 DLL；CoE/SDO/Info/Emergency 属于 AL protocol | Adopt | 当前 `mailbox/` 同时拥有 mailbox frame、SII/FMMU 和 CoE/FoE/EoE/SoE，是浅 package |
| ESI/SII/ENI roles | ETG.2000、ETG.2010、ETG.2100 | ESI 描述 device type，SII 是 SubDevice EEPROM/interface，ENI 是 Configuration Function 向 MainDevice 提供的完整 network configuration | Adopt | 三者可以共同编译 plan，但不能投影成同一 summary truth |
| current package graph | `MoonECAT/{hal,mailbox,protocol,runtime,device_profile,isochronon_provider}/moon.pkg` | `device_profile -> runtime -> protocol -> mailbox -> hal`；provider 同时依赖全部层和 Lockwire | Replace | engineering model 依赖 executor，provider adapter 变成最大 stack implementation |
| current public surfaces | corresponding `pkg.generated.mbti` | `mailbox` 207、`protocol` 235、`runtime` 233、`isochronon_provider` 544 条 public declaration line | Replace/deepen | caller 必须理解多套 execution/config/report interfaces，接口复杂度接近实现复杂度 |
| current generic HAL | `MoonECAT/hal/{hal,config,frame_pool,zero_copy}.mbt` | `Nic.open_/close`、Clock、FileAccess、interface name、FramePool/ZeroCopy lifecycle | Reject as MainDevice seam | 重复 Lockwire backend/session/time/file/buffer ownership；provider 只能注入 already-running link use |
| duplicate executor | `MoonECAT/runtime/{runtime,run}.mbt` 与 `isochronon_provider/esm_runtime_*`、`cyclic_runtime_*` | legacy `Runtime`/`run_*` 和 production `EtherCatEsmSession` 同时公开 | Reject | 006B–006E 若继续接入会形成第二次迁移和两套 Base CoE truth |
| current ENI bridge | `MoonECAT/cmd/eni_json/main.mbt`、`runtime/configuration*.mbt` | 只保留 identity、SM/FMMU/PDO 数量、mailbox protocol flags 和 DC count | Rename/replace | 未保留 `InitCmds`、`Cyclic`、`ProcessImage`、SM/FMMU settings、`PollTime/StatusBitAddr`，不能 boot/run ETG.2100 network |
| protocol enhancements | ETG.1020 V1.5.0 §8/§14/§21–§25 | mailbox header/init commands、Complete Access/max response、explicit identification、MainDevice error/restart/synchronization behavior 是独立增强义务 | Select by matrix | 不把 ETG.1020 全文或旧 implementation presence 自动提升为 Base capability |
| diagnosis/monitor/report | `MoonECAT/runtime/{diagnosis,monitor,verification_report,master_od}.mbt` | provider facts、monitor verdict、report projection、Master OD 混在 legacy runtime | Split | protocol facts 属于 MainDevice；verdict/artifact 属于 `isoconformance`/IsoProject；ETG.1510 interface 是独立 optional surface |
| TSN profile | ETG.1700 §5–§6 | EtherCAT segment/stream identity、CP 12/3/4 adaptation、VLAN/traffic class、DC/gPTP epoch relation 和可能跨 cycle turnaround | Optional stack pack | 802.1AS generic engine/measurement 属于 Lockwire，但 EtherCAT stream/DC interpretation 属于 MoonECAT |
| Phase 8 order | `docs/migration/architecture-reset.md` | V1–V3 hardware evidence 先于 R4 breaking cleanup | Reject | cleanup 改变 exact executable/interface/provenance，会使 evidence 不是最终交付路径 |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| product target | `Base MainDevice Closure` targeting ETG.1500 Master Class B v1.0.0 plus explicitly selected `should` features | versioned feature-ID matrix | 与 optional pack/scoped evidence 分离，避免 Class A 或 certification 过称 |
| engineering | `MoonECAT/engineering` owns bounded ESI/SII/ENI models and `EtherCatNetworkPlanCompiler` | candidate→preview→activate→compile | Configuration Function 与 executor 分离；host 可解析 XML，embedded 只消费 canonical plan |
| data link | `MoonECAT/datalink` owns EtherCAT frame/PDU/address/WKC/register/SM/FMMU codec | pure typed codec and correlated datagram result | 把 ETG.1000.3/.4 复杂度隐藏在小接口后，不拥有 NIC lifecycle |
| mailbox transport | `MoonECAT/mailbox` owns mailbox header/type/error、SM geometry、client channel、dispatcher | canonical message + zero/one wire action | protocol-neutral；不再导出 CoE/FoE/EoE/SoE 或 SII parser |
| Base CoE | `MoonECAT/coe` owns bounded codec and resumable SDO/Info/Abort/Emergency machine | typed request/result + `step` | 应用协议与 DLL mailbox 解耦；006A 直接落在最终 package |
| MainDevice execution | `MoonECAT/main_device` owns immutable plan consumption、ESM/PDO/DC/mailbox scheduling/cleanup | prepare/start/step/stop around one session generation | stack core 可独立测试/嵌入；不会绑死 Isochronon contract/evidence |
| I/O seam | `EtherCatLinkPort` over an already-running caller-owned session | submit exact frame、poll until absolute deadline、wait until absolute instant | 不创建/关闭 backend，不自带 Clock/FileAccess/FramePool；Lockwire adapter 与 deterministic fake 形成真实 seam |
| provider integration | `MoonECAT/isochronon_provider` owns operation contract、manifest、Lockwire adapter、result normalization、assurance decoder | small typed operation interface | adapter 不再实现 ESM/PDO/CoE compiler；root 仍不解析 EtherCAT semantics |
| optional packs | separate `foe`/`eoe`/`soe`/`aoe`/`voe`/`ethercat_tsn`/motion/diagnosis packages | selected pack registration before run | code existence 不等于 advertised support；Base module 不携带未选协议 surface |
| evidence order | structural cleanup → Workbench adapter → exact live evidence | final runnable/binary/package pins | live claims验证最终 production path；后续影响 exact path 的变更必须重新验证 |

Target dependency direction:

```text
device_profile ──> engineering/esi
network_plan ──> device_profile + engineering/{sii,eni} + typed project input
mailbox ──> datalink
coe ──> mailbox
foe/eoe/soe/aoe/voe optional packs ──> mailbox
main_device ──> network_plan + datalink + mailbox + coe
isochronon_provider ──> main_device + Lockwire LinkSession
```

## Risks And Open Questions

- ETG.1500 document revision 1.0.2 and Master Class version 1.0.0 are different identities；
  matrix 必须同时 pin，禁止用 document revision 代替 class version。
- feature-ID matrix、all-target 和 external consumer 最多形成 internally traced target implementation；
  任何 conformance wording 另需 exact tool/version/environment 下 fresh applicable CTT in-house pass，
  official ETC certificate 和 third-party interoperability 继续独立。
- Class B 允许 online scanning 或 ENI import 二选一；当前 Base closure 已选 online scan，
  但产品同时需要 TwinCAT-like engineering，因此 full ENI compiler 作为明确 selected engineering
  capability 实现，仍须 preview/activate，不能因文件存在自动成为 runtime truth。
- current `safeop-readonly-pdo` evidence 属于 exact historical operation；移动 runtime core 不重签历史
  claim。需要保留 bounded historical decoder/fixture，但不保留旧 production executor。
- ETG.1700 是 draft V0.9.1；只登记 optional research/implementation pack，不产生 stable conformance
  或 802.1AS accuracy 声明。
- FSoE、EtherCAT P、EAP、cable redundancy、Hot Connect、device replacement 不因资料存在进入 Base
  closure；先进入 feature catalog，只有明确选择后再拆 implementation task。
- optional 不等于互相独立；catalog 必须解析规范 conditional dependency，例如 selected ETG.1510
  client access closure 必须同时选择并闭合 ETG.8200 Mailbox Gateway。

## Implementation Targets

- `docs/adr/0011-etg1500-main-device-module-ownership.md`：hard-to-reverse owner/class/order decision。
- `CONTEXT.md`：固定 MainDevice、Configuration Function、Network Plan、internal Optional
  Capability Pack 与 official versioned ETG Feature Pack 术语。
- `docs/architecture/ethercat-and-moonecat.md`：target class/version、deep package seams、ENI truth、
  cleanup-before-evidence 和 optional TSN。
- `docs/architecture/ethercat-main-device-class-b-matrix.md`：逐 feature-ID 固定 Required/Selected/
  Not selected/Optional pack 与 owning closure，不把 target 写成当前 conformance。
- `docs/architecture/{module-dag,time-and-tsn,decision-ledger}.md`：dependency/TSN/decision consistency。
- `docs/migration/architecture-reset.md`、`TASKS.md`：插入 nested ownership reset，重排 R4/V 顺序。
- nested `MoonECAT/docs/research` 与 `MoonECAT/TASKS.md`：独立 docs-only task 细分 package cutover，
  不把 root/nested 变更混为一个提交。

## Sources

- `MoonECAT/References/ETG1000_3_CHN_EcatDLLServices_V1i0i2_C01/ETG1000_3_CHN_EcatDLLServices_V1i0i2_C01.md`, accessed 2026-08-24：DLL services and mailbox transfer。
- `MoonECAT/References/ETG1000_4_CHN_EcatDLLServices_V1i0i2_C01/ETG1000_4_CHN_EcatDLLServices_V1i0i2_C01.md`, accessed 2026-08-24：DLL wire/RMSM semantics。
- `MoonECAT/References/ETG1000_5_CHN_EcatALServices_V1i0i2_C01/ETG1000_5_CHN_EcatALServices_V1i0i2_C01.md`, accessed 2026-08-24：AL/MainDevice/CoE service model。
- `MoonECAT/References/ETG1000_6_CHN_EcatALProtocols_V1i0i2_C01/ETG1000_6_CHN_EcatALProtocols_V1i0i2_C01.md`, accessed 2026-08-24：CoE/SDO/Info/Emergency protocol encoding。
- `MoonECAT/References/ETG1020_v1i5i0_S_R_ProtocolEnhancements/hybrid_auto/ETG1020_v1i5i0_S_R_ProtocolEnhancements.md`, accessed 2026-08-24：mailbox/CoE extensions、explicit identification、error/restart and synchronization enhancements。
- `MoonECAT/References/ETG1500_V1i0i2_D_R_MasterClasses/ETG1500_V1i0i2_D_R_MasterClasses.md`, accessed 2026-08-24：Master Class/Feature Pack and Configuration Function separation。
- `MoonECAT/References/ETG1510_V1i0i0_S_R_MasterDiagnosisInterface/hybrid_auto/ETG1510_V1i0i0_S_R_MasterDiagnosisInterface.md`, accessed 2026-08-24：diagnosis interface and Master OD。
- `MoonECAT/References/ETG1700_S_D_V0i9i1_EtherCATTSNCommunicationProfile/hybrid_auto/ETG1700_S_D_V0i9i1_EtherCATTSNCommunicationProfile.md`, accessed 2026-08-24：CP 12/3/4 TSN adaptation and DC/gPTP relation。
- `MoonECAT/References/ETG2000_S_R_V1i0i18_ESI-Specification/ETG2000_S_R_V1i0i18_ESI-Specification.md`, accessed 2026-08-24：ESI/SCI/configuration-tool role。
- `MoonECAT/References/ESI_Schema_V1i21/`, accessed 2026-08-24：local ESI schema v1.21 compatibility target input。
- `MoonECAT/References/ETG2010_S_R_V1i0i3_EtherCATSubDeviceInformationInterface/hybrid_auto/ETG2010_S_R_V1i0i3_EtherCATSubDeviceInformationInterface.md`, accessed 2026-08-24：SII identity/mailbox/SM/FMMU/PDO/DC/timeout layout。
- `MoonECAT/References/ETG2100_S_R_V1i0i3_EtherCATNetworkInformation/hybrid_auto/ETG2100_S_R_V1i0i3_EtherCATNetworkInformation.md`, accessed 2026-08-24：complete ENI MainDevice/Slave/Cyclic/ProcessImage/Mailbox model。
- `MoonECAT/References/ENI_Schema_V1i7/`, accessed 2026-08-24：local ENI schema v1.7 compatibility target input。
- `MoonECAT/References/ETG2200_V3i2i2_G_R_EtherCATImplementationGuide/hybrid_auto/ETG2200_V3i2i2_G_R_EtherCATImplementationGuide.md`, accessed 2026-08-24：Configuration Tool/MainDevice/SubDevice roles。
- `MoonECAT/References/ETG7010_V1i2i4_EtherCATConformanceGuide/hybrid_auto/ETG7010_V1i2i4_EtherCATConformanceGuide.md`, accessed 2026-08-24：implementation/interoperability/certificate separation。
- `MoonECAT/References/ETG8200_V1i0i0_G_R_MailboxGateway/hybrid_auto/ETG8200_V1i0i0_G_R_MailboxGateway.md`, accessed 2026-08-24：Mailbox Gateway optional routing and ETG.1510 client-access dependency。
- current `MoonECAT` `moon.pkg`、`pkg.generated.mbti`、`hal/`、`runtime/`、`isochronon_provider/` and `cmd/eni_json/`, accessed 2026-08-24：dependency/public-surface/execution/ENI evidence。

## Audit

隔离 fresh-eyes audit 最终 `PASS`，Critical/High/Medium/Low 均为 0。迭代修复包括：

- 统一真实 package import direction 为 `coe -> mailbox -> datalink`，不把 data flow 当 dependency；
- full ENI selection 显式把 ETG.1500 feature 101/503 conditional `shall` 提升为 Required；
- planned nested task ID 与当前 P2-009 evidence dependency drift 显式 fail closed，R4/V1–V3 顺序无死锁；
- 区分 internal Optional Capability Pack 与 formal versioned ETG Feature Pack，并标记 E01 被 EA01 部分取代；
- 补齐 ETG.1020、ETG.8200、ESI/ENI schema source traceability；
- internal matrix 不再允许 conformance wording，fresh applicable CTT、ETC certificate、interoperability 分层；
- 固定 selected ETG.1510 client access 对 ETG.8200 的 conditional dependency，并移除 AoE/Master OD 语义混写。

## Validation

- 13-file targeted `moon fmt --check`：PASS。
- relative Markdown links、Class B 全 feature-ID marker、ETG/source/version/conditional marker、
  reverse-dependency/AoE/conformance negative scan：PASS。
- root `Open` count 在 backfill 前为 1，backfill 后为 0；nested 006A 继续是独立唯一 Open。
- `git diff --check`：PASS。
- docs-only：无 MoonBit/API/`.mbti`/server/frontend route change；`moon check/test/info`、
  Hurl/lifecycle 不适用；无 NIC/capture/device/live/timing/conformance evidence。
