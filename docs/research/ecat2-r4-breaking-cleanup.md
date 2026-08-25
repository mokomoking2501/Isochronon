# ECAT2-R4：Root Breaking Cleanup

## Scope

- Task：在nested `934c7ef`已删除historical SafeOp provider API后，删除root全部current
  SafeOp producer/composition/verifier/CLI和应用profile consumer，恢复只面向identity r1与final
  MainDevice run-cyclic r4的workspace。
- Runtime stage：replacement后的root composition/application/release closure；不增加执行行为。
- Evidence class：current source/public `.mbti`/package dependency、all-target tests、external consumer、
  package-boundary oracle和文档状态。
- Non-goals：不删除CAS/Git中的历史artifact/assessment/claim；不重签旧AR7M7V evidence；不为
  retired API添加alias/deprecated facade；不打开NIC/capture/device；不实现R3 Workbench action。

## Existing Implementation Survey

| Surface | Current location | Decision | Reason |
| --- | --- | --- | --- |
| SafeOp composition | `composition/moonecat_safeop_{asset,project}.mbt`及tests | Delete | provider operation/target已不存在，且final full-run composition已由R2替换 |
| operation bridge | `composition/moonecat_operation_contract.mbt` | Keep identity/full-run, delete SafeOp branch | root contract只能消费current catalog entry |
| full-run negative test | `moonecat_full_run_project_wbtest.mbt` | Remove retired-substitution fixture, retain active-mode rejection | deleted composition不能继续作为current test fixture |
| SafeOp runner | `ar7v/safeop_{target,ports}.mbt`、`cmd/ar7m7` | Delete | current executable会调用已删除provider executor |
| verifier | `cmd/ar7v_verifier` | Keep identity branch, delete SafeOp branch/signing admission | current verifier不得重算retired schema |
| AR7 contract | `ar7v_contract` | Delete producer budgets; retain explicitly historical bounded environment decoder | generic CAS/history仍需可读，但不能表现为current runnable/verifier |
| CiA 402 profile | `cia402_safeop_readonly_observation_*` | Delete | 只被retired SafeOp project消费；full application profile仍保留 |
| external consumer | `compat/provider_composition_consumer` | Delete SafeOp probe, keep identity/full-run | current public compatibility proof只覆盖current seams |
| module dependency | root consumers pin `MoonECAT@0.2.0` | Update to `0.3.0` | 与nested breaking metadata一致；不发布 |

## Abstraction And Interface Decision

- current execution graph只允许`ProjectRevisionRecord`→full-run composition/network plan→caller-owned
  Lockwire `LinkSession`→final MainDevice；identity inspection仍是独立commissioning operation。
- historical SafeOp graph仍可由generic CAS/claim model按digest读取；专用environment bytes decoder改为
  `HistoricalAr7m7SafeOpEnvironmentEvidence`，只解析固定schema，不包含执行预算、permit或verifier
  selection。
- `profile_cia402`保留generic CiA 402 application contract/protocol，不保留为已删除provider operation
  定制的SafeOp observation profile。
- root README/architecture/status/migration只把SafeOp记为historical evidence，不能列为current
  catalog、composition、CLI、verifier或capability。

## Risks And Validation Targets

- 删除范围跨composition、verification和profile，必须用`rg`和generated `.mbti`证明无current producer
  漏网；历史TASKS/research/ADR命中允许保留但需明确时点/retired边界。
- identity verifier和full-run R2 composition必须保持green，不能用删除整个AR7V/evidence子系统掩盖
  owner问题。
- root two user code drifts、nested repositories和MoonECAT user dirt不纳入本任务。
- 验证包括targeted package tests、external consumer、workspace四目标、package-boundary、formatter、
  `moon info`、Hurl/lifecycle/bundle适用性审查和`git diff --check`。

## Sources

- nested commit `934c7ef`与`MoonECAT/docs/research/ecat-p2-009-breaking-api-and-maturity-cleanup.md`，
  访问日期2026-08-26：retired public surface和0.3.0 boundary。
- root commit `cd0bf57`与`docs/research/ecat2-r2-network-plan-and-base-master.md`，访问日期
  2026-08-26：final full-run replacement已经消费。
- `TASKS.md` ECAT2-R4、ADR-0011 EA06/EA07/EB10和current source import scan，访问日期
  2026-08-26：root cleanup scope与historical decoder exception。

## Implementation

- 删除`composition/moonecat_safeop_{asset,project}`及tests、`ar7v/safeop_{target,ports}`、
  `cmd/ar7m7`完整executable package；root operation bridge/catalog test只接受identity r1和
  final run-cyclic r4。
- `cmd/ar7v_verifier`删除SafeOp assessment/external-join分支和claim-signer eligibility，继续保留
  current identity verifier；`ar7v_contract`删除SafeOp run/permit/resource/verifier constants，只保留
  明确命名的`HistoricalAr7m7SafeOpEnvironmentEvidence`固定字节decoder。
- 删除`profile_cia402`中只服务retired operation的八字段SafeOp observation contracts/protocol；
  generic CiA 402 application contract/protocol保留。
- external composition consumer删除SafeOp probe并只证明identity/final full-run；root与consumer
  MoonECAT dependency pin同步到nested `0.3.0`，不发布、不tag、不push。
- 删除SafeOp project时暴露的通用selected-asset helper依赖被迁回final full-run owner并改为
  full-run-specific private helper；package-boundary oracle删除旧verifier composition依赖和AR7M7
  exact-package要求，反向新增retired package重入拒绝。
- README、current capabilities、EtherCAT architecture、backend/assurance、migration、ADR和decision
  ledger均区分current code与historical AR7M7V CAS/claim。

## Audit

fresh-eyes audit按current catalog、single executor、package DAG、public `.mbti`、historical evidence
read-only、SemVer pin、CLI/verifier side effect和no-live claim逐项复审。首轮发现2项Medium：final
full-run resolver仍依赖被删除SafeOp source中的shared helper；package-boundary oracle仍要求retired
verifier composition import和AR7M7 package。前者迁入final owner，后者收紧为current identity
verifier exact shape并增加retired-package negative regression。另将历史environment decoder breaking
重命名并删除全部producer budget/admission，以免误认current capability。最终`PASS`，Critical/High/
Medium/Low未解决项均为0。

## Validation

- `moon check --target all`：67个既有warning、0 error；
- targeted profile/composition/ar7v/ar7v-contract四目标分别`3/3`、`19/19`、`2/2`、`5/5`；
  identity verifier native`1/1`；package-boundary四目标`25/25`；
- workspace tests wasm/wasm-gc/JS/native为`1562/1562`、`1562/1562`、`1563/1563`、
  `1595/1595`；standalone provider-composition consumer为`1546/1546`、`1546/1546`、
  `1546/1546`、`1579/1579`；
- package oracle：91 packages、222 sources、0 violation；targeted formatter、`moon info`/public
  `.mbti`、retired producer/root version/current-doc scan和`git diff --check`均`PASS`；
- frontend bundle保持`gzip=71270`、SHA-256
  `bbdd24b234e321920cbc1b129acb4951fd6866abeab8b7ce52836c6a128aaf95`；HTTP/API/frontend
  route未变化，Hurl/lifecycle/browser gate不适用；
- 未打开NIC/capture/device，未执行full-run plan或历史SafeOp schema，不新增live/timing/
  physical-output/Class B/CTT/certification claim；两处root用户code drift、nested repositories和
  nested user dirt未纳入。
