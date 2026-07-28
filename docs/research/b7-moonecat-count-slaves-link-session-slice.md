# B7 MoonECAT `count_slaves` Link Session 组合纵切研究

## 1. 目标与边界

B7 只验证 Lockwire 的运行语义能否承载同一份 MoonECAT 协议核心，不把 EtherCAT 语义搬入 Lockwire。唯一协议入口固定为：

```text
MoonECAT/protocol/discovery.mbt
  protocol.count_slaves(nic, timeout)
```

provider-owned `LinkSessionNic` 只实现 MoonECAT `@hal.Nic` 与 Lockwire Link Session 之间的适配。BRD、register `0x0000`、EtherCAT frame/PDU codec 和 WKC 解释继续由 MoonECAT 拥有。

本项覆盖：

- one-slave Sim；
- strict Replay；
- `Fault(Sim)` 在 `WireRx/FaultRx` 丢帧；
- concrete Npcap Link Session Adapter 的构建与默认 no-live 拒绝；
- offline pcapng 由 native TShark 独立解码。

本项不声称：

- 已打开真实 NIC；
- 已发现真实 EtherCAT 从站；
- 已取得真实 WKC/live pcap；
- DMA、AF_XDP 或完整 hot-path zero-copy；
- B8 旧 `live_transport` caller 迁移或删除已经完成。

## 2. 当前实现核对

| 能力 | 现有实现 | B7 需要补齐 |
|---|---|---|
| 协议入口 | `MoonECAT/protocol/discovery.mbt` 的 `protocol.count_slaves` | runner 只能直接调用该函数 |
| HAL seam | `MoonECAT/hal/hal.mbt` 的开放 `@hal.Nic` trait | provider-owned `LinkSessionNic` |
| provider Sim 语义 | `MoonECAT/hal/mock/VirtualBus::process_frame`、`VirtualSlave` | 一个 provider-owned slave fixture，不能在 Lockwire 重写 WKC |
| Link Session 生命周期 | `lockwire/link_session` 的 typed envelope、absolute `Deadline`、opaque lease/pump/epoch | Adapter 对每个 TX/RX 走完整 acquire/write/submit/complete 与 stage/poll/read/release |
| decorator | `lockwire/link_session/adapters` 的 Sim/Replay/Recording/Fault | 形成同一 provider runner 可替换的组合 |
| native substrate | `lockwire/driver/native/NativeNpcapLinkSession` | concrete typed Ethernet Link Session Adapter 和默认 no-live gate |
| trace/replay | strict duplex transcript、pcapng packet + Custom Block | provider 运行产物、strict exhaustion、外部 TShark oracle |
| fault | `BoundedFaultPlan` 和 generic `FaultAdapter` | actual outcome 必须绑定 epoch generation、truth point、direction、target、plan、input/output/timing，不能由调用方填写 |
| timing evidence | Link Session 有 typed absolute `Deadline` | provider 记录 HAL requested timeout、冻结的 absolute deadline、backend observed wake、remaining budget |
| copy/backend evidence | `CopyPath`、`BackendDetail` vocabulary 已存在 | provider 对每次实际 I/O 记录结构化事实 |

## 3. `count_slaves` 调用链

```text
protocol.count_slaves
  -> transact_pdu(BRD, broadcast_address(0x0000), 1 byte)
  -> transact
     -> nic.send(frame.encode())
     -> loop nic.recv(timeout)
        -> ignore 最多 32 个特定 decode error
        -> 返回有效 EtherCAT frame
  -> response PDU WKC
  -> reinterpret_as_int()
```

约束：

1. runner 不调用 `runtime.scan`，也不复制 `count_slaves`。
2. Sim backend 只把 raw frame 交给 MoonECAT `VirtualBus::process_frame`。
3. Replay backend 必须校验 TX、返回 RX，并在结束时校验 transcript 完全耗尽。
4. `Fault(Sim)` 的 drop-Rx 应使 `count_slaves` 收到 `@hal.EcError::RecvTimeout`，不得返回伪造 WKC。

## 4. 相对 timeout 到绝对 deadline

MoonECAT `@hal.Nic::recv` 接收相对 `Duration`，Lockwire 接收 typed absolute `Deadline[D]`。转换规则固定为：

