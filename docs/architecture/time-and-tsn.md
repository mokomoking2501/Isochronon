# 时间、TSN 与 IEEE 802.1AS

## 时间域

运行中至少区分：

- `LogicalTime`：simulation/replay 中的因果和调度坐标；
- `MonotonicTime`：本地经过时间与 timeout；
- `DeviceTime`：设备或链路提供的时钟域；
- `WallTime`：展示、审计和外部关联用 UTC 时间。

四者不得隐式转换。`RunClockPlan` 在运行前固定各 domain、转换关系、允许误差和不可用策略。Replay 的 wall-clock pacing 只是消费策略，不改变 trace 中的 logical order。

同一 logical time 的事件用 monotonic `event_id` 形成全序。wall/device timestamp 不能代替这一顺序。

## TSN 边界

TSN 不是一个 `supports_tsn: Bool`。能力必须按机制和证据声明，例如：

- time synchronization；
- scheduled traffic；
- frame preemption；
- per-stream filtering/policing；
- queue/shaper behavior；
- redundancy；
- configuration/management。

Lockwire 可承载这些机制的运行、模拟、测量和 trace；工业 profile、工程参数映射、CNC/CUC、YANG 和协议解释位于 provider/profile/IsoProject 外层。

## 802.1AS/gPTP

IEEE 802.1AS 本身定义时间同步、时钟源选择和时序损伤指示，因此它不是 `Clock` primitive 的实现细节。目标布局：

```text
lockwire/clock
  通用 time domain、measurement、clock source、conversion

lockwire/time_sync
  SyncMeasurement、ClockQuality、ServoInput/Output、sync health

lockwire/ethernet/gptp
  802.1AS message/state/BMCA/port behavior 与 Ethernet timestamp binding
```

`lockwire/ethernet/gptp` 可以：

- 编解码和运行 gPTP 链路层交换；
- 管理时钟源选择、port 状态和 sync state；
- 消费 hardware/software timestamp；
- 输出 offset、rate ratio、path delay、uncertainty、clock quality、time-base change 和 sync-loss 等通用事实；
- 把全部决策写入 `RunTrace`；
- 在 sim/replay/fault/native backend matrix 中使用同一协议核心。

它不得：

- 把 60802 或 PROFINET TSN profile 参数塞入通用 clock core；
- 把同步成功等同于 bounded application latency；
- 用 host mock 或 simulation 声称真实硬件 timestamp accuracy；
- 让 gPTP 状态替代 `event_id` 的 canonical execution order。

## 能力和 assurance

time-sync capability 与 scoped assurance 必须分开。推荐 observation/claim 输入包括：

- timestamp source 和 resolution；
- syntonization/synchronization state；
- offset/path-delay/rate-ratio envelope；
- selected grandmaster/clock identity；
- domain 和 port identity；
- discontinuity、degradation、timeout 和 loss；
- observation interval 和 confidence。

802.1AS claim 必须限定 exact interface、timestamp source、clock/port/domain、observation window、operation 和 artifact graph。simulation、software timestamp、hardware timestamp、servo/BMCA/port-state 验证是不同 scope，不能通过等级递增互相替代。没有受验证 clock conversion 时，禁止跨 runtime/capture/device clock 相减、排序或产生 latency/accuracy claim。

真实测量和 assurance 属于独立 `AR7T-IEEE-8021AS-ASSURANCE`，不被首个 Npcap/MoonECAT identity claim 覆盖。

## 外部 profile

IEC/IEEE 60802、PROFINET over TSN、工程 topology/profile 和管理模型消费上述通用能力，但由各自 profile/provider/IsoProject binding 拥有。它们不得反向污染 Lockwire 的通用 time-sync API。

## 参考

- IEEE 802.1 TSN Task Group：<https://1.ieee802.org/tsn/>
- IEEE Std 802.1AS-2025：<https://standards.ieee.org/ieee/802.1AS/11968/>
- IEC/IEEE 60802：<https://1.ieee802.org/tsn/iec-ieee-60802/>
