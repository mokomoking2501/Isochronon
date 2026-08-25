# 时钟层（lockwire/clock）：现状梳理与多后端计划 v1

> 定位：DST 架构 v2 §4.4 把时钟域立成一等可注入对象，v3.2 把 HLC 与物理钟并列、立了跨域分支禁令——但两者都停在**模型与纪律**层面。本文向下补齐"代码里时间从哪来"：一个跨 native(Linux/Windows)/RTOS(ThreadX)/裸机/JS/WASM/仿真七类执行环境皆有效的时钟层。按既定 litmus，"取时与定时"属于"怎么走"——归 **Lockwire**。
>
> 体例：凡 v2/v3.2 已定的事实只引用不重开；凡本文新提的设计均标注【提议】。

---

## 1. 现状盘点

### 1.1 架构侧已确立（既定，不重开）

| 既定项 | 内容 | 对时钟层的约束 |
|---|---|---|
| 能力纪律（v2 #11） | 墙钟/熵/I/O 是 ambient authority，只能经注入的 Reactor / Medium / seeded PRNG 获取；madsim 式 libc 符号覆盖在 MoonBit 跨后端不可行，故纪律前置为强制规范 | 时钟必须是**注入式能力**，不能是全局函数 |
| Reactor 接缝 | `now(Self) -> VTime`，生产=真实钟，仿真=虚拟钟 | 时钟层是该接缝的下层实现物 |
| 时钟域模型（v2 §4.4） | `θ_n(t)`：dθ/dt = 1 + y_n(t)；y_n = y0 + w_n(OU 随机游走) + g_n(T)；观测 `C_n(t) = θ_n(t) + ε_ts`；每端口 Δ_asym；参数以 Allan 偏差（IEEE 1139）标定 | VirtualClock 的参数面已经定型，照实现即可 |
| δ 预算分解 | δ_net / δ_clk / δ_exec / δ_probe 独立推导 | δ_clk 与 δ_probe 需要**代码级记账点** |
| κ 执行时间模型 | 零代价 / WCET 预算 / 实测采样三模式 | 定时器"迟醒"归 κ/δ_exec，不归时钟层 |
| v3.2 两域结构 | HLC（uhlc）与物理钟并列；跨域协议逻辑**禁止对跨节点绝对时间分支**，只许本地 elapsed 或因果序（spec lint） | 类型层必须能区分"可分支"与"不可分支"的时间 |
| E2-replay / E2-conform | 均以带时戳轨迹为输入 | trace 时戳必须可归一化到比对域 |

这些定了"时间长什么样、谁有资格碰"。没定的是：**类型层**（各种时间在代码里如何互斥）与**取数路径**（七个环境各自从哪读数、怎么定时唤醒）。

### 1.2 代码侧现状（moonecat / Lockwire 仓库）

已有资产：DC 同步全链路（SYNC0 + FRMW 漂移补偿 + 传播延迟测量）；VirtualBus / RecordingNic / ReplayNic / FaultNic 装饰器栈；analysis 引擎中的 jitter-profile 与 cycle-perf；hal/native（Linux raw socket + Windows Npcap）与 hal/mcu stub；learning/DcFingerprint 的自学习构想（PI 自整定 + RLS 漂移辨识）已立项未实现。

缺口四条：

1. **无独立时钟包**——取时代码散落在 HAL 与 runtime，每个后端各写各的；
2. **类型同质**——单调时戳、墙钟、DC 时间、虚拟时间在代码里都是裸 `Int64`/`UInt64`，跨域误用只能靠人肉纪律，v3.2 的跨域禁令没有编译期承载；
3. **定时器语义未抽象**——Linux 路径与未来 ThreadX 路径将各自为政，周期任务的相位锁定（DC-synchronous）没有统一入口；
4. **δ_clk / δ_probe 无记账点**——时钟换算误差与观测开销在代码里没有地址，E2-conform 的包络加宽量只能拍。

### 1.3 执行环境时钟源矩阵（"多后端"的多到底是什么）

两轴：MoonBit 编译后端（native/LLVM、wasm-gc、wasm、JS）× 宿主环境。乘开后实际要覆盖的是七行：

