# EtherCAT MainDevice Class B Target Matrix

本表把 ETG.1500 D(R) 1.0.2 中定义的 Master Class B v1.0.0 feature 映射到
Isochronon/MoonECAT 产品选择。它是 target traceability，不是 conformance statement；
`Implemented` 也只表示软件实现，不能替代 live/interoperability/certification evidence。

状态词：

- `Required`：Class B `shall`，或因本产品选择某 conditional capability 而变成 `shall`；
- `Selected`：Class B `should/may` 但 Base MainDevice v1 明确选择；
- `Not selected`：Base v1 不宣告，存在代码也不构成 capability；
- `Optional pack`：只在独立 optional capability pack 或正式 ETG Feature Pack 中验收。

## Base MainDevice v1

| Feature ID | ETG.1500 feature | Class B rule | Product selection | Owning closure |
| --- | --- | --- | --- | --- |
| 101 | Service Commands | shall if ENI import | Required；full ENI selected | P2-006P2/P2-008；消费 activated command closure，不执行 arbitrary XML |
| 102 | IRQ field in datagram | should | Not selected | future target revision；不阻塞 Base v1 |
| 103 | SubDevices with Device Emulation | shall | Required | existing protocol fact；P2-006P5/P2-008 final-core regression |
| 104 | EtherCAT State Machine | shall | Required | P2-004 semantics；P2-006P5 core cutover；P2-008 recovery |
| 105 | Error Handling | shall | Required | P2-004/005/006E/007/008 typed failure and cleanup |
| 106 | VLAN | may | Optional pack | ETG.1700 `ethercat_tsn`/other explicit VLAN operation only |
| 107 | EtherCAT Frame Types | shall | Required | final `datalink` package and MainDevice correlation |
| 108 | UDP Frame Types | may | Not selected | direct Ethernet Base v1 only |
| 201 | Cyclic PDO | shall | Required | P2-005 semantics；P2-006P5 final-core cutover |
| 202 | Multiple Tasks | may | Not selected | future plan/scheduler revision；single canonical bus cycle in Base v1 |
| 203 | Frame repetition | may | Not selected | future explicit plan feature；不得由 retry 隐式替代 |
| 301 | Online scanning or ENI reading | at least one | Required online scan；Selected full ENI | scan final-core regression + P2-006P2 full ENI compiler |
| 302 | Compare network configuration | shall | Required | P2-008 exact topology/identity/config compare |
| 303 | Explicit Device Identification | should | Selected | existing identity policy；P2-008 final regression |
| 304 | Station Alias Addressing | may | Not selected | future explicit topology policy |
| 305 | EEPROM access | read shall, write may | Required read；write not selected | final `engineering/sii` + MainDevice EEPROM read state machine |
| 401 | Support Mailbox | shall | Required | P2-006B channel + P2-006E integration |
| 402 | Mailbox Resilient Layer | shall | Required | P2-006B same-Cnt/Repeat recovery |
| 403 | Multiple Mailbox Channels | may | Not selected | Base v1 one logical active service per device |
| 404 | Mailbox Polling | shall | Required | P2-006C `PollTime`/`StatusBitAddr` plan + P2-006E executor |
| 501 | SDO Up/Download | shall | Required | P2-006A codec + P2-006D machine |
| 502 | Segmented Transfer | should | Selected | P2-006A/P2-006D |
| 503 | Complete Access | should; shall if ENI import | Required because full ENI selected | P2-006A/P2-006D/P2-006P2 |
| 504 | SDO Information Service | should | Selected | P2-006A/P2-006D |
| 505 | Emergency Message | shall | Required | P2-006A decoder + central dispatcher/P2-006D |
| 506 | PDO transmission with CoE | may | Not selected | Base PDO uses cyclic process image, not acyclic CoE PDO service |
| 1101 | DC support | shall if supported | Required capability-gated | P2-007；FreeRun topology remains valid when no device supports DC |
| 1102 | Continuous propagation-delay measurement | should | Not selected | future DC target revision |
| 1103 | Sync-window monitoring | should | Selected | P2-007 typed lock/unlock and safe stop |

## Conditional/optional surfaces

| Feature IDs | Capability | Product classification | Closure rule |
| --- | --- | --- | --- |
| 601–603 | EoE protocol/switch/OS endpoint | Optional capability pack | if selected, all applicable Class B conditional requirements become Required |
| 701–703 | FoE/file transfer/Boot | Optional capability pack | independent destructive effect, file digest, Boot lifecycle and recovery |
| 801 | SoE | Optional capability pack | no support claim from current codec presence |
| 901 | AoE | Optional capability pack | independent typed AoE/EAP SubDevice access；not used as Master OD/Gateway shorthand |
| 1001 | VoE | Optional capability pack | bounded vendor-specific operation only |
| 1301 | Master Object Dictionary | ETG.1510 diagnosis optional pack | if selected for client access, ETG.1510 §6 makes ETG.8200 Mailbox Gateway conditional Required；current legacy `master_od` does not prove either interface |
| FPCR_* | Cable Redundancy | versioned ETG Feature Pack | separate two-port plan/runtime/evidence |
| FPMC_* | Motion Control | versioned ETG Feature Pack | CiA 402/SERCOS profile + DC；object semantics remain outside Lockwire/MainDevice wire core |

ETG.1700 CP 12/3/4、FSoE、EtherCAT P、EAP、Hot Connect、External Synchronization 和
Device Replacement 继续是独立 profile/product track；其中 ETG.1700 V0.9.1 是 draft。

## Claim Gate

只有下列条件同时满足，才可把 target 提升为 scoped “Master Class B v1.0.0 target
implementation closure” 或 “internally traced implementation” 描述：

1. 每个 `Required`/`Selected` row 有 final owner、public interface 或明确 private implementation、
   normative fixture 和 all-target validation；
2. Configuration Function/MainDevice/provider/Lockwire package boundary oracle 通过，legacy executor/
   generic HAL/summary-as-ENI surface 已删除；
3. external consumer 只使用 final `.mbti`；
4. applicable live operation 仍独立声明，不从 implementation matrix 自动推导。

任何 `conformance` 用词还必须有 exact CTT/tool/version/environment identity 下 fresh applicable
EtherCAT Conformance Test Tool in-house pass 和完整 artifact；official EtherCAT Test Center test/
certificate 与 third-party interoperability 是再上一层独立 gate。内部 matrix、unit/replay、all-target、
external consumer 或 scoped live device evidence 均不能代替 CTT/ETC。
