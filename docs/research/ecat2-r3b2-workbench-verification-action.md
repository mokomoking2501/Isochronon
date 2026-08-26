# ECAT2-R3B2：Workbench Verification Action 研究

## Scope

- Task：把R3B1 exact MoonECAT full-run VerificationRun entry接入现有localhost Workbench，形成
  与Production `StartRun`分离的typed action、active-project gate、server-owned one-time authority、
  terminal read model和HTTP/UI/Hurl/lifecycle/browser闭环。
- Runtime stage：server启动前选择exact registered ProjectRevision；用户提交verification intent后，
  server生成fresh program/session/config/permit/output authority/entry并同步执行bounded no-live run。
- Evidence class：local deterministic Simulation/Replay/Fault/no-live Native contract、localhost HTTP、
  typed frontend、Hurl/lifecycle/browser；不打开Npcap/dumpcap/device，实机仍由V1。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| EtherCAT typed surface | `workbench_api/ethercat.mbt` | 九分区read model、十四个closed action、strict request/response boundary | Adopt/extend | 增加第十五个`EtherCatVerifyRun`，继续使用同一route/codec，不建raw JSON旁路 |
| action composition gate | `workbench_server/application/{composition,application}.mbt`、`composition/moonecat_workbench_surface.mbt` | composition closure只收到client request、active revision digest与只读ProductionAdmission projection | Reject as verification authority | projection没有fresh permit/entry，不能从已消费ProductionRun receipt恢复VerificationRun authority |
| generic verification projection | `WorkbenchApplication::execute_verification`、`verification_run_projection` | headless result进入`VerificationRunReadModel`并由`GET /api/verification`读取 | Adopt | R3B2只需把server-owned launch result送回已有唯一projection，不复制evidence DTO |
| default active project | `composition/default.mbt` | multi-protocol revision 1是current active；full-run surface只是candidate，因此`active_project_selected=false` | Preserve default / add pre-listen selector | default server继续blocked；专用closed selector只在listen前安装exact full-run revision |
| R3B1 operation | root commit`54179e0` | pre-session program digest→RunConfiguration/permit，四mode同port，provider+trace同bundle | Adopt unchanged | Workbench不得重新拼装cycle/permit/evidence语义 |
| no-live fixture | `workbench_server/moonecat_full_run_fixture` | 当前固定nonce并返回report | Refactor | 增加server nonce驱动、返回`VerificationRunResult`的public factory，report API继续复用同一private execution |
| native server | `workbench_server/cmd/main/main.mbt` | fixed loopback，GET verification/EtherCAT和POST EtherCAT action；startup只构造default app | Extend | 增加closed `--composition moonecat-full-run-verification`，安装必须发生在listener前 |
| frontend | `isoproject_workbench_frontend/app/main.mbt` | typed decoder/builder、Check EtherCAT Gate按钮、refresh后写state | Extend | 增加typed Verify builder/button，成功后同时刷新Verification和EtherCAT read model |
| black-box gates | `api.hurl`、`check-workbench-server-lifecycle.ps1`、typed-client script | default composition的blocked action、server cleanup、gzip/typed bridge | Preserve + separate suite | default suite不应因R3B2变成effectful；新增verification selector/Hurl/typed-client模式 |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| explicit purpose | `EtherCatVerifyRun` | existing `EtherCatActionRequest`，强制permit/grant/input/device/object全为None | client只表达intent和expected pins，不携带authority |
| trusted registration | `EtherCatVerificationLaunchRegistration` | exact record/runnable/catalog/composition/plan/operation/target pins + launch closure | generic application持pins和one launch seam，不import MoonECAT |
| pre-run project selection | `WorkbenchApplication::install_ethercat_verification` | server startup only；拒绝active runner、重复install或不匹配surface | 满足“只允许运行前切换”，不让action隐式activate project |
| one-time launch | application-owned sequence + used request ids | `submit_ethercat_action` special-case verify | replay在side effect前typed blocked；server nonce不由client permit字段决定 |
| execution | registration `launch(server_nonce)` | returns generic `VerificationRunResult` | composition/cmd closure调用R3B1 fixture factory；application只投影generic result |
| terminal response | existing `EtherCatActionResponse` + `VerificationRunReadModel` | response带session/bundle digest；GET verification带assessment/evidence/stages | 不引入第二artifact/report truth；Incomplete仍是已执行的terminal bundle |
| default safety | registration absent | Verify action advertised disabled；default Hurl仍blocked | 新能力必须显式startup selection，不能悄悄改变普通Workbench |
| HTTP/UI | existing `/api/ethercat/action` | typed builder/button；no new raw route | action taxonomy与single application entry保持一致 |