| 环境 | 单调时戳源 | 名义分辨率 | 定时唤醒 | 交叉时戳能力 | 陷阱 |
|---|---|---|---|---|---|
| Linux 工控机（native） | `clock_gettime(CLOCK_MONOTONIC / _RAW)` | ns 级 API，TSC/arch counter 背书 | `timerfd`(TFD_TIMER_ABSTIME) / `clock_nanosleep`；PREEMPT_RT 下唤醒抖动可压到几十 µs 量级 | PHC（/dev/ptpN）+ `PTP_SYS_OFFSET_PRECISE`（驱动支持时）；TSN 发车 `SO_TXTIME`/ETF 走 CLOCK_TAI | MONOTONIC 被 NTP 调频、_RAW 不被；二者均不计挂起时长 |
| Windows 工作站（native） | `QueryPerformanceCounter`（invariant TSC，QPF 现代系统常报 10 MHz） | ~100 ns | `CREATE_WAITABLE_TIMER_HIGH_RESOLUTION`；老路径 `timeBeginPeriod(1)` | 基本无 | 调度粒度差且无实时承诺——定位为工程站，不进时序断言 |
| RZ/N2L · ThreadX（native 交叉） | ARMv8-R Generic Timer `CNTVCT`（CNTFRQ 平台固定，以 HW 手册为准） | 几十 ns 量级 | ThreadX tick（TX_TIMER_TICKS_PER_SECOND=100 ⇒ 10 ms，**仅调度用**）+ 硬件比较中断做高精度唤醒 | **同片优势**：ESC DC 寄存器（0x0910）与 CNTVCT 在同一芯片内夹逼读取，不确定度极小 | tick ≠ 时戳——时戳必须走硬件计数器 |
| HPM6E8Y 裸机/RTOS（native 交叉） | MCHTMR（固定低频时基，频率以手册为准）+ `mcycle` CSR（@核频 600 MHz） | MCHTMR µs 级 / mcycle ns 级 | GPTMR 比较中断 | TSW/TSN-EP 内置 1588 时戳单元 | mcycle 每核独立，双核间读数不可直接比较 |
| 浏览器（wasm-gc / JS） | `performance.now()` | 默认 0.1–1 ms 量级粗化；COOP/COEP 跨源隔离后约 5–20 µs，仍注入抖动 | `setTimeout`（嵌套钳制 ≥4 ms）/ rAF | 无 | Spectre 缓解是政策性下限——前端**永不参与时序断言**，只做展示 |
| Node（JS 后端） | `process.hrtime.bigint()` | ns 名义 | 事件循环定时器，ms 级抖动 | 无 | MoonBit `Int64` 在 JS 后端以 BigInt 实现，热路径装箱开销可观 |
| SimReactor（任意后端） | 虚拟真值 t；一切观测值经 `C_n(t)` 换算 | 无限（确定性） | 虚拟事件队列 | 真值可得、不确定度可配 | 唯一能"作弊"读真值的环境——**只许 sim 设施用**，协议代码类型上拿不到（§3.6） |

WASI（wasm）行暂作名义支持：`clock_time_get` 给 ns 名义单调钟，但 moonbitlang/async 尚无 wasm 后端（§1.5），落地排后。

精度阶梯作直觉校准：NTP ms 级 → 软件 PTP 10–100 µs → 硬件 PTP sub-µs → EtherCAT DC 实测几十 ns（Cena et al. 的实验协议即 S3 对标方法）。VSC8541-05 的确定性收发延迟正是 Δ_asym 参数取小值的硬件根据。

### 1.4 协议时间基

