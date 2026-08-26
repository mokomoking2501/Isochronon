# E5VBV：Workbench 浏览器可视证据闭环

## Scope

- Task：在用户已连接的受支持Edge extension中，打开fresh localhost Workbench
  `ar7vf-fixed`只读projection，补齐E5VBV的DOM、console、desktop/mobile viewport与截图证据。
- Runtime stage：已接受artifact graph的只读Workbench projection；browser路径只允许loopback HTTP
  读取、页面reload与viewport/layout检查，不点击VerificationRun/ProductionRun。最终自动回归可运行
  existing special deterministic/no-live VerificationRun Hurl fixture，但不得打开Npcap或连接device。
- Evidence class：tracked frontend/server source、existing E5VB accepted graph、fresh native localhost process、
  controlled Edge DOM/console/viewport/screenshot。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| E5VB accepted graph | `workbench_server/e5v_evidence`、`docs/research/e5vb-workbench-device-revalidation-and-browser-gate.md` | `ar7vf-fixed` strict重开accepted identity bundle、2个Passed assessment、2个claim和historical grant；不会恢复current ProductionAdmission | Adopt read-only | E5VBV只补visual gate，不重跑、重签或扩大claim |
| Workbench server | `workbench_server/cmd/main/main.mbt` | loopback listener；`--evidence-snapshot ar7vf-fixed`与default composition可在listen前组合；HTTP不提供rerun/sign/admit override | Adopt | fresh visual process可以只读投影fixed graph |
| frontend owner | `isoproject_workbench_frontend/app/main.mbt` | 单一frontend bundle；header/actions与两列grid，`max-width:850px`切单列，`pre`有bounded scroll/wrap | Verify in browser | source CSS不是visual evidence，仍需DOM/viewport/screenshot和overflow facts |
| earlier E5VB browser gate | `docs/research/e5vb-workbench-device-revalidation-and-browser-gate.md` | Browser runtime存在但inventory为`[]`，因此没有DOM/console/viewport/screenshot | Supersede blocker only | 用户2026-08-26连接extension后已有可控Edge tab，旧设备证据保持不变 |
| R3B2 browser run | `docs/research/ecat2-r3b2-workbench-verification-action.md` | 9093 special composition已证明no-live verification action，但不是E5VB accepted snapshot | Reject as E5VBV evidence | 不能用另一composition的页面替代本task fresh fixed projection |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| visual target | fresh default Workbench + `ar7vf-fixed` snapshot，独立loopback port | existing native server argv | 不新增第二UI、route或evidence truth |
| DOM closure | exact Project/Run/Artifact/Host/Verification/Production Admission/EtherCAT panels与typed status | browser accessibility DOM | 证明浏览器实际解码并渲染，不以HTTP body替代 |
| layout closure | desktop与mobile宽度分别记录inner/scroll/client geometry、overlap/overflow facts | browser page evaluation + screenshots | 把source media query提升为实际render evidence |
| console closure | fresh reload后console warning/error计数为0 | browser diagnostic log | 发现decode/runtime UI异常，不把empty Hurl log冒充browser console |
| persistence boundary | screenshot仅作为fresh browser visual evidence；tracked research记录可复核facts，ignored build目录可保存本机副本 | research/TASKS | 不把截图digest提升为protocol/live claim，也不污染CAS graph |

## Risks And Open Questions

- external Edge是否允许程序化resize需fresh验证；若window resize被浏览器策略拒绝，不能凭CSS source声称
  mobile visual PASS，必须保留mobile residual或使用同一受支持extension的实际窄窗口。
- `ar7vf-fixed`包含历史accepted live identity graph；页面读取不产生新live evidence，且不得把identity
  claim扩大为PDO/SDO/DC/timing/multi-slave或current production authorization。
- 当前root仍有两个用户-owned code drift及两个nested worktree；本docs/evidence task不得暂存它们。

## Implementation Targets

- `docs/research/e5vbv-workbench-browser-visual-evidence.md`：记录fresh process/browser facts、截图、audit与validation。
- `docs/research/e5vb-workbench-device-revalidation-and-browser-gate.md`：仅追加visual blocker closure，不改写历史现场证据。
- `TASKS.md`：E5VBV从Blocked移入Archived Done；不提升V1V/E5V等hardware scope。
- code/public `.mbti`/HTTP/Hurl/frontend bundle：预期无变化；如浏览器揭示真实缺陷再拆独立实现任务。

## Fresh Visual Execution

2026-08-26使用fresh release server在`127.0.0.1:9094`启动default composition与
`ar7vf-fixed` snapshot。受支持Edge extension实际加载`Isochronon Workbench`，而不是HTTP body、
Node DOM或静态source替代：

- accessibility DOM完整包含Project、Run、Artifact、Host、Verification、Production Admission、
  EtherCAT七个panel以及六个control；typed status为revision 1 / RunIdle；
- Verification strict重开session`ar7v-12978000000000`和bundle
  `25924f480b886c319b9136a542d918a5a8a695041ec9959b46af7b0a791d0b61`，2个assessment
  均Passed、2个claim，evidence owners为Npcap environment、pcapng、Lockwire trace与MoonECAT
  provider；这只是E5VB历史accepted identity graph的只读projection；
