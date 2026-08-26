# ECAT2-V1C2 Safety Manifest 与 One-Time Guard 研究

## 范围

- 任务：在root composition中固定exact compiled safe image、V1B Ready target、V1C1 effect expectation/oracle、机械安全确认和server-owned execute-once guard。
- 运行阶段：live open之前的static authorization composition；本任务默认dry-run，不reobserve、不创建`LinkSession`/permit/output authority、不启动capture或发送frame。
- 证据类别：current architecture、MoonBit public interface、V1B/V1C1 contract、R3B1 program与local deterministic test。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| V1C1 profile oracle | `profile_cia402/effect_oracle*.mbt` | identity/expectation/request/observation/external evidence/result已closed，只有effect/class compatible independent source可physical-effect-pass eligible。 | 采纳 | safety manifest必须pin expectation与oracle identity，不能自行重写profile semantics。 |
| V1B fixed target | `workbench_server/fixed_npcap_target` | 只有Ready preflight可产生`FixedNpcapHostTarget`；target持有preflight/binding/catalog/tool pins，`reobserve`仍留给open前。 | 采纳 | guard只接受真实target object，不接受client raw digest或历史grant。 |
| R3B1 program | `workbench_server/composition/moonecat_full_run_operation.mbt` | `MoonEcatFullRunProgram`在session前pin composition/runnable/operation/network-plan/cycle-count/run nonce。 | 采纳 | manifest和receipt必须pin program/session，不能只pinproject。 |
| compiled safe output | `MoonECAT/network_plan/types.mbt`、`MoonECAT/main_device/session.mbt` | 每个device output slice携带safe bytes；MainDevice按total output image填零后复制slice。 | 采纳 | root按同一算法materialize exact image并计算raw SHA-256，不解释PDO/object语义。 |
| generic permit | `isoproject/activation/activation.mbt` | `RunPermit`已single-use并pin operation/config/effects，但不拥有机械安全事实。 | 保持分离 | safety guard是permit之前的额外deployment authority，不能把booleans塞进generic permit。 |
| Workbench verification registration | `workbench_server/composition/moonecat_workbench_verification.mbt` | server在listen前持有exact launch closure，client只触发request id。 | 后续采纳 | V1C4应持有guard；V1C2不增加HTTP/client manifest字段。 |

## 抽象与接口提案

| 关注点 | 提议抽象 | 调用面 | 适配原因 |
| --- | --- | --- | --- |
| exact safe image | `moonecat_full_run_compiled_safe_output_digest` | manifest builder、V1C3 authority | 复现MainDevice zero-fill+slice copy并raw SHA-256，保持root只做composition join。 |
| target pin | private immutable preflight/binding/catalog/target tuple | manifest/guard | public入口只从`FixedNpcapHostTarget`提取；test使用package-private pure pin，不伪造public live target。 |
| safety manifest | `MoonEcatFullRunSafetyManifest` | server/deployment composition | pin project revision/runnable/composition/network plan/program/session/target/safe image/oracle/procedure/confirmation evidence与短期窗口；四项机械确认必须全true。 |
| default dry-run | `MoonEcatFullRunGuardedDryRunReport` | CLI/Workbench preview | bounded canonical report只说明ready/issues，`live_executed=false`，不能转换回guard/receipt。 |
| execute capability | `MoonEcatFullRunExecuteGuard` | V1C3 server-owned launch | 只能由exact target+manifest+oracle构造；`consume_once`还要求explicit execute-once并拒绝expiry/replay。 |
| consumed proof | `MoonEcatFullRunExecuteReceipt` | V1C3 open adapter/evidence | immutable reopenable receipt pin guard/manifest/preflight/binding/catalog/program/session/oracle与consume time；它不是permit或output authority。 |

## 安全不变量

- manifest仅接受Native composition与matching program；safe-image digest必须等于current compiled network plan的exact bytes。
- manifest必须pin V1B Ready target的preflight、resolved binding和catalog digest；client字符串、旧preflight artifact或旧claim均不能替代target object。
- `procedure_digest`和`confirmation_evidence_digest`必须是exact lowercase SHA-256；`emergency_stop_verified`、`axis_mechanically_secured`、`load_path_safe`、`personnel_clear`全部为true。
- manifest有效期为`confirmed_at_ns < expires_at_ns <= confirmed_at_ns + 15 min`；guard arm/consume均在该窗口内。
- dry-run report永远`live_executed=false`且没有到guard的转换API；guard在missing flag、expired或replay时不产生receipt。
- guard consume不执行I/O；V1C3仍必须在capture ready后fresh `target.reobserve()`，再open backend。