| 时间基 | 纪元 | 宽度/单位 | 要点 |
|---|---|---|---|
| EtherCAT DC System Time | 2000-01-01 | 64-bit ns（部分从站仅实现 32-bit，≈4.295 s 回绕） | 参考钟=首个 DC 从站；漂移补偿=ARMW/FRMW 把参考钟 0x0910 系统时间持续灌给其余从站的时间比较单元；0x092C 系统时间差即伺服误差读数 |
| IEEE 1588 PTP / 802.1AS gPTP | 1970-01-01 **TAI** | s + ns | 无闰秒；当前 TAI−UTC = 37 s——与墙钟互换的固定坑 |
| Unix 墙钟 | 1970-01-01 UTC | — | 可被 NTP 跳变/调频；**调度与协议路径禁用** |
| HLC（uhlc，协调域） | 物理钟 + 逻辑计数 | 64-bit 物理 + 计数 | 只用于因果序，永不用于时序分支（v3.2 跨域规则） |

### 1.5 MoonBit 生态现状（2026-06 查证）

`moonbitlang/async` 0.19.x（实验性）：native/LLVM 后端下 Linux(epoll)、macOS(kqueue)、Windows(IOCP) 均已落地；JS 后端覆盖 IO 无关 API 与 fetch HTTP；**WASM 后端尚无**。有 timer（sleep/timeout），但其时间源**内置不可注入**——与能力纪律直接冲突，sim 构型下必须禁用（与 v3.2"zenoh-pico FFI 轨永在确定性边界外"同源逻辑）。

语言与库层面：核心库无单调钟；生态现有 time 类库是墙钟/日历语义，无域概念。后端原语齐备：native/LLVM 走 C ABI（`extern "C"` + 板级 .c stub，MoonMake 选板级实现正好接上）；JS 走 `extern "js"`；wasm 走宿主导入。`moon.pkg.json` 的 `targets` 字段支持按后端选源文件——**时钟层多后端落地的编译机制就是它**。

结论：生态不提供"可注入、跨后端、域感知"的时钟。这层必须自建；且自建恰是差异化所在——madsim 靠覆盖 libc 符号驯服依赖库，MoonBit 跨后端走不了这条路，**注入式时钟层是唯一解**（v2 #11 已论证），现在把它从纪律落成包。

---

## 2. 需求（从既定架构推导，不新增公理）

**R1 种类分离**：仿真真值（私有）、域内单调时戳、DC 时间、墙钟、HLC 五种时间在类型上互不混算。
**R2 能力化**：取时是能力不是全局函数——编译期可见谁持有时钟（能力纪律的类型化收口）。
**R3 域标记 + 不确定度一等**：跨域比较/减法必须经显式换算，换算结果携带误差界——**δ_clk 的类型化**。
**R4 双向可换**：同一 trait 后接真实源或 ClockDomainModel；DC 伺服等真实代码两侧同跑（E2 的前提）。
**R5 定时语义**：绝对截止期（**不早醒**保证；迟醒量可观测、归 κ/δ_exec 记账）+ 相位锁定周期任务，支持 master-shift / bus-shift 两模式（acontis 术语）。
**R6 七环境全覆盖**：§1.3 每行有落点；浏览器行显式降级为"展示级"。
**R7 取证友好**：trace 时戳标域；CrossStamp 是 E2 归一化的输入。
**R8 可验证**：纯函数核（伺服/换算/HLC/Allan 估计）与 IO 壳分离——前者 property test 起步，单调性与换算界是 `.mbtp` 谓词的合适候选（接既定 moon prove 路线）。

---

## 3. 设计

### 3.1 包定位与对 Reactor 的一处精化

`lockwire/clock` 作 **tier-0 mooncake**：零依赖、全后端可编译，moonecat / concord / moonzenoh 皆可依赖。

```
lockwire/clock        类型 + trait + 纯算法（servo / convert / hlc / allan）   — 全后端
lockwire/clock/os     native 绑定：Linux / Windows / macOS                    — targets: native, llvm
lockwire/clock/hal    ThreadX-R52 / HPM 裸机 C stub（MoonMake 选板）           — targets: native(交叉)
lockwire/clock/web    JS / 浏览器降级实现                                      — targets: js
（VirtualClock 实现同一组 trait，但住在 lockwire/sim——clock 包保持零依赖）
```