## Risks And Open Questions

- full-run ProjectRevision不能通过default project replacement catalog激活；R3B2使用closed startup
  registration选择exact revision 1，不把provider-specific catalog塞入ProjectDocument或client upload。
- Workbench generic runner provider catalog仍服务default project；verification registration是独立
  operation-only seam，不能伪造RunnerAssignment或把operation当continuous runner。
- action同步占用server mutex，但R3B1只有8-cycle deterministic bounded fixture；live/asynchronous
  progress/cancel属于V1/后续runtime，不得由R3B2 no-live结果声称。
- request id只作replay/idempotency gate；program nonce由application monotonic sequence与registration
  pins生成。无论launch成功或失败，一旦调用closure，该request id都必须永久消费。
- `VerificationIncomplete`有terminal bundle和artifact，action应标记`Completed/executed=true`并让
  verification read model表达Incomplete；不得把assessment状态压成action success/failure。
- project replacement或普通runner active后必须使verification gate失败；不得在active session热切换。
- no-live Native contract仍使用`native.npcap` identity但fixture transport不打开driver；UI/Hurl必须
  断言claims=0、assessment Incomplete和live/runtime/output/timing false provenance。

## Implementation Targets

- `workbench_api/ethercat.mbt`及tests：第十五个action和verification request boundary。
- `workbench_server/application/{composition,application}.mbt`及tests：generic registration、startup
  install、active/replay/server-authority gates、projection/state lifecycle。
- `workbench_server/composition/moonecat_workbench_surface.mbt`：disabled default Verify action；
  `moonecat_full_run_project.mbt`或新小文件：exact generic registration factory。
- `workbench_server/moonecat_full_run_fixture`：server nonce execution/result factory与regression。
- `workbench_server/cmd/main`：closed composition selector、HTTP lifecycle、startup provenance。
- `isoproject_workbench_frontend/app`：typed Verify builder/button/state refresh。
- `workbench_server/cmd/main/moonecat_verification.hurl`、lifecycle/frontend/typed-client scripts、README/
  architecture/status/TASKS/public `.mbti`/external consumer。

## Sources

- `TASKS.md` R3B2、`docs/architecture/{workbench,ethercat-and-moonecat,real-backend-and-assurance}.md`，
  访问日期2026-08-26：purpose、active project、server authority与no-live边界。
- `workbench_api/ethercat.mbt`、`workbench_server/application`、`composition/moonecat_workbench_surface.mbt`，
  访问日期2026-08-26：current typed action/read/project lifecycle。
- root commit`54179e0`及`docs/research/ecat2-r3b-moonecat-full-run-verification-producer.md`，
  访问日期2026-08-26：exact R3B1 operation/fixture/result seam。
- `workbench_server/cmd/main/{main.mbt,api.hurl}`、`scripts/check-workbench-server-lifecycle.ps1`、
  `isoproject_workbench_frontend/app/main.mbt`，访问日期2026-08-26：localhost/Hurl/frontend ownership。

## Implementation Status

2026-08-26 已完成下列实现：

- `workbench_api`新增第十五个closed action `EtherCatVerifyRun`；request只允许client提交
  request id与exact project/runnable/operation/target pins，permit/grant/device/object/input全部拒绝；
  request、target、response detail、gate和session identity均有UTF-8/octet上限；
- generic application新增private-field `EtherCatVerificationLaunchRegistration`，server在listen前安装
  exact `ProjectRevisionRecord`/`RunnableRevision`/catalog/composition/network-plan/operation/target与
  launch closure；安装会激活零`RunnerAssignment`的operation-only revision，Production `StartRun`
  明确拒绝，project replacement后verification action立即失效；
