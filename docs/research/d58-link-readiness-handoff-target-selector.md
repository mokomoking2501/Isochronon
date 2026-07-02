# D58 链路就绪目标交接计划研究

## 范围
- 任务：在 D57 多目标 readiness matrix 之上，为 Windows/Npcap、Linux raw/UDP/pcap 与 STM32/ThreadX 生成 target-specific handoff plan。
- 运行阶段：Lockwire native/embedded link readiness tooling；本轮只生成和校验交接计划，不执行真实 I/O。
- 证据类别：本地脚本、JSON summary、commands text、hash/digest；不包含 NIC 打开、Linux raw socket 权限实跑、STM32 BSP/ThreadX 编译、pcap/tshark 或设备互操作证据。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D57 readiness matrix | `lockwire/driver/driver.mbt` / `d57-link-readiness` | 已把 `windows-npcap`、`linux-raw`、`stm32-threadx` 放进同一目标矩阵。 | 采纳 | D58 的 target selector 只消费目标名与边界，不重新定义 driver catalog。 |
| no-live readiness gate | `scripts/native-readiness-gate.ps1` | 以 `-Adapter npcap|raw-socket` 生成 no-live readiness summary。 | 采纳 | Windows/Linux 计划的第一步应引用既有 no-live gate。 |
| evidence bundle | `scripts/native-live-evidence-bundle.ps1` | 串联 readiness、live plan、plan checker，生成 bundle summary，默认不打开 NIC。 | 采纳 | Windows/Linux 计划应先生成 checked bundle，再交给 guarded runner。 |
| guarded live runner | `scripts/run-native-live-evidence-bundle.ps1` | 默认 dry-run；live 执行必须显式 `-AllowLiveExecution -ConfirmInterfaceName`。 | 采纳 | target handoff 只能列出此命令，不能在生成阶段执行。 |
| guarded run checker | `scripts/check-native-live-evidence-guarded-run.ps1` | 校验 guarded run summary，可要求 live execution、ready bundle 和 executed commands。 | 采纳 | handoff plan 必须把后置 checker 与 live 命令一起交付。 |
| STM32/ThreadX HAL gates | `lockwire/hal` / `lockwire/reactor` | 只有 embedded HAL/reactor descriptor，缺 BSP、board profile、ThreadX 工程和板级 trace。 | 阻塞记录 | D58 只能生成 blocked target plan，不得伪造 live command。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 目标选择 | `-Target windows-npcap|linux-raw|stm32-threadx` | `scripts/link-readiness-handoff-target-plan.ps1` | 把 D57 target 变成可操作的交接计划入口。 |
| 主机目标计划 | `commands[]` 记录 readiness gate、bundle、guarded live runner、guarded checker | JSON + `.commands.txt` | Windows/Npcap 与 Linux raw 复用既有 guarded command shape，不复制底层实现。 |
| 嵌入式阻塞计划 | `status=blocked`、`blocked_reasons[]`、`commands=[]` | STM32/ThreadX JSON summary | 明确缺 BSP/board/ThreadX/MAC-DMA-CAN-UART/trace oracle，不把主机命令套给嵌入式。 |
| 审计稳定性 | `commands_text_sha256`、`plan_digest`、checker 复算 digest | checker 脚本 | 交接计划可归档、可二次审计，并能发现 commands text 被改写。 |

## 风险与开放问题
- Windows/Npcap 与 Linux raw 计划中的 guarded live command 仍可能在人工执行时打开设备；生成器和 checker 本身必须保持 `executes_live_io=false`。
- Linux raw/UDP/pcap 目标只说明已有 raw-socket adapter 与 pcap/TShark 后置检查形状，不证明当前 Windows 主机具备 Linux `CAP_NET_RAW` 或 AF_PACKET 权限。
- STM32/ThreadX 目标必须保持 blocked，直到有 BSP profile、ThreadX 工程、板级 MAC/DMA/CAN/UART HAL binding 和嵌入式 trace artifact。

## 实现目标
- `scripts/link-readiness-handoff-target-plan.ps1`：新增 target-specific handoff plan 生成器。
- `scripts/check-link-readiness-handoff-target-plan.ps1`：新增只读 checker，校验 schema、hash/digest、命令形状、no-live policy 与 embedded blocked policy。
- `lockwire/README.mbt.md`：登记 Windows/Linux/STM32-ThreadX target plan 命令和边界。
- `TASKS.md`：归档 D58，并保持真实 live evidence 与 embedded board evidence 的 blocker。

## 来源
- `docs/research/d57-multitarget-link-readiness-matrix.md`，访问日期 2026-07-02：三目标 readiness matrix 与 D58/D59 后续切片。
- `scripts/native-readiness-gate.ps1`，访问日期 2026-07-02：主机 no-live readiness gate。
- `scripts/native-live-evidence-bundle.ps1`，访问日期 2026-07-02：主机 evidence bundle 生成入口。
- `scripts/run-native-live-evidence-bundle.ps1`，访问日期 2026-07-02：guarded live execution 安全阀。
- `scripts/check-native-live-evidence-guarded-run.ps1`，访问日期 2026-07-02：live summary 后置 checker。
- `lockwire/README.mbt.md`，访问日期 2026-07-02：现有 native evidence 命令链和边界说明。
