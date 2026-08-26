# ECAT2-V1C3 Native VerificationRun、Capture 与 CAS 研究

## 范围

- 任务：在V1C2 static guard之后建立capture-ready后consume、fresh target reobserve、真实或injected
  `LinkSession` open、R3B1 operation复用、terminal前V1C1 oracle join及file CAS持久化。
- 默认验收：injected/native-shaped no-live；本task实现真实adapter但closeout不自动打开NIC、dumpcap或设备。
- 不包含：V1C4独立tshark/protocol verifier、claim issuer、CLI/Workbench pre-listen registration及现场Passed。

## 现有实现综述

| 来源 | 位置 | 现有行为 | 采纳/调整 | 原因 |
| --- | --- | --- | --- | --- |
| VerificationRun application | `isoproject/verification_run/application.mbt` | permit/lease/capture/environment/capture-ready/backend/provider/terminal/capture-finalize/bundle/verifier固定顺序；execute/terminal step可返回partial evidence。 | 采纳并deepening backend-open result | current `open_backend`只返回handle或raise，guard receipt/reobserve在open失败时会丢失，不能满足partial evidence。 |
| dumpcap adapter | `isoproject/verification_run/dumpcap_capture.mbt` | fixed process plan、stream IDB ready、bounded finish/abort。 | 直接组合 | 不解码协议payload，符合capture owner边界。 |
| file persistence | `isoproject/verification_run/persistence.mbt`、`isoproject/storage` | `FileVerificationPersistence`把authorization/journal/evidence/bundle/assessment写入shared file CAS并在session nonce存在时拒绝replay。 | 直接组合 | 提供restart replay gate；storage root由composition指定，不来自ProjectDocument。 |
| V1B target | `workbench_server/fixed_npcap_target` | Ready-only target；`reobserve()`在caller open前再次比较exact Windows row且不打开Npcap。 | 直接组合 | real session adapter必须在capture ready和guard consume之后调用。 |
| V1C2 guard | `workbench_server/composition/moonecat_full_run_*guard*.mbt` | manifest/target/oracle/safe image短期pin；mutable guard explicit consume once，receipt immutable。 | 直接组合 | receipt、manifest、expectation和oracle identity必须进入bundle；guard本体不得reopen。 |
| R3B1 operation | `workbench_server/composition/moonecat_full_run_operation.mbt` | 接受already-running caller-owned `LinkSession`与output authority，执行provider safe cycles并保留provider/trace partial evidence。 | 包装复用 | native wrapper只负责post-capture session lifecycle和guard/oracle，不复制PDO/ESM/CoE语义。 |
| V1C1 oracle | `profile_cia402/effect_oracle*.mbt` | request/observation/external evidence strict join；只有eligible independent source confirmed result可physical effect pass。 | terminal前调用 | bundle同时保存identity/expectation/request/observation/evidence，transport/pcap/provider不能替代external source。 |
| AR7V native slice | `workbench_server/ar7v/{target,ports}.mbt`、`workbench_server/cmd/ar7v/main.mbt` | named mutex、dumpcap、target reobserve、native LinkSession、file CAS的已验证模式。 | 复用模式，不复用identity operation入口 | full-run需要自己的program/manifest/guard/oracle及R3B1 provider adapter。 |

## 关键设计

### Backend-open partial evidence

将`VerificationOperationPort::open_backend` breaking改为返回`VerificationBackendOpenResult`：completed必须带
handle且无failure，failed必须无handle并可带最多16个bounded evidence。application先接管successful handle再merge
evidence，保证merge失败仍会abort；failed result直接把guard receipt/reobserve等证据冻结到Incomplete bundle。
这比让capture artifact携带非capture authority或把实际open失败伪装成`backend-opened`更符合stage ownership。

### Guarded operation wrapper

root composition增加generic session-open port和single-use guarded operation wrapper：

1. `open_backend`确认application已经完成capture-ready的调用顺序；
2. 用同一monotonic clock在manifest窗口内consume V1C2 guard；
3. 记录oracle identity、expectation、manifest和receipt artifacts；
4. fresh reobserve并记录exact target artifact；
5. open/取得caller-owned session，再构造并调用R3B1 `MoonEcatFullRunOperationPort`；
6. execute原样委托R3B1；
7. successful provider step之后建立V1C1 request，`reach_terminal`先observe并保存request/observation/external
   evidence，再无条件尝试R3B1 terminal；oracle非eligible或任一步失败均返回partial evidence并保持cleanup ownership。

real adapter只使用`FixedNpcapHostTarget`构造run configuration/catalog、`reobserve()`与
`LinkSession::prepare/open`；injected adapter返回fixture session但仍走同一wrapper和application顺序。

### Dumpcap 与 file CAS

native factory组合`DumpcapVerificationCapturePort<NativeHostProcessPort>`、fixed provider capture filter、
`NativeDirectoryStorageFileSystem`/`FileStorage`/`FileVerificationPersistence`。permit由entry按exact
composition/program/config/binding/target/effects新建，nonce等于program session；CAS的journal replay gate在permit
consume前执行。V1C3 verifier固定产生九项Incomplete且不签claim，V1C4再替换独立verifier/issuer。

