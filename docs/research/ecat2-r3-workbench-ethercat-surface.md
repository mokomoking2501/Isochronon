# ECAT2-R3：Workbench EtherCAT Typed Surface

## Scope

- Task：在R2 final MainDevice composition和R4 breaking cleanup之后，为Workbench增加EtherCAT
  Bus/Topology、Profile/Mapping、Commissioning、Run/Stop、PDO、SDO/OD、Diagnostics、DC/Timing、
  Capture/Evidence分区的typed read/action contract、server route和frontend panel。
- Runtime stage：final provider seam的control/read adapter；本任务不打开NIC、不创建LinkSession、
  不执行plan、不生成permit/grant/claim或现场evidence。
- Evidence class：exact immutable full-run composition/network-plan projection、typed API canonical codec、
  headless application gate、HTTP/Hurl/lifecycle/frontend/browser tests。

## Existing Implementation Survey

| Surface | Current implementation | Decision | Reason |
| --- | --- | --- | --- |
| shared API | `workbench_api/api.mbt`六个顶层read model和route-specific codec | Extend with one EtherCAT aggregate model plus typed action request/response | 不增加generic schema dispatch |
| headless application | `WorkbenchApplication`只持project/run/artifact/verification/admission state | Add provider-neutral `EtherCatSurfaceRegistration` closure | application不能import MoonECAT |
| composition root | R2 `exact_vt_ex_ca20_full_run_project_composition`持有exact revision/runnable/plan | Build the registration here | 只有composition可导入具体provider |
| server | `/api/project`等exact routes | Add `GET /api/ethercat` and `POST /api/ethercat/action` | route仍使用shared typed codec |
| frontend | 六panel typed decoder/client | Add EtherCAT panel and action form | browser不解析PDO/SDO payload |
| live producer | R2 closure为zero-assignment operation-only Runnable，无session/permit/output authority | Keep every effectful action blocked | R3不能伪造V1/V2/V3 evidence或第二runtime |

## Interface Decision

- `EtherCatWorkbenchReadModel`聚合九个typed section；每个section只投影provider-owned plan/operation
  metadata或明确的`NotObserved`，绝不把configured值伪装成online observation。
- action使用closed `EtherCatActionKind`和action-specific boundary：PDO/SDO只提交device/object和
  opaque canonical input digest，不传raw EtherCAT/CoE bytes；server从current operation派生effects。
- request固定project-revision/runnable/operation/target identity，并可携带permit/grant digest；headless
  application和composition registration逐项返回typed gate。当前所有可能产生I/O/状态变更的action
  均`Blocked`，原因精确为missing active full-run application session/permit/grant/output authority/
  provider operation seam。
- GET projection和blocked action均不改变application state；active project、catalog或backend变化不能
  热切换registration。未来producer必须替换registration action closure，而不是在UI/server复制
  MainDevice或CoE状态机。

## Validation Targets

- API strict canonical codec、section/action invariants、stale/malformed/ambiguous target negative tests；
- composition exact plan projection、defensive arrays、all pre-run modes不改变network-plan truth；
- application action gate、HTTP GET/POST、Hurl/lifecycle、typed external consumer和frontend decoder/state-write gate；
- all-target check/tests、`moon info`/public `.mbti`、package-boundary、formatter、docs/TASKS backfill；
- no NIC/capture/device/live/timing/output claim。

## Implemented Slice

- `workbench_api/ethercat.mbt`新增九个section、closed `EtherCatActionKind`十四项、strict
  canonical read/request/response codec。provider identity保持字符串pin而不写死某个实现；
  `Configured/NotObserved/Blocked/Active/Terminal/Failed`各自约束optional digest/session/result，
  disabled/enabled action与`blocked_reason`互斥，permit/grant只能成对出现。
- `workbench_server/application`只新增`EtherCatSurfaceRegistration` closure，不导入MoonECAT。
  application每次用current activated project重建`ProjectRevisionRecord` digest，并只把trusted
  `ProductionAdmissionReadModel`传给composition；浏览器提交的permit/grant digest不成为真相。