【提议】对 v2/v3.2 的一处接口精化：v2 把 `now()` 放在 Reactor 上，把"时间"与"I/O 就绪"两个能力耦在同一接缝。建议拆分——`Clock` 独立成 trait，Reactor **持有并委托**（`Reactor::now()` 保留为便捷转发，既有文档接口不破坏）。理由：WallClock / CrossStamper / CycleTimer 不属于 I/O 就绪语义；伺服等纯算法需要无 Reactor 的单测面。

### 3.2 类型层（示意，非最终语法）

```moonbit
pub struct Duration { ns : Int64 }            // 唯一可自由运算的时间量
pub struct Instant[D] { ns : Int64 }          // 域内单调；D 为幽灵域标记
pub struct DcTime { ns : UInt64 }             // DC 纪元 2000-01-01
pub struct WallTime { unix_ns : Int64 }       // 非单调；调度/协议路径禁用（lint）
pub struct Hlc { physical : Int64, logical : UInt32 }   // 协调域（v3.2）

pub enum MasterDomain {}                      // 域 = 空类型，仅作标记
pub enum DcDomain {}
pub enum SimTruth {}                          // VTime ≙ Instant[SimTruth]，仅 sim 内可见

pub struct Uncertain[T] { est : T, bound : Duration }   // 真值 ∈ [est−bound, est+bound]
```

三条语义规则：① `Instant[D] − Instant[D] = Duration` 合法；**跨 D 减法不可表达**，只能经 ClockRelation；② `VTime` 统一为 `Instant[SimTruth]`，与 v2 文本兼容；③ `Uncertain` 是 TrueTime 式区间——把"时钟不可知论"做进返回类型，调用方想拿裸值必须显式表态。

【风险预案】若 MoonBit 对未使用类型参数的告警/trait 域绑定造成阻碍（P0 第一周即试验），回退方案：运行时 `DomainId` 字段 + spec lint。损失编译期保证、保留纪律——v3.2 本就规划了 lint 通道，回退不伤架构。

【P0 实测 2026-06-26】`Instant[D]` 与 `ClockRelation[A,B]` 的幽灵域参数可编译并通过测试；当前 MoonBit trait 语法不接受 `trait Foo[D]` 形态，因此 P0 落地为：类型化数据路径保留 `Instant[D]`，能力 trait 返回/接收带 `DomainId` 的 `DomainInstant` / `DomainCrossStamp`，跨域误用的剩余检查交给后续 spec lint。

### 3.3 能力 trait 与 ClockRelation

```moonbit
pub trait MonotonicClock {
  now(Self) -> DomainInstant         // P0 实测：trait 层采用 DomainId fallback
  resolution(Self) -> Duration       // 名义粒度，如实上报（浏览器实现报粗化后值）
}
pub trait TimerDriver {
  sleep_until(Self, DomainInstant) -> Unit   // async；不早醒保证；迟醒量可观测
}
pub trait CrossStamper {
  cross_stamp(Self) -> DomainCrossStamp   // (本地, 对端, 不确定度半径)
}
pub trait WallClock { now_wall(Self) -> WallTime }      // 单列，调度禁用
```

**ClockRelation[A,B]** = `{ offset, rate_ppb, bound, asof }`，由同步过程维护（真机=DC/PTP 伺服；sim=真值直给、bound 可配），提供 `convert : Instant[A] -> Uncertain[Instant[B]]`，且 **bound 随 `asof` 老化按 Allan 参数增长**。这就是 δ_clk 的代码形态：E2-conform 比对时的包络加宽量直接从这里读，缺口④收口。

### 3.4 周期任务：CycleTimer（DC 伺服的新家）

```
CycleTimer { period, phase, servo : Pi(+可选 RLS 漂移前馈) }
  master-shift：本地 phase 被伺服向 DC 拉 —— 参考钟在总线（首 DC 从站）
  bus-shift  ：DC 被伺服向本地拉（持续写 0x0910 路径）—— 参考钟在主站
```

伺服是**纯函数**：输入 0x092C 读数序列，输出相位/频率修正。同一份伺服代码三处复用——真机闭环、sim 内被 FaultNic 扰动 `y_n/ε_ts/Δ_asym` 的 `C_n` 闭环、回放轨迹上离线重算。RLS 前馈即 DcFingerprint 自学习的挂点：它从"learning/ 里的构想"变成"servo 的一个可选项"，验证面直接复用 §3.6 的时钟战役。

