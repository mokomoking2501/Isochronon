# D76 底层 live evidence intake closeout 研究

## 范围
- 任务：在 D75 transcript 和 D73 completion summary 之上增加顶层 intake closeout，总结现场执行转录与最终完成态验收是否指向同一批 evidence。
- 运行阶段：底层 link driver / provider harness / embedded board evidence 的最终归档入口。
- 证据类别：本地脚本与既有 JSON artifact 审计；不执行 live I/O。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D75 transcript | `scripts/check-bottom-layer-live-evidence-transcript.ps1` | 可校验 pending 或 complete transcript，并把 request command 顺序、stdout/stderr/hash、produced artifact 固定下来。 | 采纳 | closeout 必须先确认 transcript 自洽，不能直接相信人工填写内容。 |
| D73 completion | `scripts/check-bottom-layer-live-evidence-completion.ps1` | 可区分 `complete` 与 `blocked-missing-evidence`，并校验 Windows/Linux/STM32 evidence summary。 | 采纳 | closeout 完成态必须由 D73 completion gate 决定。 |
| D74 request | `bottom-layer-live-evidence-request.json` | 记录 `completion_summary_path` 与 request digest。 | 采纳 | closeout 需要确认 transcript 指向的 request 和 completion summary path 与实际 D73 summary 一致。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 顶层归档 | `isochronon.bottom-layer-live-evidence-intake-closeout.v1` | `scripts/bottom-layer-live-evidence-intake-closeout.ps1` | 把 transcript 与 completion summary 绑定成一个最终 intake 包。 |
| 完成态裁决 | `closeout_status=complete|blocked-missing-live-evidence|failed` | generator/checker | 只有 transcript complete 且 D73 completion complete 才可 complete；当前无实机时保持 blocked。 |
| 路径一致性 | request `completion_summary_path` cross-check | checker | 防止现场 transcript 与另一个 completion summary 混用。 |

## 风险与开放问题
- 本轮只证明 closeout 包可生成和审计；真实 NIC、Linux raw 权限、STM32/ThreadX、pcap/TShark 与设备互操作仍需现场 artifacts。
- `blocked-missing-live-evidence` 是正确状态，不代表底层已闭环。
- 若现场人员手工改 transcript 或 completion summary，必须同步对应 digest，否则 closeout checker 会拒绝。

## 实现目标
- `scripts/bottom-layer-live-evidence-intake-closeout.ps1`：运行 transcript checker 与 completion checker，输出 closeout summary。
- `scripts/check-bottom-layer-live-evidence-intake-closeout.ps1`：校验 closeout schema、artifact hash、checker logs、路径一致性和 complete/blocked policy。
- `lockwire/README.mbt.md`：登记 D76 命令。
- `TASKS.md`：归档 D76，并保留真实 evidence blocker。

## 来源
- `scripts/check-bottom-layer-live-evidence-transcript.ps1`，访问日期 2026-07-03：D75 transcript checker policy。
- `scripts/check-bottom-layer-live-evidence-completion.ps1`，访问日期 2026-07-03：D73 completion checker policy。
- `scripts/bottom-layer-live-evidence-request.ps1`，访问日期 2026-07-03：request `completion_summary_path` 与 digest 字段。
