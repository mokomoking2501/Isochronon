# EtherCAT MainDevice Class B Baseline Matrix

本表把 ETG.1500 D(R) 1.0.2 中定义的 Master Class B v1.0.0 feature 映射到
Isochronon/MoonECAT 的最低 implementation baseline。它不是 framework/release 的 Master Class B
classification 或 conformance statement；`Implemented` 也只表示软件实现，不能替代
live/interoperability/certification evidence。

状态词：

- `Required`：Class B `shall`，或因本产品选择某 conditional capability 而变成 `shall`；
- `Selected`：Class B `should/may` 但 Base MainDevice v1 明确选择；
- `Not selected`：Base v1 不宣告，存在代码也不构成 capability；
- `Optional delivery pack`：Base 不选择，未来可由独立产品包验收；它不自动成为正式 ETG Feature Pack。

## Base MainDevice v1

| Feature ID | ETG.1500 feature | Class B rule | Product selection | Owning closure |
| --- | --- | --- | --- | --- |
| 101 | Service Commands | shall if ENI import | Required；ENI reading selected | P2 preserves full ENI document；P3 datalink command codec；P5 compiles exact InitCmd/Cyclic closure；P6 executes/correlates；P8 `c8a5294` closes multi-device/Validate/error regression；reject unactivated/arbitrary XML |
| 102 | IRQ field in datagram | should | Not selected | future target revision；不阻塞 Base v1 |
| 103 | SubDevices with Device Emulation | shall | Required | P1 preserves description flag；P5 compiles no-ack policy；P6 replaces all normal/error/cleanup ack paths；P8 `c8a5294` closes mixed-topology/error-path regression |
| 104 | EtherCAT State Machine | shall | Required | P1 preserves ESI/SCI timeout + OpOnly；P2 preserves ENI timeout/commands；P5 pins activated-document/default provenance/policy；P6 replaces P2-004 owner；P8 `c8a5294` closes stage-aware/partial-SO recovery regression；optional full SII is not a Base prerequisite |
| 105 | Error Handling | shall | Required | P2-004/005/006E/007 plus P8 `c8a5294` typed failure/cleanup/fresh-restart matrix |
| 106 | VLAN | may | Not selected in Base | future `ethercat_tsn`/other explicit delivery pack may select；不因 backend 支持 VLAN 自动启用 |
| 107 | EtherCAT Frame Types | shall | Required | final `datalink` package and MainDevice correlation |
| 108 | UDP Frame Types | may | Not selected | direct Ethernet Base v1 only |
| 201 | Cyclic PDO | shall | Required | P2-005 semantics；P2-006P5 compiles cyclic plan；P2-006P6 performs final MainDevice cutover |
| 202 | Multiple Tasks | may | Not selected | future plan/scheduler revision；single canonical bus cycle in Base v1 |
| 203 | Frame repetition | may | Not selected | future explicit plan feature；不得由 retry 隐式替代 |
| 301 | Online configuration or ENI reading | at least one | Required ENI reading；online configuration not selected | P2 full ETG.2100 document；P5 ENI→plan compiler；P6 loads only compiled plan；P8 `c8a5294` closes ENI-driven multi-device regression |
| 302 | Compare network configuration | shall | Required | P5 compiles expected compare closure；P6 boot observation/compare before activation；P8 `c8a5294` closes missing/extra/reordered/mismatch regression |
| 303 | Explicit Device Identification | should | Selected | P1 preserves ESI/SCI mechanism；P2 preserves ENI ADO/value；P5 compiles exact policy；P6 request/direct-read/compare without full-SII dependency；P8 `c8a5294` closes identification/fresh-restart regression |
| 304 | Station Alias Addressing | may | Not selected | future explicit topology policy |
| 305 | EEPROM access | read shall, write may | Required read；write not selected | P6 MainDevice EEPROM-read state machine；P8 `c8a5294` closes busy/error/fresh-restart regression；optional `engineering/sii`/Configuration Function may decode full SII but P1/Base runtime do not depend on it |
| 401 | Support Mailbox | shall | Required | P2-006B `11ec974` channel + P2-006E `cef0aab` MainDevice integration complete |
| 402 | Mailbox Resilient Layer | shall | Required | P2-006B `11ec974` same-Cnt/Repeat + P2-006E `cef0aab` timeout/scheduler integration complete |
| 403 | Multiple Mailbox Channels | may | Not selected | Base v1 one logical active service per device |
| 404 | Mailbox Polling | shall | Required | P2-006C `be2a7d2` PollTime/StatusBitAddr plan + P2-006E `cef0aab` due-time executor complete |
| 501 | SDO Up/Download | shall | Required | P2-006A codec + P2-006D `691768f` machine + P2-006E `cef0aab` startup/cyclic integration complete |
| 502 | Segmented Transfer | should | Selected | P2-006A codec + P2-006D `691768f` toggle/size state + P2-006E `cef0aab` scheduler integration complete |
| 503 | Complete Access | should; shall if ENI import | Required because full ENI selected | P2-006P2 full ENI + P2-006A codec + P2-006D `691768f` machine + P2-006E `cef0aab` startup execution complete |
| 504 | SDO Information Service | should | Selected | P2-006A codec + P2-006D `691768f` fragment/Error machine + P2-006E `cef0aab` cyclic integration complete |
| 505 | Emergency Message | shall | Required | P2-006A decoder + P2-006B dispatcher + P2-006D `691768f` queue + P2-006E `cef0aab` bounded startup/cyclic delivery complete |
| 506 | PDO transmission with CoE | may | Not selected | Base PDO uses cyclic process image, not acyclic CoE PDO service |
| 1101 | DC support | shall if supported | Selected；Required when DC mode is selected | P2-007 `af9051f` deterministic capability/config/readback/continuous FRMW complete；FreeRun plan remains valid when DC mode is not selected；hardware timing remains V2 |
| 1102 | Continuous propagation-delay measurement | should | Not selected | future DC target revision |
| 1103 | Sync-window monitoring | should | Selected for DC mode | P2-007 `af9051f` typed signed-magnitude monitoring/lock/unlock fact and safe stop complete；external timing evidence remains V2 |
| 1201 | Slave-to-Slave Communication via MainDevice | shall | Required | P2 preserves ENI CopyInfo；P5 compiles exact source/destination/size/ownership graph；P6 copies valid input into next output image within two cycles under ordinary output safety/permit；P8 `c8a5294` closes multi-device/WKC/source/destination/owner regression |

