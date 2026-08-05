# AR7M17 AR7M7 SafeOp CLI argv Fail-Closed

## Scope

- Task：修复 `workbench_server/cmd/ar7m7` 完全忽略 native argv、任何参数都直接进入
  `execute_ar7m7()` 的运行前安全缺口。
- Trigger：AR7M16 fresh-eyes sibling scan。`ar7m7` 是 fixed Windows/Npcap/VT EX CA20
  SafeOp live executable，能够创建 permit、启动 dumpcap、打开 NIC、下载 PDO 配置并执行
  1000-cycle read-only LRD；未知参数不能被忽略。
- Boundary：只收口 CLI dispatch，不改变已由 AR7M7V 验证的 zero-user-argument operation、
  SafeOp provider config、capture/CAS/verifier/claim、target 或协议语义；本任务不再执行设备 run。

## Existing Implementation Survey

| Source | Current behavior | Decision |
| --- | --- | --- |
| `workbench_server/cmd/ar7m7/main.mbt` | `main` 不调用 `@env.args()`，无条件执行 `execute_ar7m7()`。 | Replace dispatch；只有完整 argv 为 `[PROGRAM]` 才允许 execute。 |
| `execute_ar7m7()` | exact fixed target、fresh permit、capture、MoonECAT SafeOp operation、verification/claims。 | Preserve byte-for-byte；parser 不进入 provider/lifecycle owner。 |
| AR7M7V | zero-user-argument live entry 已形成 complete evidence graph。 | Preserve provenance；不因 CLI safety fix 重跑或扩大 claim。 |
| AR7M16 | 已证明 MoonBit native `@env.args()` 包含 `argv[0]`，并给出 reject-before-side-effect 模式。 | Reuse vocabulary，不抽取共享 package。两个 executable 的 command set 不同。 |

共享 parser package 只会把一个单分支 predicate 变成额外依赖和公共 seam。AR7M7 只需要 private
closed `Execute | Reject` 决策；AR7V 的 assessment/bundle inspection 不应复制到 SafeOp CLI。

## Abstraction And Interface Proposal

```text
[PROGRAM]       -> Execute
anything else   -> Reject(fixed usage)
```

`main` 必须先读取完整 `@env.args()` 并完成 pure decision。Reject 只输出 bounded
`isochronon.ar7m7.run-result.v1 status=error`，不读取 host clock/CAS，不构造 target/session/permit，
不 spawn dumpcap/tshark/verifier，不打开 NIC。不给 `--run`、`--help`、positional、prefix 或兼容 alias。

## Risks And Negative Matrix

- empty argv（缺 `argv[0]`）、`--help`、unknown flag、positional、重复或额外参数全部拒绝；
- `[PROGRAM]` 必须仍映射到 execute，但 integration 不实际调用该 branch；
- reject detail 固定，不回显不受信任 argument；
- parser/decision private，不改变 public `.mbti`；
- AR7M7V 既有 claim 仍只证明原 exact run，本修复不重签、不生成新 claim。

## Implementation And Validation Targets

- deterministic red/green pure argv tests；
- native unknown/extra integration + fixed CAS/process 前后快照，不执行 zero-arg live run；
- executable native、AR7V/SafeOp owner/contract/deployment/package-boundary、workspace all-target、
  format/info/public `.mbti`/docs/audit/diff；单一 root commit。

## Implementation Record

deterministic red 先新增两个 pure argv test；parser 尚不存在时，targeted native test 以
`ar7m7_cli_decision is unbound` 失败。green 新增 private closed
`Ar7m7CliDecision::Ar7m7CliExecute | Ar7m7CliReject(String)`，并在 executable package 显式
import `moonbitlang/core/env`。`main` 先对完整 native argv 做 decision，只有 `[PROGRAM]`
调用原封不动的 `execute_ar7m7()`；reject 返回固定 bounded error，不回显 argv。

native integration 只运行 reject branch：`--help`、unknown positional、`--run`、两个额外
positional 和 AR7V-only `--inspect-bundle DIGEST` 均返回
`schema=isochronon.ar7m7.run-result.v1 status=error detail=expected no arguments`。integration
前后 fixed CAS 都为 623 files，state digest 都为
`693fa28be025a4f03fb72a179d669db52588f1131424ffcf077dcea6c6aa9c0e`，
dumpcap/tshark/verifier residual process 都为 0。没有执行 `[PROGRAM]` branch；AR7M7V 已证明的
zero-user-argument operation 代码未改，也没有新 session、permit、artifact 或 claim。

## Audit And Validation

fresh-eyes audit/review 最终 `PASS`，Critical/High/Medium/Low 均为 0。确认 decision 在 host
clock/CAS/target/session/permit/capture 前完成，错误 detail 固定，empty argv 也拒绝，private
enum/function 不进入 executable `.mbti`，AR7V inspection 没有泄漏到 SafeOp CLI。新增 core/env
import 已通过 package-boundary；`execute_ar7m7()`、provider/config、verifier deployment 和
AR7M7V evidence graph 均未改。Hurl/lifecycle 不适用：无 HTTP/server/frontend route 变化。

Validation：red/green native `2/2`；五个 native reject integration + CAS/process snapshot
`PASS`；AR7V owner/contract/deployment/package-boundary 四目标 `3/3`、`6/6`、`3/3`、
`23/23`；workspace check all 为 59 个既有 warnings、0 errors；workspace tests wasm/wasm-gc
`3134/3134`、JS `3135/3135`、native `3302/3302`；targeted format/native info empty interface、
Markdown links、public `.mbti`/source/diff check 均 `PASS`。
