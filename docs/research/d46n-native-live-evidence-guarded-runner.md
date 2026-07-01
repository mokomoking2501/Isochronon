# D46N Native Live Evidence Guarded Runner 研究

## 范围
- 任务：为 D44N/D45N 已生成并校验的 `bundle-summary.json` 增加受保护运行入口。
- 运行阶段：Lockwire native driver evidence tooling；默认 no-live，显式授权后才可执行 live runner。
- 证据类别：本地脚本、既有 bundle/plan/checker 证据；本轮不产生实机 NIC、pcap/tshark、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D44N bundle | `scripts/native-live-evidence-bundle.ps1` | 顺序运行 readiness gate、live evidence plan、plan checker，输出 `bundle-summary.json`，且 `executes_live_io=false`。 | 采纳 | runner 应消费同一个归档 bundle，而不是重新推断环境。 |
| D45N bundle checker | `scripts/check-native-live-evidence-bundle.ps1` | 校验 bundle schema、command log hash、artifact bytes/SHA256、readiness manifest、live plan 与 optional ready/pcap/TShark policy。 | 采纳 | guarded runner 执行前必须先复用该 checker，避免从未审计 bundle 启动 live 命令。 |
| D41N live plan | `scripts/native-live-evidence-plan.ps1` | 在 JSON `commands[].args` 中保存两条结构化 PowerShell args：`native-live-preflight.ps1` 和 `check-native-preflight-manifest.ps1`。 | 采纳 | live 执行只能使用结构化 `args`，不能执行 `commands[].command` 文本。 |
| D42N plan checker | `scripts/check-native-live-evidence-plan.ps1` | 固定 runner/checker 参数形状、interface 状态、pcap/TShark policy 与 command text hash。 | 采纳 | 新 runner 仍做本地 fail-fast 复核，但不替代 D42N/D45N。 |
| 直接复制命令文本 | `live-evidence-plan.commands.txt` | 可供人工复制运行，但命令文本是展示面。 | 拒绝作为执行入口 | 直接执行文本会放大 shell 注入和 stale interface 风险。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 默认安全边界 | `run-native-live-evidence-bundle.ps1` 默认 dry-run | `-BundleSummaryPath ...` | 默认不打开 NIC，满足本地可验证闭环。 |
| live 授权 | `-AllowLiveExecution` + `-ConfirmInterfaceName` | 仅当 bundle `status=ready`、`selected_interface_known=true`、确认 interface 完全匹配时执行 | 避免 stale bundle 或复制错 interface 直接开网卡。 |
| 执行来源 | 只读取 plan `commands[].args` | 不执行 `commands[].command` 字符串 | 保持命令执行面结构化，可被 D42N/D45N 审计。 |
| 结果归档 | `guarded-live-run-summary.json` | 记录 bundle checker、planned/live command stdout/stderr hash、refusal reasons | 让 dry-run、拒绝和 live 尝试都能归档。 |

## 风险与开放问题
- live 模式仍可能打开真实 NIC；本轮验证不得传 `-AllowLiveExecution`。
- 即使 live runner 成功，也只说明本机执行链路完成；设备互操作、认证和长期稳定性仍属于 `D1V` locked validation。
- 当前 plan 只覆盖 Npcap adapter；Linux raw socket live bundle runner 可后续另行扩展。

## 实现目标
- `scripts/run-native-live-evidence-bundle.ps1`：新增 guarded runner，默认 dry-run，显式授权后运行结构化 command args。
- `lockwire/README.mbt.md`：增加 Quick Start 示例和 evidence boundary 说明。
- `TASKS.md`：归档 D46N，并保持 `D1V` blocked。

## 来源
- `scripts/native-live-evidence-bundle.ps1`，访问日期 2026-07-02：D44N bundle 生成路径。
- `scripts/check-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：D45N bundle checker 策略。
- `scripts/native-live-evidence-plan.ps1`，访问日期 2026-07-02：live runner/checker 结构化 args 来源。
- `scripts/check-native-live-evidence-plan.ps1`，访问日期 2026-07-02：plan shape 与 policy checker。