## 安全与失败不变量

- guard不得在capture ready前消费；reobserve不得在guard receipt前发生；LinkSession不得在reobserve前open。
- open failure必须保留已有manifest/receipt/reobserve evidence；若session曾取得ownership，返回failed前必须abort。
- output authority只接受本次fresh permit digest和exact plan/provider session/effects；guard receipt不是permit或authority。
- oracle必须在provider successful step之后、caller-owned LinkSession terminal之前调用；无eligible confirmed joined result时
  bundle必须Incomplete且V1C3 verifier仍不能产生Passed/claim。
- file CAS session replay必须在lease/permit前拒绝；process restart不能通过重建guard绕过已持久化session nonce。
- injected/no-live tests不得调用real target、native process、native storage或live session open。

## 实现目标

- `isoproject/verification_run/application.mbt`及tests：backend-open result/evidence-preserving seam。
- `workbench_server/composition/moonecat_full_run_guarded_{operation,artifact}*.mbt`：generic guarded wrapper、oracle join与no-live tests。
- `workbench_server/moonecat_full_run_native/`：fixed target/session、dumpcap/file CAS native factory和injected persistence tests。
- architecture/TASKS/public `.mbti`、all-target/workspace/boundary/audit；单一root commit。

## 实现与验证

- `VerificationOperationPort::open_backend` breaking改为`VerificationBackendOpenResult`：completed必须转移一个handle，
  failed不得转移handle但可保留最多16个unique bounded artifacts；application先接管successful handle再merge evidence，
  因此merge失败仍能abort。AR7V、R3B1和scripted application tests已同步，无compat alias。
- composition新增generic `MoonEcatFullRunSessionOpenPort`/evidence-preserving session result和single-use guarded wrapper。
  open evidence固定oracle identity、expectation、manifest、execute receipt、post-capture target reobserve及可得partial-open
  trace；R3B1 provider step返回后无论success/failure都调用V1C1 oracle，valid result的request/observation/external
  payload全部加入step，正常terminal只负责finish trace，failure/cancel由application调用abort。
- `workbench_server/moonecat_full_run_native`新增唯一显式effectful对象：constructor要求exact Ready preflight+derived
  target、Native composition/program/manifest/guard/oracle和caller-supplied native filesystem capability；
  `execute_once(false)`在capture/NIC前拒绝。true路径组合fresh deadline/permit/config、fixed dumpcap filter、named
  mutex、V1B preflight content-addressed Environment evidence、fresh reobserve、`LinkSession::prepare/open`、R3B1、
  V1C1 oracle和`FileVerificationPersistence`；本task verifier固定九项Incomplete、`NoVerificationClaimIssuer`。
- injected NativeMode full application success保留12项evidence并逐项从FileStorage CAS读取；依次严格重开oracle
  identity→expectation→manifest→receipt→request→observation→external evidence并重建eligible contract result，随后
  rebooted filesystem在permit/lease前拒绝same session。另覆盖missing explicit、reobserve/open partial evidence、
  provider failure仍调用oracle、oracle failure abort、post-capture pre-execute cancel、capture partial与lease cleanup。
- fresh-eyes audit修复2项High：backend-open raise会丢失已消费guard/reobserve证据；provider failure会跳过最关键的
  independent oracle。修复3项Medium：V1B preflight canonical未入CAS、session partial-open abort trace丢失、
  duplicate evidence cleanup detail/stage来源不闭合；并以1项Low拆分552-line lifecycle与184-line artifact helper。
  最终audit/review `PASS`，无未解决Critical/High/Medium/Low。
- targeted VerificationRun/composition/native/AR7V/full-run fixture四目标各`84/84`；workspace check为148个既有
  warning、0 error，tests为wasm`1614/1614`、wasm-gc`1614/1614`、JS`1615/1615`、native`1652/1652`；
  package boundary为96 packages、222 Lockwire/IsoProject sources、54/54 interfaces、0 violation；新增文件warning
  73为0，fmt/info/public `.mbti`/diff-check均PASS。
- HTTP/frontend/Hurl/lifecycle/browser未改；native effectful对象只编译未调用，all-target测试使用fixture session、
  synthetic independent sensor和MemoryStorageFileSystem。未启动dumpcap、未打开Npcap/NIC/device、未发送现场frame、
  未写真实CAS root，也未产生live/runtime/physical-output/timing Passed或claim。

## 来源

- `TASKS.md` V1C2/V1C3/V1C4/V1V，访问日期2026-08-26。
- `docs/architecture/ethercat-and-moonecat.md` V1C order，访问日期2026-08-26。
- `isoproject/verification_run/{application,dumpcap_capture,persistence}.mbt`，访问日期2026-08-26。
- `workbench_server/fixed_npcap_target/{preflight,target}.mbt`，访问日期2026-08-26。
- `workbench_server/composition/moonecat_full_run_operation.mbt`及V1C2 guard files，访问日期2026-08-26。
- `profile_cia402/effect_oracle*.mbt`，访问日期2026-08-26。
- `workbench_server/ar7v/{target,ports}.mbt`、`workbench_server/cmd/ar7v/main.mbt`，访问日期2026-08-26。
