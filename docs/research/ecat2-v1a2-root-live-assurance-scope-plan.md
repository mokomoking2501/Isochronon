# ECAT2-V1A2：Root Full-run Live Assurance Scope Plan

## Scope

- Task：消费nested `8ec42cb`的run-cyclic r5，在root组合Lockwire link、七个MoonECAT protocol
  scope与CiA 402 safe-output effect，形成一个canonical nine-scope VerificationRun closure。
- Runtime stage：composition/policy/no-live fixture/Workbench；不打开Npcap、不连接设备、不发送现场frame。
- Evidence class：public typed plan、ProjectRevision/Runnable/program/permit/bundle provenance和no-live
  Incomplete assessments。

## Existing Implementation Survey

| Source | Existing behavior | Decision |
| --- | --- | --- |
| nested operation | r5/result v4，七个MoonECAT protocol scope | Adopt exact；root不复制payload/decoder |
| root full-run project | 一个MoonECAT ESI device profile、manifest v1/policy r1、五scope request | Breaking replace |
| AR7V link scope | `lockwire.windows-npcap.link-io` | Reuse exact identity；V1B再抽取host target owner |
| `profile_cia402` | profile manifest/state/Object Contract owner，无effect assurance identity | Add exact `cia402.safe-output-effect` |
| VerificationRun | 一个verifier identity、最多16个exact scopes、完整assessment set | Adopt；V1对两个V2 scope保留Incomplete |

## Implementation

- 新增`MoonEcatFullRunAssuranceScopeOwner`、`MoonEcatFullRunEvidenceTrack`、
  `MoonEcatFullRunAssuranceScopeEntry`和`MoonEcatFullRunLiveAssurancePlan`；plan以UTF-8 byte
  lexical order canonical化九项，固定owner package、track、environment、verifier、r5 operation/result
  provenance、CiA 402 manifest和canonical bytes/digest，所有数组/bytes defensive。
- exact owner closure为Lockwire 1、MoonECAT 7、CiA 402 1；V1 track 7、V2 DC track 2。拒绝
  missing/duplicate、owner substitution、DC track substitution和unknown protocol scope。
- full-run `ProjectDocument`同时选择MoonECAT device profile和CiA 402 application profile；provider
  manifest升v2/revision 2但不吸收link/profile semantics，policy升revision 2并要求全部九项。
- operation binding从root plan生成expected scopes；headless fixture、Workbench read model、Hurl和typed
  client统一从5个变9个Incomplete，仍为0 claim。
- MoonECAT pin升0.4.0；`profile_cia402`和`workbench_server`模块升0.2.0并同步现有consumer pin，
  不保留旧alias或`#deprecated`入口。

## Exact Current Digests

- nested operation/catalog/template：
  `9071664bac780645316ee7548e8b56463ad2f0f03a5a2f7338f737ddeeb51ee1`、
  `4ff6491a59bd0d2690da5b60acda944b75db124dfc06233c85c1651ae0fa6d2e`、
  `836c4ed3ef87402741daf9992242d541523a7b5e030f8a8418f744b5fa30232d`；
- root asset/provider-manifest/live-plan/policy：
  `e417e0002ecf822a184e172234ec991d8eaabc07bd8e51cd081b58195a4e7178`、
  `2190230e25b6a5e70af94b5006191afc3b9be44dd26bb52b7d6b455149b7371d`、
  `9254ace2dc3c95a308b387179134e70442f0908c9b8a453ceda83c1804ebcffb`、
  `dadad49c323f08670f2817a83d3847b9ab3b0a1fc444aa2852e548cb66fa1aa3`；
- native ProjectRevision/network-plan/Runnable/composition：
  `23a4f28034686fdeff57c10b19268447e4216fb354decad52dcbac54d487cf22`、
  `4c573ab9218cf432ee64515a2aa095c0c7112743391da6ed4afe45e9478a592e`、
  `d801a598e698454a662cd3260cb31b4add5484587ddf8b8890d941f31f12d0a2`、
  `96e807590b26cb5b248db6ab8a7c7be01d6a6dc85b31d858f067f6f0ad2a5356`。

## Audit

- fresh-eyes audit/review最终`PASS`，Critical/High/Medium/Low未解决项均为0。
- 审计发现1个Medium问题：MoonBit current `String.compare`并非此contract所需的UTF-8 lexical
  order，首次实现会使root owner closure与nested canonical operation order不一致。已改为显式UTF-8
  byte comparator，并由reordered digest与exact ordered scope测试固定。
- 审计补齐missing scope和unknown protocol scope负例；duplicate、owner substitution、DC track
  substitution、defensive array/bytes与retired r4 rejection均fail closed。
- public `.mbti`确认只公开closed owner/track、immutable entry/plan、defensive accessors和
  `profile_cia402` effect identity；未公开构造器，外部consumer只能取得已校验current plan。

## Validation

- composition/profile/fixture合计四target各44/44；新增plan negatives后的composition四target各
  34/34；workbench API/application合计各17/17；server native 3/3；
- workspace外provider-composition consumer为wasm/wasm-gc/JS各1581/1581、native 1618/1618；
- special Hurl 9/9、default Hurl 26/26，typed client/lifecycle/port cleanup均PASS；
- deterministic frontend bundle为107696 bytes、SHA-256
  `f90dc25650156d9792aee6e1fbf4e0ece2a0928b8f72461a1421d3d99c17693b`。source未改；相对R3B2
  cache的体积变化来自module-version触发current toolchain重新生成core strconv代码，重复构建字节一致；
- `moon check --target all`完成858 tasks、150个既有warning、0 error；`moon test --target all`
  为wasm/wasm-gc 1594/1594、JS 1595/1595、native 1631/1631；93-package boundary oracle扫描
  222 sources/54 generated interfaces且0 violation；targeted `moon fmt`、`moon info`、Node syntax、
  `hurlfmt --check`、PowerShell AST和`git diff --check`均PASS；
- Edge extension实际页面加载r5/result-v4，点击`Run EtherCAT Verification`后得到
  `EtherCatActionCompleted`、12/12 gates、九个exact Incomplete、0 claim；provider-owned与
  `lockwire.trace` evidence均可见，DC保持`EtherCatNotObserved`，wire timing/clock conversion为
  false，console warning/error为0。
- 一次snapshot update期间native linker曾报`LNK1201` PDB write conflict；残留进程检查为空，随后
  normal rerun和最终全量测试均PASS，归类为瞬时构建并发而非产品缺陷。

## Negative Boundaries

- plan/fixture不产生Passed或claim，不打开NIC/capture/device；
- provider manifest不包含link或CiA 402 semantics；MoonECAT contract不包含external effect；
- profile effect不能由provider artifact/pcap自行签发；V1C必须提供独立oracle port；
- V1不得删除两个V2 DC scope，也不得把register fact升级为wire timing/clock conversion proof；
- 历史SafeOp artifact/assessment/claim不重签、不升级。

## Sources

- `docs/research/ecat2-v1a0-live-assurance-scope-owner-plan.md`，访问日期2026-08-26：accepted
  owner/track/schema与提交边界。
- nested `8ec42cb`及`MoonECAT/docs/research/ecat-p2-012-run-cyclic-assurance-scope-expansion.md`，
  访问日期2026-08-26：r5/result-v4 owner contract。
- `workbench_server/composition/moonecat_full_run_{assurance,project,operation}.mbt`、
  `profile_cia402/`、`isoproject/verification_run`，访问日期2026-08-26：root implementation seams。
