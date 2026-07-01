# D44N Native Live Evidence Bundle 研究

## 背景

- 任务：把 D40N readiness gate、D41N live evidence plan、D42N plan checker 串成一个 no-live bundle 入口。
- 运行阶段：插网卡前的本地证据包生成；脚本本身不得打开 NIC，也不得执行 `live-evidence-plan.commands.txt` 中的 live runner。
- 目标：让后续实机验证前只需生成一个 bundle summary，就能确认 readiness、plan、plan checker、hash 与候选 interface 状态。

## 已有实现审计

| 现有实现 | 路径 | 能力 | 结论 |
| --- | --- | --- | --- |
| no-live readiness gate | `scripts/native-readiness-gate.ps1` | 运行 `native-live-preflight.ps1` 与 `check-native-preflight-manifest.ps1`，输出 `readiness-summary.json`。 | 继续复用，不重复实现 no-live policy。 |
| live plan generator | `scripts/native-live-evidence-plan.ps1` | 从 readiness summary、manifest 与 Npcap discovery stdout 生成 live runner/checker 命令。 | 继续复用，bundle 只负责编排。 |
| live plan checker | `scripts/check-native-live-evidence-plan.ps1` | 校验 plan、command text、hash、selected interface 与 pcap/TShark policy。 | 继续复用，bundle 以 checker 结果作为交付门。 |
| 真实验证 blocker | `TASKS.md` `D1V` | raw frame、pcap/tshark、权限实跑、设备互操作和认证仍 locked。 | 保持边界；D44N 不解除 blocker。 |

## 设计裁决

| 设计点 | 裁决 | 原因 |
| --- | --- | --- |
| 编排入口 | 新增 `scripts/native-live-evidence-bundle.ps1` | 把 readiness、plan、checker 的顺序和输出目录固定下来，减少人工漏跑。 |
| 输出格式 | `bundle-summary.json` | 记录 pipeline status、plan status、候选 interface 数、selected interface 状态、artifact path/bytes/SHA256。 |
| live 行为 | `executes_live_io=false` | 只生成和审计实机命令计划，不运行计划中的 live runner。 |
| ready policy | `-RequireReady` 可选 | 没有 interface 时允许输出 `needs-interface` bundle；需要立即实机执行时可强制 `status=ready`。 |
| pcap/TShark policy | 默认随 capture mode 要求 | 与 D41N/D42N 保持一致，send-only 模式不要求 pcap/TShark。 |

## 验收边界

- 正例：native VC 环境下运行 bundle，输出 `bundle_pipeline_status=passed`、`bundle_executes_live_io=false`，并写入 `bundle-summary.json`。
- 正例：未传 `-InterfaceName` 时允许 `bundle_status=needs-interface`，但仍通过 plan checker。
- 负例：未传 `-InterfaceName` 且传 `-RequireReady` 时应失败，并保留失败 summary。
- 不声称：本轮不打开 NIC、不执行 live runner、不写 live pcap、不证明 raw socket 权限、设备互操作、pcap/tshark oracle 或认证。

## 回填目标

- `scripts/native-live-evidence-bundle.ps1`：新增 bundle 编排入口。
- `lockwire/README.mbt.md`：Quick Start 与 native driver 说明补充 bundle 命令。
- `TASKS.md`：归档 D44N，保留 D1V locked validation。

## References

- `scripts/native-readiness-gate.ps1`，访问日期 2026-07-02：readiness summary 入口。
- `scripts/native-live-evidence-plan.ps1`，访问日期 2026-07-02：live plan schema 与命令文本。
- `scripts/check-native-live-evidence-plan.ps1`，访问日期 2026-07-02：plan checker policy。
- `TASKS.md`，访问日期 2026-07-02：D1V locked validation 边界。
