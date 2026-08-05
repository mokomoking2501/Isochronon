# AR7M16 AR7V CLI 未知参数 Fail-Closed

## Scope

- Task：修复 `workbench_server/cmd/ar7v` 把未知、缺值、重复或混合 CLI 参数退化为
  `execute_ar7v()` 的安全缺口。
- Trigger：现场证据只读检查期间误运行
  `moon run workbench_server/cmd/ar7v --target native -- --help`；CLI 没有识别该参数，
  却创建 live session `ar7v-135151171000000` 并开始 fixed Windows/Npcap operation，直至
  外部 10 s command timeout。运行后 residual process 为 0，但未知参数已产生副作用。
- Boundary：本任务只收口命令 dispatch，不改变 AR7V/AR7M7 provider operation、permit、
  capture、CAS、verifier、claim、target identity 或协议语义；验证不得再次打开 NIC。

## Existing Implementation Survey

| Source | Current behavior | Decision |
| --- | --- | --- |
| `workbench_server/cmd/ar7v/main.mbt` | `option_value` 在整个数组中搜索两个 inspection flag；两者都未找到时无条件调用 `execute_ar7v()`。 | Replace；执行资格必须由完整 argv shape 决定。 |
| `--inspect-assessment DIGEST` | 只读重开 fixed CAS assessment。 | Preserve，但只接受恰好两个参数。 |
| `--inspect-bundle DIGEST` | 只读重开 fixed CAS bundle/evidence。 | Preserve，但只接受恰好两个参数。 |
| zero arguments | 现有显式现场入口，创建 fresh permit 并执行 live identity run。 | Preserve；这是唯一可进入 `execute_ar7v()` 的 argv shape。 |

`option_value` 适合无副作用的宽松 option lookup，不适合决定是否打开 NIC。当前 fallback
把拼写错误、`--help`、inspection 缺值、额外参数、两个 inspection 混用都变成 live execute，
违反“副作用必须由精确运行前配置显式选择”的既有架构裁决。

## Abstraction And Interface Proposal

在 executable package 内增加一个 pure、closed command parser：

```text
[PROGRAM]                                      -> Execute
[PROGRAM, "--inspect-assessment", DIGEST]      -> InspectAssessment(DIGEST)
[PROGRAM, "--inspect-bundle", DIGEST]          -> InspectBundle(DIGEST)
anything else                                  -> Reject(fixed usage)
```

MoonBit native 的 `@env.args()` 包含 `argv[0]`，因此 `[PROGRAM]` 表示零个用户参数。空 digest
也在 parser 拒绝。`main` 必须先完成该 match；`Reject` 只输出 bounded error schema，
不得打开 storage、读取 host clock、创建 session/permit、spawn capture/verifier 或构造 live target。
不新增隐式 `--run` alias、兼容模式、prefix match、option 重排或 latest-wins。

## Risks And Negative Matrix

- `--help`、任意 unknown flag 或 positional value 必须拒绝；
- inspection flag 缺值、空值、额外尾参数、重复 flag、两个 flag 混用必须拒绝；
- inspection digest 的内容合法性仍由现有 CAS/digest gate 判断，parser 只验证 argv shape；
- valid inspection 路径必须保持只读，zero-arg live 路径行为不变；
- CLI parser 不得成为 public package API，也不得改变 generated `.mbti`。

## Implementation And Validation Targets

- deterministic red：新增 argv matrix test，在 parser 尚不存在时失败；
- green：pure closed enum/parser + exhaustive main dispatch，删除 loose `option_value` fallback；
- native integration：以 unknown/missing/extra 参数运行 CLI，确认 bounded error、退出且 residual
  process 为 0；只用已存在 digest 验证两个 inspection happy path，不执行 zero-arg live run；
- executable native、owner library/all-target、package-boundary、public `.mbti`、parser/reject
  branch source review、format/info、docs/TASKS、fresh-eyes audit 和 diff check；单一 root commit。

## Implementation Record

deterministic red 先新增两个 argv matrix test；在实现 parser 前，targeted native test 以
`ar7v_cli_command is unbound` 失败。green 引入 private closed `Ar7vCliCommand` 和 pure
`ar7v_cli_command`，`main` 先 exhaustive dispatch，再调用 live execute 或只读 inspection；
loose `option_value` 已删除。unknown/missing/empty/extra/repeated/mixed 均返回 fixed bounded
`status=error`，不回显不受信任 argv。

首轮 unit green 后，native happy-path integration 发现 parser 错把 `@env.args()` 当成只含用户
参数：负例虽然正确拒绝，但合法 inspection 也被拒绝。MoonBit native 实际包含 `argv[0]`；
parser 和 tests 已改为 `[PROGRAM]` / `[PROGRAM, FLAG, DIGEST]` 的真实形状。修复后：

- `--help`、inspection 缺值和额外参数均返回 fixed error；
- assessment `d6d7c21753e54ec61239b5c11fc4cad2e2336c820851ee5276fb10659dda8db9`
  与 bundle `e3f9ab137770f8de97ea0522668a83a0b0c848e6506d8d1af314b1050876f680`
  均通过原有只读 inspection 重开；
- integration 前后 fixed CAS 均为 623 files，state digest 均为
  `693fa28be025a4f03fb72a179d669db52588f1131424ffcf077dcea6c6aa9c0e`，
  dumpcap/tshark/verifier residual process 均为 0；
- 没有执行 zero-user-argument live path，没有打开 NIC、创建新 session/permit 或改写 artifact。

## Audit And Validation

fresh-eyes audit/review 最终 `PASS`，Critical/High/Medium/Low 均为 0。审计期间发现并修复上述
真实 `argv[0]` Medium 问题；最终 parser private、无 public `.mbti` declaration，reject branch
在任何 host/CAS/live 构造之前，valid inspection 与 zero-argument live 语义没有互换。AR7M7
executable 仍忽略全部 argv 的同类 sibling 风险未混入本提交，转入独立 AR7M17。

Validation：red/green native CLI tests `2/2`；native fail-closed/CAS snapshot 与两个 read-only
inspection integration `PASS`；AR7V/contract/deployment/package-boundary 四目标分别
`3/3`、`6/6`、`3/3`、`23/23`；workspace check all 为 59 个既有 warnings、0 errors；
workspace tests wasm/wasm-gc `3134/3134`、JS `3135/3135`、native `3300/3300`；targeted
`moon fmt`、native `moon info`（empty executable interface）、Markdown links、public `.mbti`
diff、source/diff check 均 `PASS`。Hurl/lifecycle 不适用：未改变 HTTP/server/frontend route。
