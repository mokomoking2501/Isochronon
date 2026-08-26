# ECAT2-V1P：Live Readiness 与任务树研究

## Scope

- Task：在R3B2闭合后重新审查fixed“以太网 2”/Npcap/VT EX CA20的V1现场前置，区分当前host
  readiness、缺失的软件composition/verifier/oracle与必须由现场解除的安全/链路条件，并把V1拆成可独立
  审计、验证和提交的任务。
- Runtime stage：pre-run observation与architecture/task intake；不打开Npcap handle、不发送frame、不进入OP。
- Evidence class：当前tracked code、Windows adapter/DLL/tool只读facts、历史AR7V/AR7M7V scoped evidence。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| final operation adapter | `workbench_server/composition/moonecat_full_run_operation.mbt` | 接收already-running `LinkSession`、fresh consumed permit和single-use output authority，调用provider safe-cycle并保留provider+trace | Adopt | real session seam已存在，不应重建executor |
| current CLI/Workbench | `cmd/moonecat_full_run_fixture`、R3B2 selector | 只允许simulation/replay/fault/native-contract no-live fixture；Native返回`RuntimeUnverified` | Preserve default / extend separately | 不能把`native-contract`改名冒充live |
| fixed Windows target | `workbench_server/ar7v/{target,ports}.mbt` | exact GUID/LUID/MAC/speed、secure Npcap binding、dumpcap/tshark、real `LinkSession`已在identity run使用 | Extract host seam | `Ar7vTarget`当前与identity composition/runnable/filter耦合，不能直接作为full-run target |
| Npcap backend | `lockwire/driver/native` | `ResolvedBackendBinding`→`BackendCatalog`→real Npcap `LinkSession`已闭合 | Adopt unchanged | driver不是V1缺口 |
| provider evidence | `MoonECAT/isochronon_provider/full_run_evidence.mbt` | ESM/cycle/datagram/WKC/Base CoE/DC事实有typed artifact；provenance的live/runtime/output/timing flag故意固定false | Adopt facts / reject self-verification | provider不能自签live或physical effect |
| assurance scopes | `moonecat_full_run_project.mbt`、operation contract r4 | 只要求RxPDO、TxPDO、WKC、DC configuration、DC lock五个scope | Replace before live | V1还要求ESM/OP、Base CoE/SDO、link与external output effect |
| historical AR7M7V | accepted CAS graph | SafeOp read-only TxPDO/WKC、1000/1000与三个claims | Preserve historical only | current producer已删除，不能扩展为OP/RxPDO/SDO |

## Current Read-Only Host Facts

2026-08-26 preflight未打开Npcap handle：

- `wpcap.dll` SHA-256
  `cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678`、
  `Packet.dll` SHA-256
  `6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb`，均与fixed pin一致；
- `dumpcap.exe`/`tshark.exe`均为4.6.3，SHA-256分别为
  `1e5addf93478d0009d15c30c0603cf25cec507d07211f69907e00b54b202ecc5`、
  `c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703`；
- Lockwire resolved inventory为27条，`runtime_available/listing_supported/loader_identity_accepted=true`，
  exact NPF GUID `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`存在；命令明确
  `live_capture_evidence=false`；
- elevated read-only Windows row显示“以太网 2”仍为Intel I226-V #2、MAC
  `C8-FF-BF-03-53-AF`、GUID一致、当前ifIndex `10`，但`Status=Disconnected`、`LinkSpeed=0 bps`；
- dumpcap/tshark/current test server residual process为0。

因此DLL/tool/identity inventory blocker已解除，但当前physical link blocker未解除；任何actual live open/run都应
在fresh observation时fail closed。

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| complete scope plan | root `MoonEcatFullRunLiveAssurancePlan`组合Lockwire link、MoonECAT ESM/RxPDO/TxPDO/WKC/Base CoE/DC与profile-owned effect scope | Verification request/policy | scope owner清楚，V1/V2可分批Passed/Incomplete |
| fixed host target | protocol-neutral exact Windows/Npcap host target，从AR7V identity composition中拆出config/facts/binding/catalog/tool identities | identity与full-run composition | 复用真实backend而不复制host truth |
| dry-run preflight | canonical bounded preflight artifact + closed CLI，默认只observe/hash/resolve，不open | operator/V1 intake | link offline也能验证软件/环境闭包 |
| guarded live entry | fresh program/session/config/permit/capture/persistence/output authority，只接受explicit safety manifest与one-time execute flag | CLI/Workbench trusted composition | 不让client raw digest或旧grant授权输出 |
| independent verifier | 固定image/tshark从provider artifact+trace+pcap验证link/ESM/PDO/WKC/CoE/DC；profile package单独提供effect oracle | VerificationRun assessments/claims | provider不自签，应用语义不进入MoonECAT core |
| hardware run | fresh capture/bundle/assessment/claim，失败也保留partial evidence与cleanup | V1V | 与历史SafeOp graph隔离 |

## V1 Task Order

1. `V1A`：breaking闭合live assurance scope plan；MoonECAT operation contract增加ESM与Base CoE，root组合
   Lockwire link与profile effect scope，更新operation/manifest/policy/public interface和fixture verifier
   expectations；provider result wire若未改变则显式保持r4而不机械升版；
2. `V1B`：抽取fixed Npcap host target并实现strict no-open preflight artifact/CLI；offline link必须typed拒绝；
3. `V1C`：实现guarded live VerificationRun entry、dumpcap/file CAS、独立verifier与profile-owned effect-oracle
   port；默认dry-run，不执行live；
4. `V1V`：只有exact link重新Up、机械安全manifest与effect oracle已固定时，才执行OP/PDO/SDO现场run。

## Risks And Open Questions

- current safe-cycle只发送compiled safe image，可验证RxPDO transmission与safe-state response，但
  `physical_output_verified`不能由provider/capture自行置true；需要用户选定的外部/TxPDO feedback oracle。
- V1不应把V2的hardware/wire timing或DC conversion一并声明Passed；DC scope可继续Incomplete直到V2。
- actual V1需要机械安全条件的外部事实。当前“设备在线”的历史陈述已被fresh Windows row的
  `Disconnected/0 bps`覆盖，必须重新连接并复检。
- current ifIndex是易变事实；权威identity仍是GUID/LUID/permanent MAC，permit只能绑定fresh observed index。

## Implementation Targets

- `TASKS.md`：V1转umbrella，增加V1A/V1B/V1C/V1V依赖树。
- `docs/architecture/ethercat-and-moonecat.md`：固定live scope owner与交付顺序。
- `workbench_server/composition`、MoonECAT operation/evidence、live target/verifier packages：由后续子任务实现。

## Sources

- `TASKS.md` V1、`docs/architecture/ethercat-and-moonecat.md` ESM/evidence gate，访问日期2026-08-26。
- `workbench_server/composition/moonecat_full_run_operation.mbt`、`workbench_server/ar7v`、
  `lockwire/driver/native`，访问日期2026-08-26：real session与fixed host seam。
- `MoonECAT/isochronon_provider/{main_device_adapter,full_run_evidence,operation_contract}.mbt`，访问日期
  2026-08-26：provider fact与self-verification边界。
- current Windows/Npcap/tool read-only commands，执行日期2026-08-26：本节host facts。