- `workbench_server/composition`从R2 exact VT EX CA20 full-run composition纯投影profile、mapping、
  ENI、network plan、run-cyclic r4、PDO size/WKC、CoE/DC capability。默认application仍激活原双协议
  offline project，因此`active_project_selected=false`；十四个action均disabled，action response逐项
  返回project/runnable/operation/target/active-project/action-registration/production-admission/
  permit/grant/provider-session gate，固定`executed=false`。
- native server新增`GET /api/ethercat`和`POST /api/ethercat/action`；frontend新增EtherCAT panel和
  typed StartRun gate按钮。Hurl覆盖configured与not-observed分离、blocked action和malformed SDO；
  served Node client覆盖七个read route及一个typed action。workspace外consumer独立编译/解码新API。

## Audit Notes

fresh-eyes review先后发现并修复四项设计/回归问题：

1. 初版API把`provider_id`固定为`moonecat`且boundary只接受当前blocked snapshot，会使未来真实
   producer无法复用同一schema；已改成provider-neutral pin和分状态一致性约束。
2. 初版projection来自独立R2 composition，却没有证明它就是Workbench current active project；
   已增加application-owned exact revision比较，默认明确返回`active_project_selected=false`。
3. 初版permit/grant gate只是固定false，future seam仍可能误信client digest；已改成application把
   trusted production admission传给composition，再对operation/runnable/target/permit/grant逐项比较。
4. lifecycle发现既有`replace-project-valid.json`仍固定R4之前的MoonECAT profile/provider/policy digest，
   导致后续project replacement 422；已按current code-owned default project exact pin机械更新。
5. 初版各section只做局部校验，topology/mapping identity、process-image slice和CoE capability count
   可以彼此矛盾；补齐cross-section invariant后又暴露MoonECAT input slice使用combined process-image
   absolute offset（output region从0开始，input region从总output octets开始），已按owner真实坐标校验，
   未在Workbench私自归一化。

最终代码审计不把configured plan升级为online observation，不解析PDO/SDO payload，不创建NIC、
`LinkSession`、capture、permit/grant或provider session。Browser runtime discovery返回空列表，因而
实际desktop/mobile视觉和点击验收保留为tooling residual；不得把Hurl/Node测试称为browser PASS。

## Validation Result

- `moon check --target all`：PASS，67个既有warning、0 error。
- targeted：`workbench_api`四目标各`13/13`，application各`3/3`，composition各`21/21`，
  frontend JS `1/1`，server cmd native `1/1`；workspace外typed consumer四目标各`18/18`。
- full workspace：wasm `1568/1568`、wasm-gc `1568/1568`、JS `1569/1569`、native
  `1601/1601`。
- `moon info`/public `.mbti` review、targeted `moon fmt --check`、PowerShell AST、Node
  `--check`、`hurlfmt --check`、Markdown relative links和`git diff --check`均PASS。
- package-boundary oracle：91 packages、222 sources、Workbench API/frontend/application具体
  provider依赖违规均0。
- deterministic frontend bundle：gzip `90085` bytes，SHA-256
  `e50abe64df6be7f50c6d2f98aa24098a19436ae3e04cdea5e0a8bba4f59f386b`；lifecycle port
  9088中Hurl `26/26`、served Node 7 read routes/1 action、server/port cleanup均PASS。
- Browser runtime discovery：`[]`，因此browser visual/interaction为未验证residual；本轮没有
  打开NIC/capture、连接device、创建`LinkSession`/permit/grant、执行plan或产生live/timing/
  physical-output/Class B/CTT/certification claim。

最终fresh-eyes audit/review：`PASS`；Critical/High/Medium/Low未解决项均为0。

## Sources

- `docs/architecture/ethercat-and-moonecat.md` E09/Object semantics与Workbench，访问日期2026-08-26。
- `docs/architecture/decision-ledger.md` D20/D41/D47/D48、A20、E09、EA07，访问日期2026-08-26。
- root R2 commit `cd0bf57`、R4 commit `0864431`及nested `934c7ef`，访问日期2026-08-26。
- current `workbench_api`、`workbench_server/{application,composition,cmd/main}`、
  `isoproject_workbench_frontend/app`，访问日期2026-08-26。
