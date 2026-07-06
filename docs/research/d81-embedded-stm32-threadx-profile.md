# D81 STM32/ThreadX 嵌入式 LiveTransport 后端

## 范围
- 任务：在 F4 已建立的 `live_transport` extenum 扩展点之上，新增 `lockwire/hal/embedded` 包，补齐 STM32（MAC/CAN-FD/UART/clock/irq/dma/frame-pool）+ ThreadX reactor 后端的 C stub 库，作为新 `LiveTransportKind` 变体 `Stm32EthKind` 在自身包内 `extenum +=` 扩展并 `init` 注册 handler；host moonbit test 模拟 evidence；交叉编译方案文档化。
- 运行阶段：host 上是 MoonBit mock（dispatch 模拟），硬件上是 C stub（外部 arm-none-eabi-gcc / ThreadX 构建消费）。
- 证据类别：本地代码、本地 test、C stub 源码、计划文档；**不包含**真实 STM32 板级编译/烧录、MAC/CAN/UART 实跑、pcap/tshark 或设备互操作 evidence。
- 范围裁决（用户 2026-07-06）："C stub 库 + host test 模拟"，**不接 ThreadX/NetX 真源码**；板级实跑留 L2D deferred。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| F4 extenum 扩展点 | `lockwire/live_transport/live_transport.mbt` | `LiveTransport`/`LiveTransportKind` 是开放 ADT，后端在自己的包内 `+=` 变体、`init` 注册 handler。 | 采纳 | D81 照此模式新增 `Stm32EthKind`/`Stm32EthLink`，零侵入 live_transport。 |
| F4 native plugin | `lockwire/driver/native/live_transport_plugin.mbt` | `extenum @live.LiveTransportKind += { NpcapKind; RawSocketKind }` + `init` 注册 7 个 transport handler + clock/rt handler。 | 采纳为模板 | embedded 包同结构：extenum += 变体 + init 注册 transport handler。 |
| D59 threadx skeleton | `lockwire/hal/threadx_skeleton.mbt` | 已定义 7 个 BSP hook 符号（`lockwire_threadx_clock_now` / `lockwire_threadx_mac_link_port` 等）的 descriptor，但只是数据，无 C stub 实现、无 extenum 后端。 | 采纳符号 | D81 把这 7 个符号实现为 C stub（方案证据）+ extenum 后端 dispatch。 |
| D59 HAL capability catalog | `lockwire/hal/hal.mbt` | 已声明 embedded clock/IRQ/DMA/MAC/CAN-FD/UART/link-port gates。 | 采纳 | embedded 包复用同一 HAL capability 体系，catalog 条目 `hal_hook_id` 指向 D59 hook id。 |
| native stub catalog | `lockwire/driver/native/stub_catalog.mbt` | `NativeStubCapabilityLedgerEntry` + target gate / live boundary / fallback 枚举。 | 采纳模式 | embedded 包建独立 `EmbeddedStubLedgerEntry` + `StubTargetStm32Threadx` / `StubHostMockBoardDeferred`，不污染 native catalog。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 嵌入式 link 后端 | `extenum @live.LiveTransportKind += { Stm32EthKind }` | protocol adapter / CLI | 协议栈经 `@live.live_*` master dispatch 打开 STM32 ETH link，与 Npcap/raw-socket 同构。 |
| link 句柄 | `extenum @live.LiveTransport += { Stm32EthLink(Bytes, Bool) }` | `@live.live_*` handler | 持本地 MAC + live-opened 标志；硬件上替换为 ETH DMA descriptor。 |
| C stub 库 | `c/stub_stm32_eth.c`、`c/stub_threadx_reactor.c`、`c/stub_stm32_periph.c`、`c/stub_embedded.h` | 外部 arm-none-eabi-gcc 构建 | 方案证据：实现 D59 的 7 个 `lockwire_threadx_*` / `lockwire_stm32_*` 符号，platform-gated 到 STM32 family，host 编译为空。 |
| stub ledger | `EmbeddedStubLedgerEntry` + `embedded_stub_catalog()` | host moonbit test | 审计 7 个 BSP hook 符号的 target gate / live boundary / requires_bsp/irq/dma/link_port。 |
| 交叉编译方案 | 本文档 §交叉编译方案 | 研究 / 后续 L2D | 记录 STM32 HAL + ThreadX + C stub 的外部构建路径，板级烧落实跑留 L2D。 |

## 实现细节

### extenum 扩展（`embedded_transport.mbt`）
- `pub(all) extenum @live.LiveTransportKind += { Stm32EthKind }`
- `pub(all) extenum @live.LiveTransport += { Stm32EthLink(Bytes, Bool) }`
- `init` 注册 7 个 transport handler：open/send/receive/close/local_mac/live_opened/kind_label。
- handler chain 是"第一个返回 Some 的胜出"，embedded handler 只 match 自己的 `Stm32EthLink` 变体，与 native plugin handler 不冲突。
- **不注册全局 clock/rt handler**：host 上由 native plugin 接管 `live_highres_micros`/`live_now_millis`/`live_sleep_until`，embedded 包不覆盖；STM32 clock 是 C stub 符号（`lockwire_threadx_clock_now`），不是 host-runnable。

