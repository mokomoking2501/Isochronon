# ECAT2-R3A：Verification Operation Partial Evidence 研究

## Scope

- Task：让`VerificationOperationPort`的provider execute、backend terminal和abort step以bounded
  multi-artifact result返回partial evidence与typed failure，避免错误路径在MoonECAT terminal artifact
  和Lockwire trace之间二选一。
- Runtime stage：VerificationRun application lifecycle；permit/capture/backend/persistence/verifier owner不变。
- Evidence class：local application model、scripted failure fixture、AR7V identity port、public `.mbti`；
  本任务不打开NIC/capture/device，不执行MoonECAT full-run。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| Verification application | `isoproject/verification_run/application.mbt` | execute返回一个artifact；reach/abort返回零或一个；任何raise只留下detail | Replace result shape | P2-010可恢复failed/incomplete provider artifact，但当前application无法持久化 |
| frozen bundle | `isoproject/verification_run/model.mbt` | evidence数组bounded、content-address去重、bundle在verifier前冻结 | Preserve | multi-artifact仍进入同一bundle truth，不建第二journal/artifact owner |
| AR7V identity port | `workbench_server/ar7v/ports.mbt` | provider result在execute返回，Lockwire trace在reach/abort返回 | Migrate | success本来就是两个stage两个artifact；新shape不改变identity semantics |
| scripted lifecycle | `isoproject/verification_run/application_wbtest.mbt` | 覆盖每个stage failure、cleanup failure、duplicate evidence和持久化 | Extend | 可直接证明partial artifact在provider/terminal/abort失败时仍被bundle保留 |
| MoonECAT P2-010 | `MoonECAT/isochronon_provider/full_run_evidence.mbt` | completed/cancelled/failed/incomplete均可生成canonical provider artifact | Downstream prerequisite | R3B必须在execute failure后把terminal artifact交回application |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| step result | `VerificationOperationStepResult` | `completed(artifacts)` / `failed(artifacts, detail)` | failure不是exception-only control flow；partial evidence与失败原子返回 |
| bounds | 最多16项、内部digest唯一、failure detail 1..4096 | defensive `artifacts()`、`failure_detail()` | 与request scope/evidence bundle bounds同量级，阻止port无限扩张 |
| execute failure | application先合并artifact，再把ProviderOperation stage标FailedAfterPermit | existing run loop | provider terminal evidence不被catch丢失，backend仍进入abort cleanup |
| terminal failure | 合并partial artifact并保留backend handle供abort | `reach_terminal` result | partial finish/trace和后续abort evidence可共存 |
| abort result | 返回artifact并可同时报告cleanup failure；返回后port必须不再持有handle | `abort_backend` result | bundle保留最大可得证据且明确Incomplete，不无限重试 |
| duplicate gate | 每step和跨step都按content address拒绝 | existing `verification_push_evidence` | 不弱化single artifact truth |

## Risks And Open Questions

- `VerificationCapturePort`仍是单artifact/exception shape；本任务只修正已证明阻塞P2-010/R3B的
  operation side，不顺带重构capture。
- `open_backend`在handle产生前失败时没有provider/trace artifact，继续使用typed exception合理。
- failed step返回后backend是否仍active按method固定：execute/reach failed会进入abort；abort返回后port
  必须删除handle，即使result同时报告cleanup incomplete。
- 本任务不把offline scripted evidence提升为live，也不改变assurance claim gate：Incomplete bundle仍不得
  接受Passed assessment。

## Implementation Targets

- `isoproject/verification_run/application.mbt`：step result、trait签名、stage/evidence/failure merge。
- `isoproject/verification_run/application_wbtest.mbt`：multi-artifact、partial failure、cleanup evidence、
  duplicate/bounds/defensive回归。
- `workbench_server/ar7v/ports.mbt`：identity operation迁移到completed step result。
- `compat/external_consumer/`：workspace外public API/trait消费。
- `docs/architecture/real-backend-and-assurance.md`、`TASKS.md`：lifecycle和R3B dependency回填。

## Sources

- `isoproject/verification_run/{application,model,persistence}.mbt`，访问日期2026-08-26：唯一
  VerificationRun lifecycle、bundle和artifact graph。
- `workbench_server/ar7v/{ports,target}.mbt`，访问日期2026-08-26：当前identity operation/trace
  成功与abort路径。
- `MoonECAT/docs/research/ecat-p2-010-full-run-evidence-artifact.md`与nested commit`3b489f7`，访问日期
  2026-08-26：full-run terminal artifact需求与no-live边界。

## Implementation Result

- `VerificationOperationStepResult`是opaque public value；`completed`/`failed`构造时限制每step
  0..16项、内部content digest唯一、failure detail为1..4096 UTF-8 bytes，并对输入和getter数组
  defensive copy。
- application对execute、reach和abort统一合并multi-artifact；failed execute/reach保留handle进入abort，
  successful reach在合并证据前先确认terminal ownership已经转移，abort无论completed/failed均先释放handle。
- 跨step duplicate不会丢弃此前已经合并的合法partial artifact，也不会覆盖provider原始failure detail；
  bundle仍由既有content-address gate和single frozen lifecycle持有。
- AR7V identity operation迁移到step result；abort错误转为failed step并删除内部handle，避免异常路径残留
  backend state。workspace外`isoproject_activation_consumer`证明opaque public构造、defensive getter和digest。

## Audit Result

### Result

`PASS`，无未解决Critical/High/Medium/Low finding。

### Findings Fixed

1. successful `reach_terminal`已经关闭backend，但跨step duplicate在证据合并时抛错会再次调用abort；
   ownership转移现先于证据合并，并增加“不二次abort”回归。
2. failed step同时携带duplicate artifact时，duplicate错误覆盖原provider failure；merge现保留并拼接两者，
   同时继续保留最大可得合法artifact。
3. AR7V `abort_backend`在Lockwire abort或trace artifact转换失败时保留内部handle；现将其转为无artifact
   failed step并在返回前删除handle。

### Boundary Review

- public `.mbti`只新增opaque `VerificationOperationStepResult`及三个trait method返回类型的breaking迁移；
  没有公开wire DTO或可绕过校验的JSON constructor。
- 本任务是offline/static与deterministic fixture验证；没有创建真实MoonECAT full-run producer、打开NIC、
  连接device、capture frame或形成live/timing/output evidence。

## Validation Result

- `moon check --target all`：67个既有warning，0 error。
- `moon test isoproject\\verification_run --target all`：四目标各`28/28`。
- `moon test workbench_server\\ar7v --target all`：四目标各`2/2`。
- `moon test --target all`：wasm`1571/1571`、wasm-gc`1571/1571`、js`1572/1572`、
  native`1604/1604`。
- workspace外`compat/isoproject_activation_consumer`：check 1个既有warning/0 error；tests
  `847/847/847/870`。
- `moon test lockwire\\test\\package_boundary --target all`：四目标各`25/25`；
  `scripts/check-package-boundaries.ps1`：91 packages、222 sources、0 violation。
- changed task path `moon check --warn-list +73 --output-json`：0 hit；`moon info` public API reviewed；
  targeted `moon fmt`、`git diff --check` PASS。
- Hurl、server lifecycle、browser、bundle download不受本任务接口迁移影响，N/A。