- Production Admission仍为`not-observed`；EtherCAT default surface保持
  `active_project_selected=false`、`EtherCatBlocked`，PDO/SDO/DC/capture均为NotObserved；
- desktop实际CSS viewport为`1232×1274`，两列grid、7 panel、0 overlap、0 horizontal overflow；
- browser viewport capability切换到`390×844`后media query真实命中，7 panel单列、0 panel/button
  overlap、0 out-of-viewport button、0 horizontal overflow；完成后已reset回desktop；
- fresh reload、desktop、mobile和post-refresh的browser console warning/error均为0。

最终截图保存于ignored本机目录`_build/e5vbv-browser-visual-20260826-postfix/`：

| View | Browser viewport | PNG pixels | Bytes | SHA-256 |
| --- | --- | --- | --- | --- |
| desktop | `1232×1274` | `1217×1258` | `156088` | `a9f0e635444826f361e86de3a6c98cb3efb7fc6d2b08e5a724ec7f79b01df8b1` |
| mobile | `390×844` | `375×812` | `51817` | `1e99413ed8a5e7a077831c26053ac4566838d32209b28cc1dfc0facec2c66fad` |

## Implementation

首轮desktop visual audit发现typed surface的`EtherCatVerifyRun.enabled=false`与DOM按钮
`disabled=false`不一致；server仍会fail closed，但UI会诱导用户点击一个已知不可执行、声明包含
physical-output effects的动作。`isoproject_workbench_frontend/app/main.mbt`现以typed
`actions[]`为唯一按钮状态来源：

- 初始加载前button默认disabled；refresh后exact查找`EtherCatVerifyRun`；
- disabled、`aria-disabled`和title blocked reason原子同步，并为disabled button增加明确视觉状态；
- click handler再次检查同一typed action；server gate继续是最终authority；
- default fixed snapshot实测disabled/blocked reason exact，special
  `moonecat-full-run-verification`实测`enabled=true`且button恢复enabled，不是永久关闭。

没有新增API、route、evidence schema或public `.mbti`；只修改frontend interaction projection和
warning-73 cleanup。

## Audit

fresh-eyes audit/review最终`PASS`，Critical/High/Medium/Low未解决项均为0。

- Medium（已修复）：typed disabled action仍显示为可点击button，UI truth与server read model不一致；
  修复后default/special正反两条browser path分别证明disabled/enabled。
- Low（已修复）：本任务触及package启用warning 73后发现4个existing unnecessary package
  annotation；已删除并重新check为0 warning。
- evidence边界：截图和browser projection只证明UI渲染/交互状态；不重新执行、续期或扩大E5VB
  identity claims，不证明current link、PDO/SDO/DC/timing/output或ProductionAdmission。

## Validation

- frontend：`moon check isoproject_workbench_frontend/app --target js --warn-list +73`、
  `moon test isoproject_workbench_frontend/app --target js`（`1/1`）、targeted `moon fmt`、
  `moon info isoproject_workbench_frontend/app`均PASS；public `.mbti`无变化。
- release/lifecycle：fixed snapshot Hurl `4/4`、special composition Hurl `9/9`；两者typed client、
  frontend bundle、host composition和server cleanup均PASS。deterministic gzip为`107971` bytes、
  SHA-256 `33b9aefa2a50cb306a69b7cb3bc153a9d8f3da755d56d7f28103171bb7bf79e0`。
- workspace：`moon check --target all`为148个task外既有warning、0 error；
  `moon test --target all`为wasm`1597/1597`、wasm-gc`1597/1597`、JS`1598/1598`、
  native`1635/1635`。package boundary为95 packages、222 sources、54 required generated
  interfaces、全部violation count 0。
- browser：desktop/mobile DOM/layout/console/screenshot、只读Refresh graph稳定、default disabled与
  special enabled正反路径均PASS；browser viewport override已reset。
- cleanup：fresh ports`9094/9095/9096/9097`均释放，visual servers PID`20520/21188`均停止。

browser路径没有点击live/verification action；special lifecycle Hurl只执行existing deterministic/no-live
fixture并产生ephemeral九个Incomplete/0 claim，server cleanup后不成为persistent graph。本任务没有打开
Npcap、启动dumpcap/tshark、连接device、发送现场frame或产生新live claim/grant；页面展示的2个
Passed/2个claim来自历史E5VB accepted graph。

## Sources

- `TASKS.md` E5VBV，访问日期2026-08-26：visual acceptance与旧browser blocker。
- `docs/research/e5vb-workbench-device-revalidation-and-browser-gate.md`，访问日期2026-08-26：
  accepted graph、browser未闭合原因和claim边界。
- `workbench_server/cmd/main/main.mbt`、`isoproject_workbench_frontend/app/main.mbt`，访问日期
  2026-08-26：fresh server selector、DOM owner和responsive CSS。
- `docs/research/ecat2-r3b2-workbench-verification-action.md`，访问日期2026-08-26：
  已闭合但composition不同的browser precedent。