## Conditional/optional surfaces

| Feature IDs | Capability | Class B rule | Product classification / closure rule |
| --- | --- | --- | --- |
| 601 | EoE protocol | shall if EoE support | Not selected；future delivery pack选择后 Required |
| 602 | EoE Virtual Switch | shall if EoE support | Not selected；future delivery pack选择后 Required |
| 603 | EoE Endpoint to Operating Systems | should if EoE support | Not selected；future delivery pack若选择 EoE 必须单独记录是否选择 OS endpoint |
| 701 | FoE Protocol | shall if FoE support | Not selected；future delivery pack选择后 Required |
| 702 | Firmware Up-/Download | should | Not selected with Base scope rationale；future selection需独立 destructive effect、file digest 和 application input |
| 703 | Boot State | shall if firmware transfer supported | Not selected；future firmware-transfer selection使 Boot lifecycle/recovery Required |
| 801 | SoE | should if SoE support | Not selected；current codec presence 不构成 support |
| 901 | AoE | should | Not selected with Base resource/scope rationale；future typed AoE/EAP SubDevice access，不作 Master OD/Gateway shorthand |
| 1001 | VoE | may | Not selected；future bounded vendor-specific delivery pack only |
| 1301 | Master Object Dictionary | may | Not selected；future ETG.1510 diagnosis delivery pack若选择 client access，则 ETG.8200 Mailbox Gateway 为 conditional Required；legacy `master_od` 不证明任一接口 |
| FPCR_* | Cable Redundancy | versioned formal feature pack | separate two-port plan/runtime/evidence |
| FPMC_* | Motion Control | versioned formal feature pack | CiA 402/SERCOS profile + DC；object semantics remain outside Lockwire/MainDevice wire core |

ETG.1700 CP 12/3/4、FSoE、EtherCAT P、EAP、Hot Connect、External Synchronization 和
Device Replacement 继续是独立 profile/product track；其中 ETG.1700 V0.9.1 是 draft。

root `ECAT2-R2`已把上述final owner通过provider-owned template组合为exact VT EX CA20
ProjectRevision、run-cyclic r5/manifest v3（含opaque Base CoE probe pin）、四个运行前operation-only Runnable与同一project-bound
network-plan v4。该composition只证明implementation入口闭合；它没有执行plan、创建permit/grant、
生成hardware evidence或改变表内任何live/conformance classification。
R3B1随后以fresh fixture permit在同一adapter执行8-cycle deterministic/no-live safe-cycle program；
V1A2又把完整expected set扩为九项，全部保持`Incomplete`且不签claim。这补强executable与scope-plan
seam，但仍不改变表内
live、Class B或conformance classification。

## Claim Gate

只有下列条件同时满足，才可声明 scoped “Class B v1.0.0 baseline implementation closure” 或
“internally traced implementation”：

1. 每个 `Required`/`Selected` row 有 final owner、public interface 或明确 private implementation、
   normative fixture 和 all-target validation；
2. Configuration Function/Network Plan Compiler/MainDevice/provider/Lockwire package boundary oracle 通过，legacy executor/
   generic HAL/summary-as-ENI surface 已删除；
3. external consumer 只使用 final `.mbti`；
4. applicable live operation 仍独立声明，不从 implementation matrix 自动推导。

baseline closure 仍不等于具体 release/device 的 Master Class B classification。任何 `conformance` 用词还必须有 exact CTT/tool/version/environment identity 下 fresh applicable
EtherCAT Conformance Test Tool in-house pass 和完整 artifact；official EtherCAT Test Center test/
certificate 与 third-party interoperability 是再上一层独立 gate。内部 matrix、unit/replay、all-target、
external consumer 或 scoped live device evidence 均不能代替 CTT/ETC。
