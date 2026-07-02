# D56N Native Live Evidence Handoff Runner 研究

## 范围
- 任务：为 D55N 已审计 handoff plan 增加顶层 runner。
- 运行阶段：Lockwire native driver evidence tooling；插网卡时的 handoff 执行入口和执行摘要归档。
- 证据类别：本地脚本、handoff checker、handoff plan、命令日志；本轮只验证 dry-run/refusal，不产生真实 NIC、live pcap、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D50 handoff generator | `scripts/native-live-evidence-handoff-plan.ps1` | 从 ready session 生成两条人工命令：guarded live execution 与 live summary checker。 | 采纳 | D56N runner 应消费这两条已生成命令，不重新拼接 live 命令。 |
| D55 handoff checker | `scripts/check-native-live-evidence-handoff-plan.ps1` | 校验 handoff schema、source session hash、bundle hash、session checker log、commands text 和两条命令形状。 | 采纳 | runner 执行前必须先运行 checker，避免执行未审计或被篡改的 handoff。 |
| D46 guarded bundle runner | `scripts/run-native-live-evidence-bundle.ps1` | 默认 dry-run；live 执行要求 `-AllowLiveExecution` 与 exact `-ConfirmInterfaceName`。 | 采纳 | D56N 不绕过 D46 的安全阀，只执行 handoff 中记录的 D46 命令。 |
| D47 guarded summary checker | `scripts/check-native-live-evidence-guarded-run.ps1` | 可要求 live execution、ready bundle 与 executed live commands。 | 采纳 | D56N live 路径必须执行第二条后置 checker，不能只跑 live command。 |
| 手工复制 `.commands.txt` | 操作员复制两行命令逐条执行 | 容易漏掉后置 checker 或错用旧文件。 | 部分拒绝 | 保留 `.commands.txt` 作为人工可见证据，但提供 runner 减少复制错误。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| handoff runner | `run-native-live-evidence-handoff.ps1` | `-HandoffPlanPath ... [-AllowLiveExecution -ConfirmInterfaceName ...]` | 把 checked handoff 转成一条可归档入口，插网卡时少一步人工拼接。 |
| 默认 no-live | 不传 `-AllowLiveExecution` 时只运行 handoff checker，并把两条命令记录为 `executed=false` | `handoff-run-summary.json` | 本地验证仍可覆盖 runner 逻辑，不打开 NIC。 |
| live 安全阀 | `-AllowLiveExecution` 必须搭配 exact `-ConfirmInterfaceName`，且不能是 placeholder | 参数 + summary | 延续 D46 的强确认边界，避免“拿到 handoff 就自动开 NIC”。 |
| 证据归档 | 记录 handoff checker stdout/stderr hash、planned/executed command logs、refusal reasons、validation errors、`executes_live_io` | JSON summary | 实机后能用 summary 追踪实际执行了哪些命令和后置 checker 是否运行；输入不合格时输出 `status=failed` / `mode=failed`，不执行 live command。 |

## 风险与开放问题
- live execution 分支会执行 handoff 中的第一条命令，可能打开 NIC；本轮只验证 dry-run/refusal，不运行 live 分支。
- runner 不是新的协议栈或驱动能力；它是对 D50/D55/D46/D47 的执行编排与证据归档。
- 本轮不新增真实 pcap/TShark oracle、设备互操作、DMA/AF_XDP 或认证 evidence。

## 实现目标
- `scripts/run-native-live-evidence-handoff.ps1`：新增 checked handoff runner。
- `lockwire/README.mbt.md`：登记 runner 命令和安全边界。
- `TASKS.md`：归档 D56N，并保持 `D1V` blocked。

## 来源
- `scripts/native-live-evidence-handoff-plan.ps1`，访问日期 2026-07-02：handoff plan 字段与两条 command record。
- `scripts/check-native-live-evidence-handoff-plan.ps1`，访问日期 2026-07-02：执行前 handoff checker 参数与 PASS token。
- `scripts/run-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：live execution 的 `-AllowLiveExecution` / `-ConfirmInterfaceName` 安全阀。
- `scripts/check-native-live-evidence-guarded-run.ps1`，访问日期 2026-07-02：live 后置 checker 约束。
