# ECAT2-V1A0：Full-run Live Assurance Scope Owner Plan

## Scope

- Task：在任何 live open 前，固定 full-run assurance scope 的 owner、canonical identity、V1/V2
  evidence track、schema/digest 传播和 nested/root 提交边界。
- Runtime stage：architecture/research only；不打开 Npcap、不连接设备、不发送 frame。
- Evidence class：current MoonECAT operation contract、root composition/policy/VerificationRun、
  `profile_cia402` 和历史 AR7V link scope。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| MoonECAT operation contract | `MoonECAT/isochronon_provider/operation_contract.mbt` | `moonecat.run-cyclic` r4 固定 RxPDO、TxPDO、WKC、DC configuration、DC lock 五个 protocol scope | Replace in nested owner | final MainDevice 已产生 ESM/Base CoE facts，但 current contract 未要求它们 |
| provider result wire | `MoonECAT/isochronon_provider/main_device_adapter.mbt`、`full_run_evidence.mbt` | `moonecat.run-cyclic-result.v4` 已携带 ESM/PDO/WKC/CoE/DC typed facts，live/runtime/output/timing self-verification flag 固定 false | Preserve r4 | 本任务改变 operation assurance contract，不改变 provider result byte schema |
| root policy/binding | `workbench_server/composition/moonecat_full_run_{project,operation}.mbt` | policy 和 request 直接从 operation 五个 scope 构造，所有 no-live fixture 返回五个 Incomplete | Replace in root owner | link 与 profile effect 不属于 MoonECAT operation contract，但必须进入完整 live request |
| link scope | `workbench_server/ar7v_contract/contract.mbt` | 历史 exact identity slice 已固定 `lockwire.windows-npcap.link-io` | Reuse without alias | V1B 再抽取 protocol-neutral fixed target；V1A 不复制第二个 link identity |
| profile owner | `profile_cia402` | 已拥有 CiA 402 state/Object Contract/protocol semantics，但尚无 safe-output effect assurance identity | Deepen | external effect 解释不能进入 MoonECAT core 或 Lockwire |
| VerificationRun | `isoproject/verification_run` | 一个 request 固定一个 verifier identity和最多 16 个 exact scopes；assessment 必须完整覆盖 expected set | Adopt | owner plan 可生成九个 scope；V1 verifier 对 DC 两项返回 Incomplete，V2 后续独立闭合 |

## Accepted Exact Scope Plan

root `MoonEcatFullRunLiveAssurancePlan` 必须用 closed owner 和 evidence track 固定以下九项，按
canonical operation identity 排序后参与 digest：

| Operation | Owner | Track | Meaning boundary |
| --- | --- | --- | --- |
| `lockwire.windows-npcap.link-io` | Lockwire link | V1 | exact admitted link 的 frame I/O；不解释 EtherCAT payload |
| `moonecat.esm-op` | MoonECAT protocol | V1 | exact plan 的 ESM 到 OP、terminal fallback 与 cleanup protocol facts |
| `moonecat.cyclic-rxpdo` | MoonECAT protocol | V1 | controller-to-device cyclic transmission facts；不等于外部物理效果 |
| `moonecat.cyclic-txpdo` | MoonECAT protocol | V1 | device-to-controller cyclic observation facts |
| `moonecat.cyclic-wkc` | MoonECAT protocol | V1 | per-datagram expected/actual WKC facts |
| `moonecat.base-coe` | MoonECAT protocol | V1 | Base CoE/SDO request、response、deadline、mailbox recovery facts |
| `cia402.safe-output-effect` | `profile_cia402` | V1 | profile/application owner 对 safe image 外部效果的解释与 oracle 结果 |
| `moonecat.dc-register-configuration` | MoonECAT protocol | V2 | EtherCAT DC register configuration/readback facts |
| `moonecat.dc-register-lock` | MoonECAT protocol | V2 | EtherCAT DC register lock/unlock facts；不等于 host/wire timing conversion |

约束：

- MoonECAT operation contract只包含七个 MoonECAT protocol scope，升为 r5；不得包含 link 或
  `cia402.safe-output-effect`。
- provider result wire未改变，因此显式保持 `moonecat.run-cyclic-result.v4`；operation revision 与
  result schema revision 不要求机械同步。