- application只在active project、exact pins、registration、server-owned authority、runner idle、
  one-time request、64次process budget全部通过后生成monotonic server nonce并调用closure；request id
  在调用前消费，launch成功或失败均不可重放；production与verification共用session freshness集合，
  trusted closure重复返回旧terminal result时第二次执行拒绝；
- terminal bundle即使因registration/freshness gate失败也以`executed=true`保留session与artifact
  digest；closure在产生result前失败则保持`executed=false`。`VerificationIncomplete`仍由action
  `Completed`表达已经执行，由唯一`VerificationRunReadModel`表达五个Incomplete assessment；
- exact composition factory把R3B1 no-live Native fixture绑定到closed startup selector
  `--composition moonecat-full-run-verification`；selector拒绝missing/duplicate value且与historical
  evidence snapshot互斥，default server继续advertise-but-disabled；
- frontend新增typed builder和`Run EtherCAT Verification`按钮，完成后刷新EtherCAT与Verification
  read model；独立Hurl/typed-client/lifecycle覆盖active project、zero assignment、server authority、
  replay、Production `StartRun`拒绝、terminal bundle、五个Incomplete、零claim及provider+trace artifact。

## Audit

fresh-eyes审计按task fit、purpose boundary、active revision、authority、replay/freshness、failure
honesty、HTTP selector、frontend refresh、public `.mbti`与no-live claim逐项复审：

- Medium：launch closure可对不同request重复返回同一旧session而仍被接受；修复为
  `session-freshness` terminal gate，并与ProductionRun共用used-session truth；
- Medium：已产生terminal bundle但result pin/freshness不满足时，response曾写成
  `executed=false`并丢artifact；修复为failed-but-executed evidence-preserving response，API boundary
  同时拒绝无failed gate、缺session或缺artifact的伪造形状；
- Medium：`--composition`曾静默接受duplicate或missing value；修复为listen前exact-one parser并
  增加直接回归；
- Medium：oversized launch异常可能突破gate detail边界；修复为768 UTF-8 bytes或content digest，
  failure request id仍在side effect前消费；
- Low：新增测试缺`utf8`/`debug`显式import及deprecated `starts_with`；均已修复。

最终fresh-eyes audit/review为`PASS`，Critical/High/Medium/Low未解决项均为0。

## Validation

- targeted：`workbench_api`四目标各`14/14`、application各`3/3`、composition各`32/32`、
  MoonECAT full-run fixture各`7/7`、frontend JS `1/1`、server native`3/3`；
- lifecycle：special composition Hurl `9/9`、default regression Hurl `26/26`，两者typed client、
  deterministic frontend bundle、host composition和server/port cleanup均`PASS`；frontend gzip为
  `90426` bytes、SHA-256 `64beb668202069820d0785bab5944c6a6751cf8bc66da4360dcbcdc886ee3e01`；
- workspace：`moon check --target all`为67个既有warning、0 error；`moon test --target all`为
  wasm`1592/1592`、wasm-gc`1592/1592`、JS`1593/1593`、native`1629/1629`；
- external module：check为67个既有warning、0 error；tests为wasm/wasm-gc/JS各`1579/1579`、
  native`1616/1616`；
- package boundary：四目标各`25/25`；oracle为93 packages、222 sources/interfaces、54/54 required
  generated interfaces、0 violation；
- `moon info`与public `.mbti`、targeted formatter、PowerShell AST、Node syntax、`hurlfmt --check`、
  warning 73和package-boundary均`PASS`；
- browser：Edge extension实际打开localhost special Workbench；首屏可见project
  `moonecat-full-run` revision 1、0 assignments、`active_project_selected=true`、15 actions且
  `EtherCatVerifyRun.enabled=true`。按钮可见/可用并完成真实click后，status显示
  `EtherCatActionCompleted`，action为`executed=true`、12 gates全部Passed；Verification read model为
  accepted/completed，bundle digest与action artifact一致，5个assessment全部Incomplete、0 claim，
  evidence同时包含MoonECAT provider与`lockwire.trace`，console warning/error为0；9093 server已
  正常取消并释放；
- 全部运行仍为deterministic/no-live Native contract：未打开Npcap/NIC/dumpcap、未连接设备、未发送
  现场frame，也未生成live/runtime/physical-output/wire-timing/Class B/CTT claim。
