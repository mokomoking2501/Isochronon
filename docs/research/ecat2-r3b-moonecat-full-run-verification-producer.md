# ECAT2-R3B：MoonECAT Full-Run Verification Producer 研究

## Scope

- Task：把R2 exact full-run composition、R3A multi-evidence lifecycle与MoonECAT P2-010/P2-011
  接成唯一full-run VerificationRun producer，并分别提供headless/CLI和Workbench入口。
- Runtime stage：fresh VerificationRun permit消费后，caller-owned running LinkSession上的final
  MainDevice safe-cycle program、provider terminal artifact与Lockwire finish/abort trace。
- Evidence class：local composition、deterministic simulation/replay/fault/no-live NativeMode、public
  `.mbti`、CLI与Workbench contract；实机Npcap/device/pcap/tshark由V1单独验收。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| exact full-run composition | `workbench_server/composition/moonecat_full_run_project.mbt` | 四个pre-run mode共享exact ProjectRevision/asset/operation/plan，只改变mode/backend/runnable identity | Adopt | operation adapter必须拒绝任一pin substitution |
| multi-evidence lifecycle | `isoproject/verification_run/application.mbt` | execute/reach/abort可返回bounded artifacts+failure并冻结同一bundle | Adopt | provider terminal与Lockwire trace不再二选一 |
| provider evidence | nested `3b489f7` P2-010 | completed/cancelled/failed/incomplete result→strict canonical artifact | Adopt opaque | root只做content-address wrapper，不解释PDO/WKC/CoE/DC |
| safe-cycle program | nested `053d7c3` P2-011 | provider内部从compiled plan生成safe image，执行bounded arm→OP→cycles→finish | Adopt | root不得拼装RxPDO bytes或复制cycle executor |
| historical AR7V port | `workbench_server/ar7v/ports.mbt` | exact request/consumed permit、caller-owned LinkSession、provider artifact、finish/abort trace | Reuse lifecycle pattern | identity target已retired，不复用其protocol result或fixed composition |
| Workbench EtherCAT action | `workbench_server/composition/moonecat_workbench_surface.mbt` | 现有14 actions全部blocked；action closure只收到client request、active revision digest与只读ProductionAdmission projection | Reject as R3B1 authority | projection没有ConsumedRunPermit；ProductionRun grant不能代替fresh VerificationRun permit |
| generic Workbench verification | `WorkbenchApplication::execute_verification` | headless entry结果投影到`/api/verification` read model | Reuse later with active-project gate | 当前没有typed start route，也不能让任意entry绕过active project |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| exact program | `MoonEcatFullRunProgram` | composition + bounded cycle count + run nonce，在session创建前产生 | 完整digest进入session identity，使RunConfiguration与permit传递固定program而非只在evidence中记录 |
| exact binding | `MoonEcatFullRunOperationBinding` | immutable getters + request factory | 从actual running session、program与composition一次冻结backend/binding/config/runnable/effects/scopes |
| operation lifecycle | `MoonEcatFullRunOperationPort` | existing `VerificationOperationPort` | root只拥有permit/session/evidence lifecycle，provider拥有EtherCAT semantics |
| success | execute provider artifact；reach finish trace | R3A multi-artifact step | 同一VerificationRun bundle保留两个owner artifact |
| failure/cancel | recover P2-010 artifact where available；abort provider then LinkSession | failed execute + abort step | 不吞错、不建第二bundle；pre-result startup error明确可无provider artifact |
| mode matrix | same port over exact Simulation/Replay/Fault/Native session config | fixture/test only | production无mode-specific executor分支 |
| CLI | one no-live fixture executable over same application entry | R3B1 | 证明headless/CLI convergence，不冒充Npcap live |
| Workbench | explicit verification action holding server-owned entry/request | R3B2 | 与Production `StartRun`分离并核对active ProjectRevision |

## Risks And Open Questions

- `prepare_ethercat_main_device_session`在返回session前若startup失败，P2-010 run result尚不存在；R3B1
  只能保留typed failure与Lockwire abort trace，不可伪造provider terminal artifact。
- output authority是caller-owned single-use capability；operation port只消费，不公开构造“万能authority”。
- P2-011只执行compiled safe image；任意RxPDO input、application SDO及现场external effect oracle继续
  属于V1，不得把fixture OP升级为physical-output verified。
- Workbench现有`ProductionAdmissionReadModel`是只读投影，不能被R3B1/R3B2转换回permit；R3B2必须
  增加server-owned verification launch state并拒绝client-only digest授权。
- NativeMode fixture保持`live_io=false`，实际`native.npcap` session只在V1明确权限/现场窗口中创建。
- 初版binding只把`cycle_count`加入execution-context evidence，没有进入permit绑定的
  `RunConfiguration`；同一permit可被不同cycle program复用。R3B1必须在session创建前形成program
  digest，并让session/config/request/permit全链路固定它，不能把事后evidence当作authorization。

## Implementation Targets

### R3B1

- `workbench_server/composition/moonecat_full_run_operation.mbt`：pre-session program pin、binding、
  exact validation、operation port。
- `workbench_server/composition/moonecat_full_run_operation_wbtest.mbt`：四mode、success/failure/cancel、
  provider artifact+trace、permit/session substitution。