1. 在一次 `send` 之后第一次进入 `recv(timeout)` 时读取一次 Run Epoch Clock。
2. 只做一次 `deadline = now + timeout`，并缓存到当前 transaction generation。
3. 同一 send generation 的后续 `recv(timeout)` 必须复用缓存 deadline；MoonECAT 因无效帧再次调用 `recv` 时不能续期。
4. backend 只接收 absolute deadline 或由它计算出的非负 remaining duration。
5. `observed_wake_ns` 可以早于或等于 deadline；超时返回时不得晚于 backend 可解释的调度/时钟分辨率边界。
6. 新一次成功 `send` 才能开始新的 transaction generation 并清除旧 deadline。

负例必须覆盖：

- 第二次 `recv` 传入更大的 relative timeout，冻结 deadline 不变；
- observed wake 推进后 remaining budget 只减不增；
- drop-Rx 超时不触发 deadline renewal；
- clock domain 不匹配 fail closed。

## 5. actual fault outcome 权限边界

B6 已删除 caller-supplied fault digest/lineage/`LiveFaultFact` producer。B7 不恢复这些入口。

正确的依赖方向应为：

```text
link_session
  <- fault
  <- trace
fault + trace
  <- fault/provider
  <- link_session/adapters
  <- fieldbus_core/moonecat_link_session_adapter
```

其中 `fault/provider` 保留公开 facade；实现与 `SessionRecorder` 同包落在
`trace/provider_fault.mbt`，避免为了跨包调用而重新公开 caller-supplied
fault 字段。该实现拥有一次性、字段私有的 provider outcome：

- exact Run Epoch id + generation + run config digest；
- truth point、direction、target；
- frozen `FaultPlanDigest`；
- actual input digest；
- actual output digest 列表；
- mechanism、step、copied/held/dropped；
- apply/complete timing；
- live 时的 authorization/scope digest 与 used/remaining quota。

每个 Run Epoch 只能 claim/bind 一个 opaque recording instance，live provider
grant 必须在该实例绑定后才能转移。outcome 只能由绑定到同一 Run Epoch 的 provider executor 调用真实
`BoundedFaultPlan.apply` 后得到；外部调用方不能构造，也不能重复用于生成
trace fact。offline executor 可直接返回 outcome；live executor 的普通 `apply`
和 `release_ready` 均 fail closed，只能由 provider 内的 `apply_recorded` 在 exact
唯一 recorder 接收并 flush provider fact 后返回 outcome。unbound recorder、
同字段但来自另一 Session 的 recorder 和同 epoch 第二 recorder 均被拒绝：

- offline generic fault 写 `FaultOutcomeFact`；
- live fault 只有在一次性 live provider grant 已被绑定、实际 outcome 已产生并消耗 quota 后，才能写 `LiveFaultFact`；
- no-live gate、dry-run 或仅 preflight 不得生成 `LiveFaultFact`。

B7 的正向 fault 证据来自 offline `Fault(Sim)` drop-Rx。live producer 的结构与拒绝路径可以构建和测试，但在未打开 NIC 的情况下 `live_fact_count` 必须保持 `0`，真实 live 事实继续属于 Evidence Closed。

## 6. provider I/O 事实

每次 provider I/O 至少记录：

| 字段 | 说明 |
|---|---|
| `epoch_id` / `epoch_generation` | 防止相同公开 epoch id 的 stale outcome |
| `transaction_generation` | 每次成功 send 推进 |
| `truth_point` / `direction` | `ProtocolTx/WireTx/WireRx/ProtocolRx` 与 Tx/Rx |
| `backend_id` / `endpoint` | 与冻结 Run Epoch 精确一致 |
| `backend_operation` / `raw_code` / `detail` / `retryable` | 结构化 `BackendDetail` |
| `copy_path` | `MaterializedBytes`、`PooledCopy` 等明确枚举 |
| `requested_relative_timeout_ns` | MoonECAT HAL 输入 |
| `absolute_deadline_ns` | 一次转换后冻结的 deadline |
| `observed_wake_ns` | backend 实际返回或超时观测 |
| `remaining_before_ns` / `remaining_after_ns` | 证明预算不扩大 |

字符串 label 只能补充诊断，不能代替这些结构化字段。

## 7. 实现切片

1. 增加 provider-neutral backend seam 和 typed Npcap Adapter/no-live gate。
2. 增加 `fieldbus_core/moonecat_link_session_adapter`，先闭合 one-slave Sim。
3. 同一 runner 接入 strict Replay。
4. 接入 drop-Rx `Fault(Sim)` 与 provider-bound fault outcome。
5. 接入 Recording、provider I/O facts、pcapng artifact。
6. 运行 native TShark 外部 oracle。
7. 审计 public API、package boundary、no-live 声明和 `TASKS.md` 回填。

