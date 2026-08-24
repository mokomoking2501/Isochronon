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

### EtherCAT ETG.1700

ETG.1700 CP 12/3 与 CP 12/4 是 MoonECAT `ethercat_tsn` optional pack，不是 Lockwire 的
`supports_tsn` flag，也不进入 Base MainDevice Closure。责任固定为：

- Lockwire：802.1AS/gPTP engine、timestamp/clock-domain facts、generic VLAN/stream scheduling
  backend capability、fault/trace 和 scoped measurement；
- MoonECAT `ethercat_tsn`：EtherCAT OUI、segment identity、stream selector、outbound/inbound
  stream pair、traffic-class adaptation、可能跨 cycle 的 request-response turnaround、DC 2000 epoch
  与 gPTP 1970 epoch 的 checked conversion；
- IsoProject/provider composition：exact segment/stream/VID/priority/reservation intent、selected
  implementation 和 backend requirement；
- assurance：分别验证 802.1AS sync、stream reservation/scheduling、EtherCAT adaptation、DC lock
  与 end-to-end timing，不能互相替代。

ETG.1700 local reference 为 draft V0.9.1，因此当前只能形成 optional research/implementation target，
不得声称 stable profile conformance。TSN network 可能让 EtherCAT turnaround 超过一个 cycle；
该 pack 必须使用明确的 multi-cycle correlation/budget，不能放宽 direct-mode Base MainDevice 的
single-cycle transaction invariant。

## 参考

- IEEE 802.1 TSN Task Group：<https://1.ieee802.org/tsn/>
- IEEE Std 802.1AS-2025：<https://standards.ieee.org/ieee/802.1AS/11968/>
- IEC/IEEE 60802：<https://1.ieee802.org/tsn/iec-ieee-60802/>
- `MoonECAT/References/ETG1700_S_D_V0i9i1_EtherCATTSNCommunicationProfile/`：
  local ETG.1700 draft V0.9.1，accessed 2026-08-24。
