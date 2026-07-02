# D59 STM32/ThreadX HAL 骨架研究

## 范围
- 任务：补 STM32/ThreadX 嵌入式 HAL 方案骨架，把 clock/irq/dma/mac/can-fd/uart/frame-pool 的 package/API 边界、BSP hook、裁剪规则和 no-sim/no-wasm 约束固化成可检查 descriptor/test。
- 运行阶段：Lockwire `hal` / `reactor` 描述层；本轮只做本地可检查 skeleton，不编译真实 STM32 工程。
- 证据类别：本地代码、本地参考项目、计划文档；不包含真实 BSP 编译、ThreadX 运行、板级 MAC/CAN/UART smoke、pcap/tshark 或设备互操作证据。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire HAL catalog | `lockwire/hal/hal.mbt` | 已声明 embedded clock/IRQ/DMA/MAC/CAN-FD/UART/link-port gates，但没有成组的 ThreadX BSP delivery descriptor。 | 采纳 | D59 在同一 package 内补 skeleton，而不是新建真实 BSP 包。 |
| Lockwire reactor catalog | `lockwire/reactor/reactor.mbt` | `reactor.threadx` 已声明 `ProfileRealEmbedded`、`requires_threadx=true`、`live_runtime=true`，且不支持 wasm。 | 采纳 | ThreadX HAL skeleton 必须引用该 reactor gate。 |
| D57 readiness matrix | `lockwire/driver/driver.mbt` | `stm32-threadx` 目标只引用 embedded HAL gates，`driver_ids=[]`，保留 embedded driver/BSP gap。 | 采纳 | D59 应缩小 gap 到“可检查的 BSP hook skeleton”，但不伪造 live driver。 |
| 多后端计划 | `docs/lockwire-plan.md` §11.3 | `real-embedded` 默认只带 `core + clock + hal`，Recording 可裁剪，Fault 不进生产热路径，不带 PDES/UI/heavy parser。 | 采纳 | Skeleton 需要显式记录 include/exclude package 策略。 |
| 架构注入边界 | `docs/Isochronon-architecture.md` §5.2 | 世界选择是构建轴，ThreadX 通过 final entry/overrides 选择，不把 sim reactor 与真机后端混在一个二进制。 | 采纳 | D59 只提供 descriptor，不 import sim/wasm 或协议栈。 |
| 本地 `rs485_tcp` 项目 | `C:\Users\afate\Repos\control_com_card\rs485_tcp\AGENTS.md` | STM32F407 + Azure RTOS(ThreadX/NetX Duo/FileX)，USART3 为 RS485，TCP 502 通过 NetX 线程和单个 RTU worker 队列串行化。 | 采纳 | 作为后续 MoonBit 对接的本地参考：BSP hook 要能表达 MAC/NetX、UART、ThreadX queue/event/stats。 |
| `rs485_tcp` ThreadX 定义阶段 | `Src/app_azure_rtos.c`、`AGENTS.md` | `MX_NetXDuo_Init()` 从 `tx_application_define()` 调用，但 thread-restricted NetX API 必须推迟到业务线程。 | 采纳 | Skeleton 记录 `defer_thread_restricted_calls=true`，避免把网络 start 绑进 define 阶段。 |
| `rs485_tcp` 诊断与 DMA | `Inc/app_netxduo.h`、`Src/app_netxduo.c`、`AGENTS.md` | 暴露 `APP_NETXDUO_GATEWAY_STATS` 计数，NetX/Ethernet DMA buffer 要放普通 SRAM；RTU 队列、client generation 与 stale response counter 可观测。 | 采纳 | Skeleton 需要 board evidence slot 和 SRAM/DMA placement hook，但本轮只描述不实现。 |
| `rs485_tcp` 协议纯层 | `Src/modbus_gateway.c` | MBAP/RTU/CRC 是 framework-free protocol helper，与 ThreadX/NetX 线程分离。 | 采纳 | Lockwire HAL 不承载 Modbus/PROFINET/EtherCAT 协议语义，只承载底层能力形状。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| BSP 交付件 | `ThreadxHalSkeletonDescriptor` | `lockwire/hal` public API | 把 clock/irq/dma/mac/can-fd/uart/frame-pool、BSP hook、裁剪策略和 evidence slot 固定为数据。 |
| 可检查报告 | `ThreadxHalSkeletonReport` | tests / root facade / README | 本地 `moon test` 可验证 no-sim/no-wasm、无 C FFI、缺板级 evidence 时仍 blocked。 |
| 参考行为 | `reference_project_path` 与 hook list | research + descriptor | 明确 `rs485_tcp` 只作为本地参考，不直接依赖或复制 C 工程。 |
| 裁剪边界 | include/exclude package ids | descriptor methods | `real-embedded` 只带 core/clock/hal/reactor-threadx，排除 sim/wasm/heavy parser/protocol stack。 |

## 风险与开放问题
- 本轮不生成 ThreadX virtual package、不编译 STM32、不接 EIDE，也不实现 NetX/UART/MAC C stubs；真实板级能力仍是 Blocked。
- `rs485_tcp` 是 Modbus TCP/RTU 网关参考，不能把 Modbus 协议、NetX Web/mDNS 或 PLC 逻辑放进 Lockwire HAL。
- 后续 D61 需要在 Lockwire native/link session API 中继续统一 host NIC/UDP/raw socket；D59 只解决 embedded descriptor 形状。

## 实现目标
- `lockwire/hal/threadx_skeleton.mbt`：新增 ThreadX HAL skeleton descriptor/report。
- `lockwire/hal/hal_test.mbt`：覆盖 hook、裁剪、no-sim/no-wasm、no C FFI、board evidence blocked。
- `lockwire/Lockwire.mbt`、`lockwire/Lockwire_test.mbt`：root facade re-export 与 smoke。
- `lockwire/README.mbt.md`：登记 D59 边界和 `rs485_tcp` 参考经验。
- `TASKS.md`：归档 D59，并保持真实 BSP/ThreadX live validation blocked。

## 来源
- `lockwire/hal/hal.mbt`，访问日期 2026-07-02：现有 HAL capability catalog。
- `lockwire/reactor/reactor.mbt`，访问日期 2026-07-02：`reactor.threadx` descriptor。
- `lockwire/driver/driver.mbt`，访问日期 2026-07-02：`stm32-threadx` readiness target 与 embedded gap。
- `docs/lockwire-plan.md`，访问日期 2026-07-02：§11.3 `embedded native 直跑`。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-02：§5.2 构建轴/运行轴与 `reactor_threadx` override。
- `C:\Users\afate\Repos\control_com_card\rs485_tcp\AGENTS.md`，访问日期 2026-07-02：ThreadX/NetX/RS485 gateway 架构、EIDE target、DMA SRAM 与诊断边界。
- `C:\Users\afate\Repos\control_com_card\rs485_tcp\Src\app_azure_rtos.c`，访问日期 2026-07-02：`tx_application_define()` 中 Azure RTOS 初始化顺序。
- `C:\Users\afate\Repos\control_com_card\rs485_tcp\Src\app_netxduo.c`，访问日期 2026-07-02：ThreadX threads、TX_QUEUE、NetX socket 与 UART/RTU worker 边界。
- `C:\Users\afate\Repos\control_com_card\rs485_tcp\Inc\app_netxduo.h`，访问日期 2026-07-02：`APP_NETXDUO_GATEWAY_STATS` board diagnostics。
- `C:\Users\afate\Repos\control_com_card\rs485_tcp\Src\modbus_gateway.c`，访问日期 2026-07-02：协议 helper 与 RTOS/NetX 分离。