### 3.5 落地矩阵（trait × 环境）

| | MonotonicClock | TimerDriver | CrossStamper |
|---|---|---|---|
| Linux | `clock_gettime(CLOCK_MONOTONIC)`（**决策**：用 MONOTONIC 而非 _RAW——与 timerfd 同基；_RAW 仅留作标定对照） | timerfd ABSTIME | PHC `PTP_SYS_OFFSET_PRECISE`（驱动支持时），否则读三明治夹逼 |
| Windows | QPC | 高分辨率 waitable timer | 不提供（编译期 impl 缺失即可见） |
| ThreadX-R52 | CNTVCT × CNTFRQ 换算 | 硬件比较中断 → 事件标志唤醒调度线程（与既定 ThreadX port 结论拼合：tick 只管粗调度） | **同片 ESC 夹逼**：读 0x0910 前后取 CNTVCT——单芯片内不确定度极小，这块板的独特优势 |
| HPM6E8Y | mchtmr（慢轴）；mcycle 仅限单核内测量（δ_probe 标定用） | GPTMR 比较中断 | TSW 1588 时戳单元 |
| Node (js) | hrtime.bigint | 事件循环（标注 ms 级抖动） | 不提供 |
| 浏览器 (js/wasm-gc) | performance.now（resolution() 如实上报粗化） | setTimeout（展示级） | 不提供 |
| SimReactor | `C_n(t)` | 虚拟事件队列 | 真值 + 可配 bound |

横切注意：JS 后端 Int64=BigInt 的装箱开销——展示路径提供 `Double` 毫秒镜像接口，`Instant`/`Duration` 本体不动；交叉编译行的 C stub 由 MoonMake 按板选择，`targets` 字段按后端选 .mbt 源。

### 3.6 VirtualClock 与 DST 内核缝合

VirtualClock 即每节点一个 ClockDomainModel 实例（v2 §4.4 全参数：y0、OU(σ,τ)、g(T)、ε_ts、Δ_asym），参数以 Allan 目标曲线标定。三个关键语义：

1. **定时器到期换算**：`sleep_until(d)` 的真值到期时刻 = `C_n⁻¹(d)`——本地钟漂移如实改变任务节拍。这不是实现细节，是被测对象本身：DC 伺服战役施压的正是这条路径。到期事件入 `(VTime, …)` 队列后仍受 v2 §4.2 合法随机线性化支配。
2. **真值封锁**：`Instant[SimTruth]` 只暴露给 sim 设施（Monitor/Verdict/比较器），协议代码在类型上拿不到真值——能力纪律从评审项变成编译错误。
3. **S0 验收新增一条**：时钟层确定性自检——同 seed 双跑，全部 now/cross_stamp 序列逐点相等。

### 3.7 与 moonbitlang/async 的关系

三条处置：① Lockwire reactor 自有（ThreadX port 既定结论），时钟层挂自有 reactor，**不依赖** async 的 timer；② 依赖审计：任何引入 async 的包，sim 构型下其 sleep/timeout 入 lint 禁用清单（能力纪律执行面）；③ 可选上游议题：向 async 提"可注入时间源"hook——若被接受，生态包在 sim 内可驯化，OSC 叙事亦加分；不接受则维持禁用清单，无损。

### 3.8 取证与 E2 时戳归一化

trace 事件时戳改为 `(domain_id, raw_ns)` 对，会话头记录各域 ClockRelation 快照序列。归一化规则：真机轨迹各时戳经其域→比对域换算，`bound` 并入 δ 包络；sim 轨迹直接有真值。δ_probe 获得代码记账点：`now()`/`cross_stamp` 的实测开销（R52 PMU / RISC-V mcycle）作为 clock/os、clock/hal 包的**随版本发布的标定常数**。

---

## 4. 路线图（与既有 S0–S3 阶段对齐）

