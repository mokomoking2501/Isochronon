# ECAT2-R1 统一生产入口研究

## Scope

- Task：把 MoonECAT `ECAT-P2-001` 的 closed production operation catalog 接入 root
  composition、assurance policy、verification/production permit 和 CLI application entry。
- Runtime stage：运行前 exact operation selection 与 provenance 固定；不改变 EtherCAT wire
  algorithm，不打开 NIC、不执行 capture、不连接设备。
- Evidence class：public `.mbti`、composition/external consumer/all-target regression；不是 live
  evidence。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| nested operation contract | `MoonECAT/isochronon_provider/operation_contract.mbt` | exact identity r1 与 SafeOp r2 contract 绑定 family、ID、schema、requirements、effects、budget、cleanup、scope、filter、digest。 | Adopt as stack-owned truth | root 不应重新解释 EtherCAT operation metadata。 |
| identity composition | `workbench_server/composition/moonecat_identity.mbt` | 独立读取 raw ID/schema/filter，并在 manifest/composition digest 重复拼字段。 | Replace | raw API 已删除，且重复字段可漂移。 |
| SafeOp asset/project | `workbench_server/composition/moonecat_safeop_{asset,project}.mbt` | asset、policy、manifest 分别读取 raw operation 和 assurance scope。 | Replace | operation contract 应作为一个原子 provenance 输入。 |
| RunPermit/CLI effects | `workbench_server/ar7v/safeop_target.mbt`、`cmd/ar7v`、`cmd/ar7c`、`cmd/ar7m7` | 三成员 effect 数组在多个入口手写。 | Replace | effect 必须从 selected contract 做 exhaustively typed mapping，不能用 label/string。 |
| external consumer | `compat/provider_composition_consumer` | 只固定 identity 的 ID/schema/filter。 | Extend | 需要从 workspace 外证明 identity/SafeOp 都暴露同一 typed contract 与 root effect projection。 |

`moon check workbench_server/composition --target all` 的迁移前基线按预期以 14 个 removed
raw API reference 失败；这不是新 wire failure，而是 nested breaking interface 要求 root 同步迁移。

## Abstraction And Interface Proposal

root 不复制一套 EtherCAT operation 类型。`MoonEcatIdentityComposition` 与
`MoonEcatSafeOpAssetBundle` 各自持有 exact
`@isochronon_provider.ProductionOperationContract`，公开面只保留 contract getter 和 generic
effect projection；原 operation ID/result schema/filter/scope 镜像 getter 已删除。manifest、
asset、composition digest 写入 operation identity、revision 和 contract digest，不再逐字段重建
第二份 truth。

`moonecat_operation_effects` 以 pattern match 覆盖 nested 六成员 effect enum，并返回 root
`@activation.OperationEffect`；identity/SafeOp target、VerificationRun、ProductionAdmission 和
RunPermit 都消费这个投影。新增 enum 成员会令 root 编译失败，禁止 string fallback。当前两个
operation 仍只有 open/transmit/volatile mutation，不含 persistent mutation、physical output 或
fault injection。

contract budget 是 provider protocol upper bound。composition 在运行前验证 identity policy 的
slave/transaction 限额，以及 SafeOp policy 的 cycle/evidence 限额不超过 selected contract；root
`RunBudget` 继续约束 frame/trace/duration，二者不互相 silent clamp。cleanup 与 result schema 保持
typed contract provenance，由 nested operation 执行并由 root tests 固定。

active session 不热切换：project provider manifest 与 root composition digest 包含 exact contract
digest，Runnable/RunPermit 再固定 runnable、provider operation、backend binding 和 run
configuration；request matcher 从 immutable target 取 exact effects。catalog 变化只能形成新的
pre-run composition/runnable，不能修改已构造 target。

provider operation ID 与 assurance admission scope 是两个 contract 字段，不能因 SafeOp
当前字符串相同而合并。`RunPermitSubject`、verification request 和 bundle 使用 operation ID；
`AssurancePolicy`、grant selector 和 claim scope 使用 contract assurance scope。identity 的
`inspect-bus-identity` 与 `moonecat.inspect-bus-identity` 回归专门固定这一差异。

## Implementation Targets

- `workbench_server/composition`：exact contract ownership、budget checks、exhaustive effect mapping、
  manifest/composition provenance，删除 assurance decoder dependency。
- `workbench_server/ar7v` 与三个 CLI：只从 immutable target/composition 取得 effects。
- `compat/provider_composition_consumer`：外部固定 identity/SafeOp typed contract、budget、cleanup、
  scopes 和 root effects。
- public `.mbti`、README/architecture/TASKS：记录 replacement 和 no-live boundary。

## Risks And Non-Goals

- 本任务不把 Lockwire lifecycle 放回 MoonECAT，也不让 root 解析 ESI/PDO/SDO/WKC/DC。
- contract catalog 不代表 future family 已实现；只有 catalog entry 是 capability。
- 不修改当前 AR7V 历史 evidence/claim；digest 变化只影响新的 offline composition provenance。
- nested runtime ownership 收敛由下一独立 `ECAT-P2-002` 提交完成。

## Sources

- `MoonECAT/isochronon_provider/pkg.generated.mbti`, accessed 2026-08-05：new catalog/contract public
  interface 与 retired raw metadata。
- `isoproject/activation/activation.mbt`, accessed 2026-08-05：root closed six-effect
  `OperationEffect`、exact `RunPermit` provenance。
- `workbench_server/composition`、`workbench_server/ar7v`、`workbench_server/cmd/{ar7v,ar7c,ar7m7}`,
  accessed 2026-08-05：现有 composition、application entry 与重复 effect arrays。
- ADR-0010 E02；`docs/architecture/ethercat-and-moonecat.md`：唯一
  IsoProject→Lockwire→MoonECAT production path 与 pre-run-only selection。

## Post-Closeout Boundary Oracle Audit

2026-08-05 后续全 workspace 审计发现实际 package 已按已完成裁决合法增加
`ar7v_deployment → MoonECAT/isochronon_provider`，且 AR7M7 CLI 参数修复合法增加
`moonbitlang/core/env`，但 exact package-boundary allowlist 仍停留在旧 shape。实现与 unit
test 均通过，失败只发生在 real-workspace descriptor oracle。已把两项 exact import 同步到
`count_ar7v_verifier_dependency_shape`；未放宽其他依赖规则。修复后 PowerShell descriptor
collector、MoonBit oracle、targeted package-boundary tests、`git diff --check` 和 fresh-eyes
audit/review 均 `PASS`，Critical/High/Medium/Low 为 0；不涉及 NIC、capture 或 live evidence。