## 风险与开放问题

- manifest只证明composition持有一份operator/deployment确认及evidence pin，不等于functional-safety certification或现场事实已验证；V1V仍需真实procedure/evidence artifact和operator window。
- V1C2不持久化mutable guard；只持久化manifest、dry-run report和consumed receipt，避免从bytes重建one-time capability。
- exact safe image当前是25-byte zero image，但实现必须从plan materialize，禁止hardcode长度或内容。
- current fresh V1B仍`link-offline`；positive tests只能使用package-private pure target pin，不能声称public Ready/live evidence。

## 实现目标

- `workbench_server/composition/moonecat_full_run_guard.mbt`：safe-image materialization、fixed target pin与manifest。
- `workbench_server/composition/moonecat_full_run_execute_guard.mbt`：mutable execute-once guard与immutable receipt。
- `workbench_server/composition/moonecat_full_run_guard_report.mbt`：default no-open dry-run report与closed issue set。
- `workbench_server/composition/moonecat_full_run_guard_reopen.mbt`：manifest/report/receipt strict reopen；不提供guard reopen。
- `workbench_server/composition/moonecat_full_run_guard_wbtest.mbt`：positive synthetic pin、offline/default dry-run、mismatch/expiry/replay/client-authority negative与defensive copy。
- `workbench_server/composition/moon.pkg`：`@crypto`和decimal parser import。
- `docs/architecture/ethercat-and-moonecat.md`、`TASKS.md`：current boundary、验证与下一V1C3依赖回填。

## 实现与验证

- root composition已实现exact safe image、27-field safety manifest、closed dry-run report、mutable
  process-local execute guard和immutable receipt；public manifest入口只接受V1B `Ready` artifact及其derived
  `FixedNpcapHostTarget`，没有client raw digest builder。manifest/report/receipt均bounded、defensive copy并支持
  expected-digest/byte-exact reopen；guard没有canonical bytes或reopen入口。
- manifest固定Native composition、program/session、fixed target/preflight observed time、binding/catalog、当前25-byte
  compiled zero safe image digest`61126de1b795b976f3ac878f48e88fa77a87d7308ba57c7642b9e1068403a496`、
  V1C1 expectation/oracle、procedure/evidence/operator及四项机械确认；确认不得早于preflight且窗口最多15分钟。
- fresh-eyes audit先发现portable report未双向闭合manifest/oracle presence与issue、rejected preflight可保留单边
  binding/catalog、receipt consume可早于preflight，以及safe-image length使用resource而非MainDevice实际ENI source
  四项Medium；现已通过fixed target约束、重建preflight pin、structural self-digest negative、consume时序和
  ENI/resource exact join修复。最终audit/review `PASS`，无未解决Critical/High/Medium/Low。
- targeted composition四目标各`38/38`；warning 73新增文件0，`moon info`为78个既有warning/0 error；workspace
  check为148个既有warning/0 error，tests为wasm`1605/1605`、wasm-gc`1605/1605`、JS`1606/1606`、
  native`1643/1643`；package boundary为95 packages、222 sources、54/54 interfaces、0 violation；fmt、
  public `.mbti`、no guard reopen/no I/O scan与diff-check均PASS。
- HTTP/frontend/Hurl/lifecycle未改。浏览器仅对既有`moonecat-full-run-verification` no-live composition做回归：
  gate在副作用前blocked，verification经12个gate生成terminal bundle且九项assessment仍Incomplete、0 claim；该回归
  不执行V1C2 guard，也不构成live evidence。V1C2未创建permit/LinkSession/capture、未打开NIC/device或发送frame。

## 来源

- `TASKS.md` V1C1/V1C2/V1V，访问日期2026-08-26：accepted task dependency与hardware blocker。
- `docs/architecture/ethercat-and-moonecat.md`，访问日期2026-08-26：safe image、mechanical safety、oracle与delivery order。
- `profile_cia402/effect_oracle.mbt`、`effect_oracle_reopen.mbt`，访问日期2026-08-26：profile-owned future effect evidence contract。
- `workbench_server/fixed_npcap_target/{target,preflight,artifact}.mbt`，访问日期2026-08-26：Ready-only target与no-open facts。
- `workbench_server/composition/moonecat_full_run_operation.mbt`，访问日期2026-08-26：pre-session program与R3B1 authority/lifecycle join。
- `MoonECAT/network_plan/types.mbt`、`MoonECAT/main_device/session.mbt`，访问日期2026-08-26：compiled safe-output materialization行为。
- `isoproject/activation/activation.mbt`，访问日期2026-08-26：RunPermit single-use boundary。