| 阶段 | 内容 | 完成判据 |
|---|---|---|
| **P0**（接 S0） | 类型层 + trait + 纯算法核（servo/convert/hlc/allan）+ VirtualClock；**第一周做 MoonBit 表达力试验**（幽灵域参数、trait 域绑定），主路/回退二选一定案；时钟层确定性自检入 S0 验收 | 纯 sim 全绿；同 seed 双跑时戳序列逐点相等 |
| **P1** | clock/os：Linux 全套（MONOTONIC/timerfd/PHC）+ Windows（QPC/waitable timer）；MoonECAT MainDevice不直接读取OS时间，只经already-running `EtherCatLinkPort`的absolute poll/wait，由stack-owned provider adapter绑定当前`LinkSession` clock domain | 协议核心内`clock_gettime`/裸OS sleep清零，backend与LinkSession保持唯一时间owner（缺口①②收口） |
| **P2**（接 sim 战役） | DC 伺服迁入 CycleTimer 纯函数核；FaultNic 时钟扰动战役跑通 master-shift / bus-shift 两模式；RLS 前馈（DcFingerprint）作为伺服可选项接入 | 注入 y_n/ε_ts/Δ_asym 下两模式均收敛且残差曲线可复现 |
| **P3**（接 S3 真机） | clock/hal：ThreadX-R52（CNTVCT + 比较中断 + 同片 ESC 夹逼）、HPM6E8Y（mchtmr/GPTMR/TSW）；δ_probe 标定数据产出；SYNC0 示波器对标（Cena 实验协议） | 真机 cross_stamp 不确定度实测 ≤ 标定值；δ_probe 常数入库 |
| **P4** | clock/web 展示级实现；trace 时戳归一化进比较器——E2-replay 全链路改用新时戳格式 | 一条真机轨迹与其 sim 重放在新格式下完成一次 E2 比对 |
| **P5**（生态，可选） | 独立 mooncake 发布（OSC 包矩阵 tier-0 增列）+ async 上游 hook 议题 | — |

---

## 5. 风险与开放问题

**类型系统承载力**：幽灵域参数与 trait 域绑定是 P0 第一周的试验项，回退路径已备（§3.2），不阻塞后续阶段。
**硬件常数待实测**：CNTFRQ、MCHTMR 频率、各取时路径开销均以手册+实测为准——占位值不得进入标定库。
**WASI 行**：async 无 wasm 后端，名义支持不排进 P0–P4；需求出现时单独立项。
**32-bit DC 从站回绕**（≈4.295 s）：换算层做高位重建，列为 convert 的固定测试用例族。
**闰秒 / TAI−UTC=37 s**：只出现在 WallTime↔PTP 换算，隔离在 clock/os 报表路径；协议路径无墙钟则无此坑。
**Windows 定位**：不做实时承诺，文档化为工程站，防范围蠕变。

---

## 6. 一句话定位

时钟层是把 v2"时间是一等对象"从**模型句**落成**类型句**的那一步：五种时间类型 + 一个可注入能力面，使 δ_clk 与 δ_probe 在代码里有了地址；而七个执行环境，只是同一组 trait 的七个 impl。

---

### 依据与参照

既有内部文档：DST 架构 v2（§4.1 能力纪律、§4.2 PDES 推进、§4.4 时钟域模型）、v3.2（两域结构、HLC、跨域分支禁令）。
实测与计量：Cena et al.《Evaluation of EtherCAT Distributed Clock Performance》（S3 对标协议）；IEEE 1139（Allan 偏差）。
标准与厂商：IEEE 1588 / 802.1AS；ETG.1000 系（DC 寄存器语义）；Beckhoff InfoSys DC 文档；acontis EC-Master（master-shift / bus-shift 术语）；linuxptp/phc2sys（伺服工程参照）。
先例：Spanner TrueTime（不确定度区间作为返回类型）；madsim / turmoil / FoundationDB（注入式时间）；NeSTiNg（节点本地钟仿真）。
生态查证（2026-06-11）：moonbitlang/async 0.19.x README——native/LLVM 下 Linux(epoll)/macOS(kqueue)/Windows(IOCP)，JS 后端部分支持，无 wasm 后端，timer 时间源不可注入。
