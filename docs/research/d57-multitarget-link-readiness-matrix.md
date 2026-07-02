# D57 多目标链路就绪矩阵研究

## 范围
- 任务：把 Linux、Windows 与 STM32/ThreadX 的底层链路方案纳入同一套 Lockwire readiness matrix，方便后续逐项补齐到可实机验证。
- 运行阶段：Lockwire `driver` / `os` / `hal` / `reactor` 描述层；本轮只做静态/离线 readiness evidence。
- 证据类别：本地代码、计划文档、已有 native stub catalog；不包含真实 NIC 打开、Linux 权限实跑、STM32 工程编译、ThreadX 板级运行或 pcap/tshark 证据。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| OS capability catalog | `lockwire/os/os.mbt` | 已区分 `ProfileNativeReal`、`ProfileRealLinux`、`ProfileRealEmbedded`，并列出 native clock、UDP、Npcap、Linux raw、pcap writer。 | 采纳 | 作为 target matrix 的 OS/profile 基础。 |
| Reactor backend catalog | `lockwire/reactor/reactor.mbt` | 已声明 `reactor_iocp`、`reactor_epoll`、`reactor_threadx`，并记录 OS FD、C FFI、ThreadX gate。 | 采纳 | Windows/Linux/STM32-ThreadX 目标必须绑定对应 reactor。 |
| HAL capability catalog | `lockwire/hal/hal.mbt` | 已声明 embedded clock/IRQ/DMA/MAC/CAN-FD/UART/link-port gates 与 native FramePool。 | 采纳 | 嵌入式方案先以 HAL gates 表示，不伪造板级驱动。 |
| Link driver catalog | `lockwire/driver/driver.mbt` | 已登记 MoonECAT Npcap/Linux raw/FramePool 与 profinet rawnet/udpnet/pcapdump driver specs。 | 采纳 | Windows/Linux 目标可引用现有 driver ids；STM32/ThreadX 当前只能引用 HAL gates。 |
| 多后端计划 | `docs/lockwire-plan.md` §11 | 明确 native Linux、native ThreadX/bare-metal、wasm、replay 的角色与禁止项。 | 采纳 | D57 的目标矩阵按这些 profile 分层，不把 sim/wasm 与 real hot path 混淆。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 执行目标 | `LinkReadinessTarget` | `lockwire/driver` public API | 把 Windows、Linux、STM32/ThreadX 目标作为可审计数据，不硬接某个协议栈。 |
| 能力引用 | `required_driver_ids` / `required_hal_ids` / `reactor_id` | matrix/report/test | 复用已有 catalog，避免重复声明 native/hal 能力。 |
| 缺口标记 | `requires_hardware` / `requires_bsp` / `live_validation_locked` | TASKS/README/report | 明确本轮只证明方案形状，不证明实机证据。 |
| 验收报告 | `LinkReadinessMatrixReport` | tests / CLI / README | 汇总 Windows/Linux/STM32-ThreadX 是否覆盖、引用是否有效、live blocker 是否保留。 |

## 风险与开放问题
- STM32/ThreadX 当前只有 HAL/reactor gates，没有板级 BSP、EIDE 工程、网卡 MAC/DMA C stubs 或 ThreadX 编译证据，必须保持 blocked。
- Windows/Npcap 与 Linux raw socket 已有 ABI/stub/handoff 证据，但真实 raw frame、pcap/tshark、设备互操作仍需 live validation。
- 该矩阵是“下一步做什么”的代码化索引，不替代 driver implementation、实机 runner 或认证 evidence。

## 实现目标
- `lockwire/driver/driver.mbt`：新增多目标 readiness descriptor/report 与 catalog 引用校验。
- `lockwire/driver/driver_test.mbt`：覆盖 Windows/Linux/STM32-ThreadX 三目标、引用有效性、blocked/live 边界。
- `lockwire/Lockwire.mbt`、`lockwire/cmd/main/main.mbt`、`lockwire/README.mbt.md`：导出、CLI smoke 与文档入口。
- `TASKS.md`：归档 D57，并新增后续 Linux/Windows/STM32-ThreadX 实机实现/验证切片。

## 来源
- `docs/lockwire-plan.md`，访问日期 2026-07-02：§11 多后端执行矩阵与 embedded native 直跑规则。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-02：native Linux、ThreadX、wasm 与 FFI 边界。
- `lockwire/os/os.mbt`，访问日期 2026-07-02：OS profile 与 native capability catalog。
- `lockwire/reactor/reactor.mbt`，访问日期 2026-07-02：`reactor_epoll`、`reactor_iocp`、`reactor_threadx` descriptors。
- `lockwire/hal/hal.mbt`，访问日期 2026-07-02：embedded IRQ/DMA/MAC/CAN-FD/UART HAL gates。
- `lockwire/driver/driver.mbt`，访问日期 2026-07-02：native link driver catalog 与 provider-owned harness descriptor 边界。