- root live plan组合七个 protocol scope、一个既有 link scope和一个 profile-owned effect scope，
  并固定 owner、track、environment、operation digest、profile manifest digest及自身 schema/digest。
- root policy和 VerificationRun expected scopes使用完整九项；no-live fixture必须返回九个
  `Incomplete`、零 claim，不能只验证 protocol 子集。
- V1 independent verifier可以只把七个 V1 scope评为 Passed，同时对两个 V2 DC scope保持
  Incomplete；不得把 deterministic DC facts升级为hardware/wire timing或clock-conversion Passed。
- 实验阶段 breaking 更新 current operation/manifest/policy/project/runnable/composition identity，
  不保留 r4 compatibility alias，不重签历史 SafeOp graph。

## Schema And Digest Propagation

```text
MoonECAT run-cyclic r5 operation digest
  -> provider-owned full-run template / root asset digest
  -> root provider manifest v2 digest

operation digest + link scope + profile manifest/effect scope + owner/track
  -> MoonEcatFullRunLiveAssurancePlan v1 digest
  -> assurance policy r2 digest
  -> ProjectRevision / Runnable / composition / program / permit / bundle
```

provider manifest只固定 provider-owned operation/template/profile binding closure；它不得吸收
Lockwire或CiA 402 semantics。完整 live scope plan由root单独持有并进入root composition digest。

## Task And Commit Boundary

`MoonECAT/` 是独立 Git repository，root 当前将该目录视为 untracked；一个提交无法原子包含两个
repository。因此 V1A 按 owner 拆分：

1. `ECAT2-V1A1-MOONECAT-PROTOCOL-SCOPE-EXPANSION`：nested 单独提交 run-cyclic r5、ESM/Base
   CoE scope、template/consumer/public interface/docs/TASKS；
2. `ECAT2-V1A2-ROOT-LIVE-ASSURANCE-SCOPE-PLAN`：root 消费 nested r5，新增 typed owner/track
   plan、profile effect identity、manifest/policy/fixture/Workbench/external consumer convergence，单独提交；
3. V1A umbrella只有 V1A1/V1A2 均通过 audit/validation 后才 Done。

这不是兼容迁移；root在 V1A1 提交后、V1A2 提交前允许短暂编译不一致，但不得在该中间状态发布、
执行 live 或标记 V1A Done。

## Risks And Negative Gates

- 不允许 root 重写 ESM/CoE/PDO/WKC/DC payload 或 verifier protocol decoder。
- 不允许 MoonECAT core import `isoassurance`、Lockwire target或CiA 402 profile。
- 不允许 profile effect assessment仅由 provider artifact或 pcap 自签；V1C 必须提供独立 oracle port。
- 不允许漏掉额外/重复/未知 owner、operation、track，或让声明顺序改变 plan/policy digest。
- 不允许 no-live fixture产生 Passed、claim、live/runtime/physical-output/timing truth。
- 不允许删除两个 DC scope以便 V1全绿；它们必须留在同一 expected set中等待 V2。

## Implementation Targets

- nested：`MoonECAT/isochronon_provider/{operation_contract,full_run_plan_template}.mbt`、tests、
  external consumer、public `.mbti`、README/ARCHITECTURE/TASKS。
- root：`profile_cia402`、`workbench_server/composition`、full-run fixture、Workbench typed/API/Hurl/
  lifecycle/external consumer、current docs/TASKS。
- validation：四 target owner tests、workspace/external consumer、`moon info`/public `.mbti`、package
  boundary、Hurl/lifecycle/browser、fresh-eyes audit。

## Sources

- `docs/research/ecat2-v1p-live-readiness-and-task-tree.md`，访问日期 2026-08-26：V1 owner gap与任务顺序。
- `MoonECAT/isochronon_provider/operation_contract.mbt`、`main_device_adapter.mbt`、
  `full_run_evidence.mbt`，访问日期 2026-08-26：current operation/result/scope边界。
- `workbench_server/composition/moonecat_full_run_{project,operation}.mbt`、
  `isoproject/verification_run/application.mbt`，访问日期 2026-08-26：root expected-scope与单 verifier
  contract。
- `workbench_server/ar7v_contract/contract.mbt`、`profile_cia402/`，访问日期 2026-08-26：existing
  link identity与application profile owner。
