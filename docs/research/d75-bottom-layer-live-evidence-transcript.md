# D75 底层 live evidence 执行转录研究

## 范围
- 任务：在 D74 operator request package 与 D73 completion gate 之间增加执行转录模板和校验器，记录现场人员是否按 request 原顺序执行命令、stdout/stderr/hash、produced artifact 和 live-open 标记。
- 运行阶段：底层 link driver / provider harness / embedded board evidence 的人工执行归档阶段。
- 证据类别：本地脚本与既有 JSON artifact 审计；不执行 live I/O。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D74 request package | `scripts/bottom-layer-live-evidence-request.ps1` | 生成 10 条 operator command，标记 Windows/Linux 两条 guarded live run 为 `may_open_device_when_run=true`，并记录 request digest。 | 采纳 | transcript 必须引用 request hash/digest，并固定命令顺序与 live-open flag。 |
| D74 request checker | `scripts/check-bottom-layer-live-evidence-request.ps1` | 校验 request schema、三目标覆盖、completion command、commands text hash 与 request digest。 | 采纳 | transcript checker 可复用 request 作为命令基准，禁止现场替换命令文本。 |
| D73 completion gate | `scripts/bottom-layer-live-evidence-completion.ps1` | 只检查既有 Windows/Linux guarded run summary 和 STM32/ThreadX board summary，不运行命令。 | 采纳 | transcript 不替代 completion gate，只补 request 到 completion 之间的人工执行证据链。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 待填写转录 | `isochronon.bottom-layer-live-evidence-transcript.v1` | `scripts/bottom-layer-live-evidence-transcript-template.ps1` | 生成 `pending-operator-evidence` 模板，默认 no-live，现场人员填执行结果。 |
| 命令替换防护 | command slot exact match | `scripts/check-bottom-layer-live-evidence-transcript.ps1 -RequireRequest` | 每个 slot 的 `name/target/phase/command_text/may_open` 必须与 D74 request 对齐。 |
| 完整转录验收 | complete transcript policy | `-RequireCompleteTranscript` | 要求每条命令执行成功、stdout/stderr hash 可复验、必要 artifact 路径/hash 存在；最终仍交给 D73 completion gate 判断是否 complete。 |

## 风险与开放问题
- 本轮只生成 pending 模板并校验结构；真实 stdout/stderr、pcap/TShark、Linux raw 权限、STM32/ThreadX board artifact 仍需现场执行。
- complete transcript 只能证明“按 request 执行并归档了 artifact/hash”，不能替代 D73 对 guarded run 和 board evidence 的语义校验。
- operator 修改 complete transcript 时必须同步 `transcript_digest`，否则 checker 会拒绝。

## 实现目标
- `scripts/bottom-layer-live-evidence-transcript-template.ps1`：读取 D74 request，生成 transcript JSON 和 commands text。
- `scripts/check-bottom-layer-live-evidence-transcript.ps1`：校验 pending template 或 complete transcript，复核 request hash/digest、命令顺序、stdout/stderr/artifact hash 和 no-live policy。
- `lockwire/README.mbt.md`：登记 D75 命令。
- `TASKS.md`：归档 D75，并保留真实 evidence blocker。

## 来源
- `scripts/bottom-layer-live-evidence-request.ps1`，访问日期 2026-07-03：request command、artifact slot、digest source。
- `scripts/check-bottom-layer-live-evidence-request.ps1`，访问日期 2026-07-03：request checker policy。
- `scripts/bottom-layer-live-evidence-completion.ps1`，访问日期 2026-07-03：completion gate 和 target evidence path。