- `isoproject/verification_run/model.mbt`：只读permit digest getter供exact consumed receipt join。
- `workbench_server/cmd/moonecat_full_run_fixture/`：同一entry的no-live CLI。
- external consumer、README/architecture/TASKS、public `.mbti`、audit/validation。

### R3B2

- `workbench_api/ethercat.mbt`：与Production StartRun分离的typed verification action。
- `workbench_server/application`与`composition`：active project/server-owned entry/one-time lifecycle。
- `workbench_server/cmd/main`、frontend、Hurl/lifecycle/browser：HTTP/UI闭环。

## Sources

- root R2/R3/R3A implementation与`docs/research/ecat2-r3a-verification-operation-partial-evidence.md`，
  访问日期2026-08-26：exact composition、blocked Workbench surface和multi-evidence lifecycle。
- nested commits`3b489f7`、`053d7c3`及其research，访问日期2026-08-26：canonical full-run
  evidence与provider-owned safe-cycle seam。
- `docs/architecture/{project-activation,real-backend-and-assurance,ethercat-and-moonecat}.md`，访问日期
  2026-08-26：VerificationRun/ProductionRun、permit、owner和live evidence边界。

## R3B1 Implementation

- `MoonEcatFullRunProgram`在创建LinkSession前固定composition/runnable/operation/network-plan、
  bounded cycle count和run nonce；完整64-hex digest成为session identity，actual
  `RunConfiguration.digest`、request、permit nonce和consumed permit因此传递固定同一program。
- `MoonEcatFullRunOperationBinding`只接受one resolved link、already-running exact backend/mode/
  binding/config/session/program；request factory冻结target/verifier/scopes/effects。operation port
  single-use消费caller-owned output authority，调用nested P2-011 safe-cycle seam，不解析任何
  EtherCAT payload。
- provider completed/failed terminal均转为P2-010 content-addressed artifact；success由LinkSession
  `finish`追加trace，failure/cancel由provider stop/cancel与LinkSession `abort`追加可得artifact。
  output-authority receipt必须等于fresh consumed permit digest；合法但foreign receipt保留provider
  artifact并使bundle为`Incomplete`。
- `workbench_server/moonecat_full_run_fixture`和native CLI复用同一
  `VerificationRunApplicationEntry`；Simulation/Replay/Fault/no-live Native均执行8个safe cycles，
  report显式输出session/program/config/permit/bundle/provider/trace provenance，五个assessment全部
  `Incomplete`且不签claim。CLI只接受无参数、exact `--mode MODE`和`--help`。
- external consumer只经public package执行fixture并检查六个digest；R3B1没有HTTP/UI route，现有
  Workbench action也没有获得VerificationRun authority。

## Fresh-Eyes Audit

最终结果：`PASS`，Critical/High/Medium/Low未解决项均为0。迭代中发现并修复：

- High：初版cycle count只进入事后execution-context evidence，没有被permit/config授权；改为
  pre-session program digest并补8/9-cycle substitution回归。
- High：provider output-authority receipt未与consumed permit digest闭合；增加exact receipt join，
  foreign valid receipt仍保留P2-010 artifact。
- Medium：operation contract上限可高于fixed MainDevice verification policy；program在session/permit
  前同时核对两者上限。
- Medium：oversized provider错误可能超过R3A 4096-byte step bound并丢partial artifact；改为bounded
  detail或content digest。
- Medium：request/foreign-consumed-permit、pre-execute cancel、output-authority startup failure和handle
  release缺少直接回归；现均证明拒绝在provider/output effect前或完成terminal cleanup。
- Medium：CLI曾接受unknown/extra argv且README遗漏native target；parser改为closed shape，actual
  首轮默认wasm拒绝后修正文档为`--target native`并重跑。
- Medium：fixture report缺program/config/permit provenance；增加public defensive report fields和
  bundle/request一致性检查。
- Low：新R3B1源文件warning 73已清零；任务外既有warning和两个用户formatter drift未改。

## Validation

- composition all-target：四目标各`32/32`；verification_run各`28/28`；fixture各`1/1`；CLI native
  `2/2`。
- native CLI：`--help`及simulation/replay/fault/native-contract全部成功；unknown argv exit `1`；
  四个report均`cycles=8 assessments=5 link_terminal=true`且live/runtime/physical-output/
  wire-timing全部false。
- external consumer：wasm/wasm-gc/JS各`1571/1571`，native`1606/1606`；all-target check
  `67`个既有warning、0 error。
- root workspace check：`67`个既有warning、0 error；tests wasm/wasm-gc`1585/1585`、
  JS`1586/1586`、native`1620/1620`。
- package boundary：四目标各`25/25`；oracle `93` packages、`222` sources/interfaces、
  `54/54` required generated interfaces、0 violation。
- targeted `moon fmt`/`--check`、`moon info`与public `.mbti` review、new-source warning 73、
  owner/no-live negative scan和`git diff --check`均`PASS`。
- Hurl/lifecycle/browser/bundle release N/A：R3B1未改变HTTP/API/frontend，不打开NIC/Npcap/dumpcap、
  不连接设备、不执行真实output或生成live/timing/Class B/CTT/certification evidence；R3B2/V1继续
  分别承担Workbench launch和现场闭环。