### host mock 行为
- `stm32_open`：`allow_live=false` 时 `raise OpenFailed`（board-level deferred），`allow_live=true` 时返回 `Stm32EthLink(02:00:00:00:00:01, true)`。
- `stm32_send`：返回帧长，空帧 `raise IoFailed("send", -1, "empty frame")`（exercise raise 路径）。
- `stm32_receive`：`raise RecvTimeout`（host 无帧）。
- `stm32_close`：返回 true。
- `stm32_local_mac`/`stm32_live_opened`：从 `Stm32EthLink` 字段提取。

### C stub 库（方案证据，host 不编译）
- `c/stub_embedded.h`：声明 7 个 BSP hook 符号，platform-gated `#if defined(STM32F4) || defined(STM32F7) || defined(STM32H7) || defined(STM32H5)`。
- `c/stub_stm32_eth.c`：ETH MAC link port（open/send/receive/close/local_mac）+ DWT clock + frame pool（3 个 hook）。
- `c/stub_threadx_reactor.c`：IRQ 绑定 + DMA region（2 个 hook）。
- `c/stub_stm32_periph.c`：CAN-FD + UART link port（2 个 hook）。
- `moon.pkg` **不放 `native-stub`**：C 源码由外部构建消费，不进 host `moon` build。

### stub catalog（`embedded_catalog.mbt`）
- `EmbeddedStubTargetGate::StubTargetStm32Threadx`（"stm32-threadx-cross-compile-only"）。
- `EmbeddedStubLiveBoundary::StubHostMockBoardDeferred`（"host-mock-board-deferred"）。
- 7 个 ledger entry 覆盖 D59 全部 BSP hook 符号，3 个 distinct C 文件。
- `EmbeddedStubCatalogReport::passes()` 校验 entry_count==7、distinct_c_files==3、bsp_hook_count==7、irq>=4、dma>=3、link_port>=4、all_board_deferred。

## 交叉编译方案（板级实跑留 L2D deferred）

外部构建消费 C stub，不进 `moon` build：

1. **工具链**：`arm-none-eabi-gcc` + newlib，目标如 `arm-none-eabi` Cortex-M7（STM32H7）/ M4（STM32F4）。
2. **STM32 HAL**：STM32CubeMX 生成 HAL 工程（ETH/FDCAN/UART/DMA 初始化），C stub 调用 `HAL_ETH_*`/`HAL_FDCAN_*`/`HAL_UART_*`。
3. **ThreadX**：ThreadX/NetX Duo 源码接入 `tx_application_define()`，IRQ 绑定到 ThreadX 中断处理线程；`defer_thread_restricted_calls=true`（D59）确保 NetX API 在业务线程调用。
4. **frame pool**：DMA-safe SRAM region（H7 AXI SRAM），MPU 配置 non-cacheable；slot 分配/释放由 `lockwire_threadx_frame_pool_region_*` 管理。
5. **MoonBit 接入**：未来若 MoonBit bare-metal 交叉编译支持，`lockwire/hal/embedded` 的 extenum handler 改为调用 C stub（经 FFI）；当前 host 上是 mock，硬件上由外部 C 工程直接链接 C stub 并实现同样 dispatch 语义。
6. **板级 evidence slot**：D59 的 `evidence_slot`（`board.mac.netxduo-link` / `board.canfd.link-port` / `board.uart.rs485-idle-frame` / `board.clock.tick-or-cycle-counter` 等）由 L2D 板级实跑填充。

## 验证
- `moon check lockwire/hal/embedded --target all`：0 warnings / 0 errors。
- `moon test lockwire/hal/embedded --target wasm-gc`：7/7 passed（catalog + extenum dispatch + send/receive/close + clock）。
- `moon fmt`、`moon info`（mbti 新增 `Stm32EthKind`/`Stm32EthLink`/`EmbeddedStub*`）。

## 风险与开放问题
- 本轮不编译真实 STM32 工程、不烧录、不接 ThreadX/NetX 真源码、不跑板级 MAC/CAN/UART；板级 evidence 留 L2D deferred。
- host mock 不覆盖真实 ETH DMA 收发时序、WKC、DC 同步等 EtherCAT 语义，也不覆盖 PROFINET IRT 周期；这些由协议栈上层 + 板级实跑承担。
- CAN-FD/UART 作为 link backend 的 `LiveTransportKind` 变体（`Stm32CanFdKind`/`Stm32UartKind`）留作后续 extenum 扩展，本轮只打通 ETH 扩展点 + 7 hook C stub 方案证据。