## 8. 验收判定

Architecture Closed 的最低判定：

- runner 源码只出现一次 `@protocol.count_slaves` 调用；
- Sim 返回 `1`；
- Replay 返回 `1` 且 strict exhaustion PASS，篡改或剩余事件 FAIL；
- Fault(Sim) drop-Rx 返回 `RecvTimeout`，绝对 deadline 未续期；
- provider I/O/fault facts 包含上述结构化绑定；
- Npcap concrete Adapter 在未显式授权时于打开 NIC 前拒绝；
- offline pcapng 由 native TShark 解码出 EtherCAT `0x88a4` frame；
- 所有测试、审计、格式化、generated interface 与 package-boundary oracle PASS。

Evidence Closed 继续要求：

- 同一 runner 的真实 NIC/真实从站 `count_slaves == 1`；
- 同一 live epoch 的真实 pcap；
- TShark 对 live pcap 的 frame/WKC 结果与 runner 对照一致。

## 9. 实现与验证结果

最终组合边界保持为：

```text
fieldbus_core/moonecat_link_session_evidence_cmd
  -> fieldbus_core/moonecat_link_session_adapter
     -> MoonECAT protocol/hal/mock
     -> lockwire Link Session/adapters
```

既有 `fieldbus_core/moonecat_master_harness` 继续保持 descriptor-only，不直接
import provider runtime；实际纵切 runner 位于
`fieldbus_core/moonecat_link_session_adapter::run_count_slaves`，证据入口位于
`fieldbus_core/moonecat_link_session_evidence_cmd`。这是 package-boundary oracle
要求的依赖方向，不以静态 harness 伪造运行结果。

实现结果：

- Sim 与 strict Replay 均由同一个 `run_count_slaves` 调用唯一
  `@protocol.count_slaves`，结果为 `1`；
- offline `Fault(Sim)` 在 `WireRx/FaultRx` 实际执行 drop，结果为
  `RecvTimeout`，`fault_fact_count=1`、`live_fault_fact_count=0`；
- live grant 与 executor 均为一次性；标准 live `FaultAdapter` 只有在
  provider 内部 `apply_recorded` 将 fact 成功记录并 flush 后才释放输出；
  直接调用 live `apply`、live `release_ready`、incomplete 或 sink failure
  都 fail closed；
- 同一 Run Epoch 只允许一个 opaque recording instance；live provider transfer
  要求它先绑定，unbound/foreign/duplicate recorder 不能生成 fact 或解锁输出；
- `ProviderFaultExecutor::offline` 与普通 `FaultAdapter::new` 都拒绝
  `LiveRun` epoch，不能借 offline 构造绕过 live recording gate；
- `LiveFaultScope`、offline/live executor 与每次 apply 都校验
  `FaultTx` 只能绑定 `ProtocolTx/WireTx`、`FaultRx` 只能绑定
  `WireRx/ProtocolRx`；
- Session transcript schema v2 结构化保存 epoch generation、target、
  plan digest、apply/complete timing、copied/held/dropped、lineage digest 和
  live quota，不再依赖 label 承担事实字段；
- provider deadline fact 分开记录 backend operation 前后的 remaining
  budget，Replay 的 10 ns 推进可观测，timeout 为正数到零，late wake 不能
  通过报告；
- concrete Npcap Adapter 要求 exact live Run Epoch、显式 interface/live
  permission 与同一 opaque native high-resolution epoch origin；本项没有
  枚举或打开 NIC。

验证事实：

- `moon check --target all`：PASS；
- 相关包 `wasm` / `wasm-gc` / `js`：各 `192/192`；
- 相关包 `native`：`211/211`；
- 全 workspace `moon test --target wasm-gc`：`3558/3558`；
- package-boundary oracle：PASS，`116` 个 package，
  `provider_harness_descriptor_dependency_count=0`；
- native evidence：Sim `1`、Replay `1`、Fault `timed-out`、
  deadline conversion `1`、未续期、预算未扩大；
- offline pcapng：`720` octets，SHA-256
  `2F3107E8441E862F73A86429F71723311267A65718288B00038565E3D80CC650`；
- TShark 4.6.3 独立解码为 EtherCAT `0x88a4` BRD，请求 WKC `0`、响应
  WKC `1`。

以上只闭合 Architecture Closed。真实 NIC、真实从站和 live pcap 尚未执行，
因此 Evidence Closed 仍保持未闭合。
