# Lockwire Link Session 设计裁决

日期：2026-07-28

状态：Historical accepted baseline，部分决定已由 AR2–AR7 取代。

> Supersession notice（2026-08-01）：本文中的 `fieldbus_core`/根 provider、`count_slaves`、全局 evidence level，以及 D39 pcapng 单一 authority 均不是当前目标架构。现行规范以 [`docs/architecture/real-backend-and-assurance.md`](../architecture/real-backend-and-assurance.md)、ADR-0009 和 AR6 单一 `RunArtifactBundle` 为准；pcapng 现在是独立 CAS evidence blob，不能单独成为 replay truth。

关联工件：[`ADR-0001`](../adr/0001-lockwire-link-session-seam.md) 记录 hard-to-reverse 架构选择；[`CONTEXT.md`](../../CONTEXT.md) 固定本设计使用的领域语言。

## Scope

- Task：记录 Lockwire 全工作区能力边界之后已经逐项接受的运行接缝、frame ownership、decorator、replay、backend、provider composition 与 evidence 裁决。
- Runtime stage：协议无关运行层；首个组合纵切以 MoonECAT `count_slaves` 为 provider 用例，不改变 EtherCAT 协议语义。
- Evidence class：本地架构文档、当前代码/公开 `.mbti`、package-boundary checker、`TASKS.md` 和用户逐项确认的 grilling 决定。
- Non-goals：本轮不实现 MoonBit interface、不迁移 Adapter、不删除旧 public API、不打开 NIC、不连接设备、不生成 live evidence。

## 1. Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
|---|---|---|---|---|
| Lockwire 能力边界调研 | `docs/research/lockwire-whole-workspace-capability-boundary.md` | 确认 Lockwire 只拥有“怎么跑”；发现 provider catalog 和 PROFINET fixture 两处反向知识债务 | Adopt | 本轮设计的所有权基线 |
| Medium interface | `lockwire/core/core.mbt`、`lockwire/core/pkg.generated.mbti` | 公开 `Medium` 和 `PointToPointMedium`；Medium 以 submit/lookahead 表达介质最小义务 | Partially adopt | 保留 Medium，但不把它当作协议侧统一运行接缝 |
| Bytes live transport | `lockwire/live_transport/live_transport.mbt` | 开放 backend kind/handle，send/receive 以 `Bytes` 为主 | Reject as final interface | 无法表达端到端 Frame ownership 和 copy path |
| Native FramePool | `lockwire/driver/native` | 已有 slot 生命周期和 native smoke，live session 仍有 Bytes/copied-slot 路径 | Adopt as evidence, not completion | 证明可实现 lease 底座，不证明端到端 zero-copy |
| Recording/Replay | `lockwire/trace/trace.mbt` | `Recording`、`Replay` 已存在，但不是统一 session decorator，也没有 strict duplex transcript contract | Partially adopt | 复用 trace 基础，重定义标准 Recording/Replay 语义 |
| FaultPlan | `lockwire/fault/fault.mbt` | seed 驱动 payload fault，尚未统一包装 Link Session | Partially adopt | fault mechanism 可复用，需进入命名阶段和有限资源契约 |
| MoonECAT provider seam | `fieldbus_core/moonecat_live_adapter` | `LockwireNic` 包装 Lockwire live transport 并实现 MoonECAT `hal.Nic` | Adopt | 已有在 Lockwire transport 之上实现协议 HAL 的 seam-translation Adapter 先例，适合作为首条组合纵切 |
| PROFINET provider seam | `fieldbus_core/profinet_live_adapter` | raw Ethernet/clock Adapter 接入 DCP，尚非 AR/RT IO 全栈 | Adopt with limit | 证明 seam 方向，不作为全协议闭环证据 |
| Engineering composition | `isoproject`、`isoproject_workbench_frontend` | 工程配置、provider slot、runtime profile、session/evidence/UI | Adopt | 工程授权和生命周期继续留在 IsoProject |
| Package boundary checker | `scripts/check-package-boundaries.ps1` | 当前扫描 107 个 package，Lockwire reverse dependency 为 0 | Adopt | 静态依赖守门；不等价于运行证据 |
| Live blockers | `TASKS.md` 的 `E5C3B2`、`E5V`、`D57V`、`D1V`、`D2V`、`R1V` | provider runner、真实 NIC/设备、SocketCAN/TAP/serial、reactor/ThreadX 证据未闭合 | Adopt | Architecture Closed 与 Evidence Closed 必须分级 |

## 2. Target Shape

```text
MoonECAT protocol core
        |
MoonECAT HAL interface
        ^
fieldbus_core provider Adapter
        |
Link Session[EthernetEnvelope]            single endpoint view
        |
Run Epoch                                immutable run scope
        |
named decorator pipeline                 Recording / Fault / RateLimit
        |
Sim Adapter | Replay Adapter | Live Adapter
        |
Medium World | transcript | OS/HAL backend
```

核心分解：

```text
Mechanism    Lockwire
Adapter      fieldbus_core provider package
Meaning      protocol/profile/isocontract/Concord
Project      IsoProject/workbench
Device       independent device-model package
```

## 3. Accepted Decision Ledger

### 3.1 Ownership and seam

| ID | Accepted decision | Consequence |
|---|---|---|
| D01 | Lockwire 生产 interface 不得出现协议或 provider 专名 | `lockwire/driver` 的 MoonECAT/PROFINET catalog 上移；PROFINET load fixture 上移；自动检查只对 test/evidence tooling 提供窄例外 |
| D02 | sim/real/replay/fault 使用统一协议侧 Link Session seam，不强迫真实 backend 实现 Medium | 协议核心不分叉；Medium 保留仿真介质职责 |
| D05 | 不以 `SegmentMedium` / `SwitchedFabricMedium` / `ArbitratedBusMedium` trait 齐全为完成标准 | 只有两个真实 Adapter 需要替换时才提取 family interface，避免浅模块 |
| D12 | 新建独立 `lockwire/link_session` 深模块，不扩张 `lockwire/core` | core 保持稳定；session ownership、deadline、decorator、truth point 集中 |
| D18 | MoonECAT/profinet protocol core 不直接依赖 Lockwire concrete backend | `fieldbus_core` Adapter 承担协议 HAL 与 Link Session 的 seam translation |
| D19 | provider harness 归 `fieldbus_core`；IsoProject 只做工程 orchestration | provider runner 可被 CLI/workbench 复用，工程层不重复协议命令 |
| D27 | 根 `lockwire` facade 只暴露稳定的协议无关主接口 | native、HAL、driver、manual smoke 和 fixture 通过显式子包导入 |
| D29 | 本次是 breaking refactor，最终不保留旧公共兼容层 | 可在开发分支短暂双轨，完成态必须删除或私有化旧 Bytes-first surface |

### 3.2 Frame-first lifecycle

| ID | Accepted decision | Consequence |
|---|---|---|
| D03 | Link Session 以 Frame Lease 为主，`Bytes` 不是最终主接口 | sim/wasm/native/embedded 共享 ownership contract |
| D15 | fault mutation 必须 copy-on-write | 已提交或已观测 frame 不可原地修改；input/output frame id 可追踪 |
| D25 | 删除 `zero_copy: Bool`，TX/RX 使用结构化 copy path | 区分 MaterializedBytes、PooledCopy、BorrowedBuffer、DeviceOwnedBuffer、DmaMappedBuffer 和 Recording copy |
| D30 | Frame Lease 是 opaque 状态化句柄 | submit/release 消费 lease；generation token/state table 防 double-submit/double-release；不暴露 slot/C pointer |

目标生命周期：

```text
TX: acquire -> writable lease -> submit -> backend-owned -> complete/reclaim
RX: backend-owned -> readable lease -> protocol read -> release
```

Close report 必须证明所有 lease 已回收；否则 epoch 不能完整关闭。

### 3.3 Truth points, Recording, Replay and fault

| ID | Accepted decision | Consequence |
|---|---|---|
| D04 | 使用固定命名 truth point，decorator 顺序显式进入 Run Epoch config 和 trace | 至少区分 ProtocolTx、WireTx、WireRx、ProtocolRx；不支持未命名任意叠装 |
| D08 | Fault 能力可装饰 Sim/Replay/Live，但 live 默认拒绝 | live fault 需要 `allow_live`、独立 fault 授权、allowlist、目标范围和 evidence 记录 |
| D44 | live I/O 与 live fault 使用两个独立授权，Live Fault Authorization 是一次性精确绑定的 typed grant | grant 绑定 epoch/run plan、exact endpoint、FaultPlanDigest、fault scope/limits、operator/source/time/nonce；Forensic Recording 是执行前提 |
| D09 | strict duplex replay 是标准语义，Rx-only replay 只作诊断 | Tx 必须匹配、Rx 按 transcript 注入、耗尽/额外/顺序/时间漂移 fail closed |
| D16 | Recording policy 分为 DigestOnly、Replayable、Forensic | DigestOnly 不可 Replay；Replayable 保存必要 payload；Forensic 保存全部命名阶段和 fault/backend 事实 |
| D17 | ExecutionDigest、TranscriptDigest、ConformanceReport 分工 | 同 backend 看确定性；strict Replay 看 transcript；跨 backend 看协议结果和时序包络 |
| D23 | delay/duplicate/reorder 使用显式有限 FaultBuffer | max frames/octets/hold time 写入配置；超限 RejectFault 或 ResourceExhausted |
| D28 | 实验阶段不兼容旧 trace/artifact | 不写 migration；旧证据不足工件不升级成 strict Replay |
| D35 | fault vocabulary 使用小型通用核心加链路家族扩展 | core fault 不含 SDO/DCP/CiA 402 等协议错误；capability negotiation 拒绝 unsupported fault |
| D49 | Family Fault 使用编译期开放词汇和 Session-scoped typed executor | core 执行通用 fault；family executor 由 composition root 注入并在 epoch 前冻结，禁止全局 mutable handler registry |
| D39 | `pcapng` 是唯一归档容器，Transcript Custom Block 与标准 packet block 联合构成 strict Replay 权威 | Transcript 保存运行语义，packet block 保存真实链路字节；引用缺失、重复或 digest 不一致均 fail closed，不再维护第二套 detached canonical sidecar |
| D40 | Recording 使用 Run Epoch 冻结的 Trace Budget，写入路径有界且不得静默丢失 | Replayable/Forensic 默认在溢出或 sink 失败时 abort epoch；显式 ContinueIncomplete 只供诊断并永久撤销 strict Replay/Evidence Closed 资格 |
| D41 | orderly drain 后的唯一末尾 Commit 是 Transcript Complete 的提交点 | drain 必须完成在途 frame、lease 回收和 chunk flush；abort、timeout、sink failure、crash 或缺少有效 Commit 都保持 Transcript Incomplete |

命名阶段：

```text
ProtocolTx -> Fault/Queue/Medium -> WireTx
WireRx     -> Fault/Queue        -> ProtocolRx
```

Recording payload 规则：

- 所有 policy 使用同一版本化 `pcapng` 容器与 Transcript schema，不按 policy 派生平行文件格式。
- DigestOnly：Custom Block 保存 metadata + payload digest，packet payload 可以省略，`replayable=false`。
- Replayable：Custom Block 保存完整双工 transcript，标准 packet block 保存指定 truth point 的真实 frame/chunk bytes。
- Forensic：在 Replayable 基线上保存所有命名阶段、fault lineage、backend detail、copy path、wake time、授权证据和完整 payload policy。
- Transcript event 通过稳定 event/interface reference 关联 packet block；缺失、重复、length/digest/引用不一致均使 strict Replay fail closed。
- logical sidecar 内嵌于 `pcapng` Custom Block；detached text/JSON 只允许作派生 inspection/export，不是 canonical replay authority。
- 发生 trace loss、payload exhaustion 或未完成 flush 后不得继续声称 transcript complete。
- 当前 `lockwire/trace/pcapng.mbt` 的 synthetic Ethernet golden-line EPB 是过渡实现；最终 Replayable/Forensic packet block 必须承载真实链路 payload。

Recording 资源规则：

- Run Epoch 开始前冻结 `TraceBudget(max_events, max_payload_octets, chunk_octets, max_pending_chunks)`，运行中不得隐式扩容。
- chunk 只按事件数和 octet 阈值确定性轮转，不用真实墙钟决定切分。
- Recording sink 使用有界非阻塞提交；不得让 frame 收发热路径无限等待持久化。
- Replayable/Forensic 遇到 budget exhaustion、queue saturation 或 sink failure 时默认标记 `TranscriptIncomplete` 并 abort epoch。
- 只有显式 `ContinueIncomplete` 诊断策略可继续运行；工件必须记录首次丢失 event、原因和累计丢失数量，且不得 strict Replay 或声称 Evidence Closed。
- DigestOnly 仅在 metadata 和 digest 事件仍完整时可继续；其摘要事件丢失时同样进入 `TranscriptIncomplete`。

Recording 终结规则：

- `drain(deadline)` 先停止新提交，再等待在途 frame 完成、所有 lease 回收以及 pending chunk flush；同一 typed deadline 不因内部重试而延长。
- 全部成功后追加唯一且位于容器末尾的 Commit Custom Block，记录最终 event/chunk sequence、event/payload count、TranscriptDigest、Recording Policy 和完整性状态。
- 只有 Commit 的位置、count 和 digest 全部校验通过，工件才是 `TranscriptComplete`；文件 sink 再将临时文件原子发布为正式工件。
- `abort(reason)` 只尽力追加 Abort Custom Block 和回收资源，不能写 Commit；已有内容仅可诊断。
- drain deadline exceeded、sink failure、process crash、缺失/重复/非末尾 terminal block 或 Commit 内容不一致，都保持 `TranscriptIncomplete`。
- 不支持 atomic rename 的 stream/embedded sink 以末尾 Commit block 为提交点；其前所有已输出 block 均视为未提交。
- strict Replay 只接受 `TranscriptComplete`，但完整 transcript 本身不证明协议 conformance 或 Evidence Closed。

Strict Replay 规则：

- 声明 `ProtocolView` 或 `WireView` 来源，禁止混用。
- Tx 比较 truth point、顺序、length、digest；payload 可用时逐字节比较。
- Rx 按录制逻辑时间/顺序注入。
- extra/missing/mismatch/unexhausted 都是失败。

Live fault authorization 规则：

- live I/O grant 只允许打开指定 backend/endpoint；它不能授权 `Fault(Live)`。
- `LiveFaultAuthorization` 绑定 authorization id、epoch/run-plan identity、backend、exact interface/endpoint、FaultPlanDigest、truth point、方向、目标和允许的 fault kind/limit。
- grant 同时记录 operator identity、authorization source、issued/expires time 和一次性 nonce；空值、不匹配、过期或重复使用均返回 `PermissionDenied`。
- capability negotiation 必须先证明 Adapter 支持授权中的全部 fault kind 和 limit；授权不能提升 Session Capability。
- live fault 只允许在 Forensic Recording sink ready 后执行；Recording 进入 `TranscriptIncomplete` 后停止后续注入并 abort epoch。
- authorization digest、申请 scope、实际 fault hit、拒绝项和未使用额度全部写入 transcript。
- IsoProject/provider composition 负责取得和构造 grant；Lockwire 只验证 typed grant 与执行 scope，不解析用户、工程或权限配置。
- 现有 `allow_live` 最终只保留为 live I/O 安全门，不能兼任 live fault authorization。

Family Fault extension 规则：

- 通用 fault 词汇保持 `Delay/Drop/Corrupt/Duplicate/Reorder`；`FaultKind` 使用 `extenum` 允许 family package 在编译期增加机制 fault。
- CAN、Serial、Fabric 等 family package 同时提供 typed `FamilyFaultExecutor[Envelope]`；composition root 构造并注入 concrete Session。
- executor 集合在 Run Epoch 开始前冻结并进入 capability/config digest；禁止 init-time mutable registry、字符串反射或运行中注册。
- core decorator 直接执行通用 fault，只把已经 negotiation 的 Family Fault 委派给对应 executor。
- `FaultCapabilitySet` 枚举 extension id/schema、truth points、参数范围和资源限制；未知/unsupported extension 在 epoch 启动前 fail closed。
- Partition/Heal 等跨 endpoint fault 仍由 Medium World/scenario orchestrator 执行，不进入单 Session executor。
- Family Fault 只能表达链路机制；SDO、DCP、WKC、CiA 402、设备寄存器或工程对象错误禁止进入扩展词汇。
- extension/executor identity、capability digest、命中、输出 lineage 和拒绝结果进入 transcript；strict Replay 不得跳过未知 extension。

### 3.4 Time, ordering and concurrency

| ID | Accepted decision | Consequence |
|---|---|---|
| D10 | 核心 interface 使用 poll/deadline，async 只作上层 Adapter | typed clock/domain 进入 deadline；sim/replay 推进虚拟时间；live 交给 Reactor；embedded 不被迫引入 async runtime |
| D20 | Session 可长期存在，每次执行进入不可变 Run Epoch | backend/interface/pool 属于 Session；seed/decorator/fault/Recording/resource policy 在 epoch 开始时冻结 |
| D21 | 一个 Session 同时只有一个 active Run Epoch | cyclic/mailbox/diagnostics 是同一 epoch 内的并发任务；新配置必须先结束旧 epoch |
| D22 | Run Epoch 是运行作用域，不是业务调度器 | Reactor/Scenario 推进任务；协议 runtime 决定 PDO/mailbox/ESM；IsoProject 编译 run plan |
| D26 | 关闭分为 `drain(deadline)` 和 `abort(reason)` | drain 完整收尾；abort 记录未完成事件并禁止 transcript-complete 声明 |
| D31 | 正式 submit 携带显式因果与排序上下文 | epoch/task/channel/logical time/local sequence/parent event 固定程序序、FIFO 和合法线性化 |
| D32 | 每个 Link Session 只有一个 receive pump | provider/protocol runtime 负责 demux/correlation；多个任务不能直接竞争 `poll_rx` |
| D37 | `poll_rx` 核心 interface 只接受绝对 typed deadline | deadline 绑定 clock domain/instant；相对 Duration 先通过 Run Epoch Clock 转换；禁止裸 `timeout_ms` 和跨 domain 比较 |
| D38 | 协议拥有 timeout policy，provider Adapter 只做一次性 absolute deadline 转换 | 每次 HAL 调用入口以 Run Epoch Clock 计算一次 `now + relative_duration`；retry 不续期，总预算由协议传入 remaining duration |

Operation context 最小事实：

```text
epoch_id
task_id
channel_id
logical_time
local_sequence
parent_event_id
```

Live 记录实际提交/发送顺序，但不能用 OS 竞争顺序覆盖逻辑顺序。

Deadline 语义：

- `Deadline` 至少携带 clock domain 和 absolute instant；
- Sim 精确推进到 deadline，Replay 拒绝越过 deadline 的录制输入；
- Live 分别记录 requested deadline 与 observed wake time；
- relative timeout 只能作为调用侧 convenience，经当前 Run Epoch Clock 转换后进入核心 interface。
- MoonECAT 等独立协议 HAL 可以继续表达 relative duration；`fieldbus_core` Adapter 负责转换并记录原始 duration、absolute deadline 和 observed wake time；
- conversion overflow、负 duration 或 clock domain 不匹配时 fail closed；Adapter 不替协议隐式重置重试预算。

### 3.5 Backend, capability and evidence

| ID | Accepted decision | Consequence |
|---|---|---|
| D07 | 完成状态分为 Architecture Closed 与 Evidence Closed | 无硬件时可闭合接口和自动测试，但不能声明 real；真实 NIC/设备/pcap/oracle 后才 Evidence Closed |
| D11 | 编译期确定可用 backend 集合，运行期选择实例和装饰器 | wasm 不带 C FFI；embedded 不带 sim/workbench；不可用 backend fail closed |
| D13 | Session error 使用稳定协议无关分类，原始 backend detail 只用于取证 | 协议逻辑不匹配 Windows/Linux/ThreadX code；WKC/SDO/DCP 错误留在协议层 |
| D14 | Lockwire 不解析工程/provider 配置，只消费已验证、已构造的依赖 | IsoProject/provider composition 负责 backend/interface/权限/evidence policy |
| D24 | Run Epoch 启动前进行 capability negotiation | requirements 不满足时禁止自动降级；declared、observed、verified evidence 分层 |
| D42 | Session Capability、Capability Requirement、Capability Evidence 和 Run Authorization 是四个独立模型 | capability 只描述机制/限制；requirements 参与纯 negotiation；evidence 不改变能力；authorization 不证明能力或验证状态 |
| D43 | capability schema 使用版本化、封闭、强类型模型，未知运行语义 fail closed | 禁止开放 string/Any bag 和隐式默认；NegotiatedCapabilities digest 冻结进入 Run Epoch、Transcript Commit 和 strict Replay |
| D45 | 调用者迁移完成后删除旧 `lockwire/live_transport`，不保留内部或公共兼容层 | concrete Link Session Adapter 吸收有效实现；composition root 显式构造并注入，core 不建全局 backend registry |

目标构建能力集合：

```text
desktop native  Sim | Replay | Npcap | AF_PACKET
wasm            Sim | Replay
ThreadX         STM32 LinkPort
```

旧 live transport 迁移规则：

- `lockwire/live_transport` 的 `LiveTransport`、`LiveTransportKind`、`LiveTransportOpen`、Bytes send/receive、relative timeout 和全局 handler registration 全部删除。
- Npcap、AF_PACKET/raw socket 与 STM32 的有效实现分别迁入 concrete Link Session Adapter；底层 C stub、OS/HAL 和 driver engine 继续由原平台 owner 持有。
- concrete backend package 只由 IsoProject/provider runner composition root 显式 import、构造和注入；`lockwire/link_session` core 不维护全局 registry。
- `fieldbus_core` provider Adapter 只依赖 Link Session interface，不选择 backend kind，也不直接 import Npcap/raw socket/STM32 implementation。
- backend id 到构造器的映射属于 composition root；最终不保留 deprecated alias、Bytes bridge 或旧 artifact migration。

稳定错误分类基线：

```text
Closed
DeadlineExceeded
ReplayExhausted
TranscriptMismatch
PermissionDenied
Unsupported
ResourceExhausted
BackendFailure
```

backend detail 携带 operation、truth point、backend id、raw code、detail、retryability 和 trace event id，但 detail 不进入 portable digest 或控制流。

Session Capability 分组基线：

```text
LinkLimits             family, frame/chunk octets, lease/in-flight limits, alignment
TimingCapabilities     clock domain/kind, resolution, monotonicity, typed deadline
TruthPointSet          可观测命名阶段
RecordingPolicySet     DigestOnly | Replayable | Forensic
FaultCapabilitySet     通用 fault + family extension
CopyPathSet            Materialized | PooledCopy | Borrowed | DeviceOwned | DmaMapped
DeterminismCapabilities seed/replay/order guarantees
```

能力协商规则：

- `SessionCapabilities` 是 Adapter 构造后不可变的机制/限制声明，不含 provider operation、协议状态或工程对象。
- `CapabilityRequirements` 使用 minimum、required set 和 allowed set 表达 run plan 约束，不镜像成一组 `supports_xxx: Bool`。
- `negotiate(capabilities, requirements)` 是无 I/O 的纯函数，只返回冻结的 `NegotiatedCapabilities` 或结构化 mismatch，禁止自动降级。
- `CapabilityEvidence` 独立记录 declared、observed、verified 及 provenance；证据不足不能把机制能力改成 false，也不能把未验证能力升级为已验证。
- `RunAuthorization` 独立控制 live I/O、live fault 和 manual action；授权不进入 capability set，也不能替代 evidence。
- 当前 `lockwire/driver` 的 `supports_scan`、`supports_cyclic_io` 等 provider descriptor 不复用为 Link Session 正式 capability contract。

Capability schema/evolution 规则：

- 公共 schema 使用固定 `schema_id + version` 和 typed capability groups，禁止 `Map[String, Any]`、任意字符串键和缺字段时的隐式默认。
- Ethernet、CAN、Serial 差异进入 typed family capability；新增 family 或改变运行语义必须显式修改类型并升级 schema version。
- `FaultKind` 等编译期开放词汇可以使用 `extenum`，但当前构建产物中的已支持集合必须完全可枚举并进入 capability digest。
- negotiation 遇到未知 schema、未知 required capability 或不能解释的 limit 时返回 `Unsupported`，禁止忽略后继续。
- `NegotiatedCapabilities` 计算稳定 digest，并冻结进入 Run Epoch config、Transcript Commit 和 strict Replay 校验。
- inspection 工具可以跳过不影响运行语义的未知展示块；strict Replay 不能跳过任何参与运行语义或 digest 的 capability。
- 实验阶段发生 schema 变化时直接升级版本，不实现旧 capability schema migration/compatibility Adapter。

### 3.6 Link family behavior

| ID | Accepted decision | Consequence |
|---|---|---|
| D33 | Link Session 按链路家族类型化 envelope，不把 Ethernet/CAN/serial 压成 Bytes | `LinkSession[EthernetEnvelope]`、`LinkSession[CanEnvelope]`、`LinkSession[SerialChunk]` 共享运行语义但保留各链路家族和 envelope 差异 |
| D34 | Lockwire 拥有通用 FramingDiscipline，协议/provider 提供参数和含义 | silence-gap、fixed-length、length-prefix、delimiter 是机制；Modbus function/寄存器不下沉 |
| D36 | Link Session 是单 endpoint/port 视图，Medium World 是多 endpoint 世界 | world 负责传播/交换/仲裁/拓扑；Partition/Heal 由 world/scenario fault orchestrator 负责 |
| D48 | FramingDiscipline 是 byte-stream Link Session 上的有状态 Lockwire Adapter，不是协议 callback 或 core method | 封闭 typed spec + timestamped chunks + typed time advance 产生 Frame Lease；datagram family 绕过，有限 buffer 和 lineage 进入 transcript |

允许进入 link envelope 的事实：

- Ethernet：MAC、EtherType、VLAN 等链路事实；
- CAN：arbitration id、IDE/RTR/FD、DLC；
- Serial：方向、byte count、idle gap/timestamp。

不允许进入的语义：

- EtherCAT WKC/ESM/PDO/SDO；
- CANopen NMT/PDO/SDO/OD；
- PROFINET DCP/RPC/AR；
- Modbus function/register；
- Object Contract、Concord role 或 IsoProject device。

Framing Discipline 最小形状：

```text
FramingSpec =
  FixedOctets(octets)
  | LengthField(offset, width, endian, adjustment, max_frame_octets)
  | Delimiter(bytes, include_delimiter, max_frame_octets)
  | SilenceGap(min_idle, max_frame_octets)
```

- Framer 只装饰 `LinkSession[SerialChunk]` 等 byte-stream session；Ethernet/CAN 等原生 datagram/frame envelope 不经过该 Adapter。
- provider 构造并冻结 `FramingSpec`；Lockwire 只执行定界、缓冲、typed time advance 和 Frame Lease lineage。
- 输入是带 direction、clock domain、start/end instant 的 `SerialChunk`；silence-gap 只依据 Run Epoch Clock 的 `advance_to(instant)` 判定。
- 单次输入可以输出零个或多个 Frame Lease，并为 chunk-to-frame 关系和 frame boundary 生成 transcript event。
- max buffered octets/frame count 属于 Run Epoch resource budget；overflow、非法 length、delimiter 永不出现或 close 时残帧返回结构化错误，禁止静默截断。
- 禁止任意 callback；checksum、function/message type、寄存器和协议重同步策略继续由 protocol/provider 拥有。
- framing config digest、chunk、time advance、boundary 和输出 lineage 参与 strict Replay。

### 3.7 First composition vertical slice

| ID | Accepted decision | Consequence |
|---|---|---|
| D06 | 首条 tracer bullet 是 MoonECAT `count_slaves` 组合纵切 | 不重写 EtherCAT；同一协议函数通过 provider Adapter 替换 session 组合 |
| D46 | 首条 runner 只直接调用 `protocol.count_slaves`，不扩展到完整 `runtime.scan` | 输入是已构造 Link Session + relative timeout；Sim 固定一个 provider-owned 虚拟从站，Replay 严格耗尽，Fault(Sim) 丢 Rx，Live 保持 gated/unverified |
| D47 | `count_slaves` external oracle 按 Architecture Closed 与 Evidence Closed 分层 | offline Sim pcap 必须由 native tshark/Wireshark 独立解码；live closure 必须解码同一 live epoch 的实际 pcap，并与 runner result 对照 |

组合目标：

```text
MoonECAT count_slaves
  -> MoonECAT HAL interface
  -> fieldbus_core Adapter
  -> Link Session
  -> Sim | Replay | Fault(Sim) | Recording(Fault(Live))
```

首条纵切固定形状：

- runner 接收已构造的 `LinkSession[EthernetEnvelope]` 和 relative timeout，不打开 backend、不解析 interface，也不选择 concrete Adapter。
- `fieldbus_core` 的 `LinkSessionNic` 在该 Session 上实现 MoonECAT `hal.Nic`，只翻译 Frame Lease/Bytes、一次性 absolute deadline 和稳定 SessionError/EcError。
- runner 唯一调用现有 `MoonECAT/protocol/discovery.mbt` 的 `protocol.count_slaves(adapter, timeout)`；不得复制 BRD、register `0x0000` 或 WKC 解释。
- Sim fixture 由 provider 层构造一个虚拟 EtherCAT 从站并期待 `slave_count=1`；Lockwire Sim/Medium 只传播帧、推进时间和排序，不解释 EtherCAT。
- Replay transcript 来自同一次成功 Sim Recording，必须逐字节匹配 Tx/Rx、保持相同结果并完全耗尽。
- Fault(Sim) 最小负例固定丢弃响应，期望由同一协议函数返回 MoonECAT `RecvTimeout`。
- Live 使用同一 runner；Architecture Closed 只要求 concrete Adapter/gate 可构建并输出 `live-unverified`，不能用它声称真实设备结果。
- `runtime.scan`、SII、拓扑、地址分配和状态迁移不进入首条纵切。

External oracle 分层：

- 现有 MoonECAT `recorded_count_slaves_oracle()` 使用同一 protocol codec/mock，只是内部回归 oracle，不构成独立 External Oracle。
- Architecture Closed 必须让 Sim Recording 的 `pcapng` packet block 承载实际 EtherCAT frame bytes，并在 native conformance gate 中由 tshark/Wireshark 独立确认 Tx BRD、register `0x0000`、Rx WKC `1` 和 runner `slave_count=1` 一致。
- wasm/embedded portable tests 不依赖外部工具；但 Architecture Closed 的归档证据必须包含至少一次可复跑 native external-oracle PASS。
- strict Replay 的运行权威仍是 canonical Transcript；External Oracle 只消费工件，不参与 runtime 控制流。
- Evidence Closed 必须解码同一 live Run Epoch 产生的实际 packet block/pcap，并证明外部 WKC 与同次 runner 返回值一致。
- Sim pcap、旧 fixture、container-only parse 或 synthetic Ethernet event frame 均不能替代 live evidence。
- oracle 工件记录工具版本、命令、字段输出、pcap digest、TranscriptDigest 和 epoch identity。

Architecture Closed 验收：

- `count_slaves` 协议实现只有一份；
- Sim/Replay/Fault 使用同一 provider runner；
- Replay 为 strict duplex 且 transcript 完整耗尽；
- Sim pcap 的实际 EtherCAT frame 通过 native tshark/Wireshark 解码并与 runner result 一致；
- Frame Lease、operation context、truth point、decorator config digest 和有限资源不变量通过；
- Live Adapter 和 gated runner 可构建，但结果明确 `live-unverified`；
- MoonECAT 不直接 import Lockwire concrete backend；
- Lockwire 不新增 EtherCAT/provider 专名。

Evidence Closed 验收：

- 明确真实 interface、设备、权限和 operator authorization；
- 实际 TX/RX、WKC/count result、pcap/trace artifact 可归档；
- 同一 live epoch 的外部 decode/oracle 与 protocol result 对照；
- copy path、clock/timing、drain/abort 和 trace completeness 有真实证据；
- 不用 offline/descriptor/manual entry 替代设备互操作。

## 4. Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
|---|---|---|---|
| 协议侧运行替换 | `lockwire/link_session` deep module | Frame-first acquire/submit/poll/drain/abort + typed context | sim/live/replay/fault 共用，小 interface 隐藏 backend 差异 |
| Frame ownership | opaque stateful Frame Lease | writable TX、read-only RX、消费式 submit/release | 与已有 FramePool 生命周期一致，能审计 copy path |
| 运行作用域 | immutable Run Epoch | begin with frozen policies, one active per Session | 把配置、trace、fault、resource 和 evidence 对齐到一次运行 |
| 装饰器真值 | named truth-point pipeline | explicit stage/order/config digest | 避免 wrapper 顺序产生未命名语义 |
| Replay | strict duplex transcript Adapter | validate Tx, schedule Rx, require exhaustion | 防止只喂 RX 的假回放成功 |
| Provider composition | `fieldbus_core/*_master_harness` | typed provider command/result/evidence | 同时理解协议 HAL 和 Lockwire seam，保持两边独立 |
| Engineering lifecycle | IsoProject orchestration | config, authorization, session/epoch/artifact history | 沿用当前工程 owner，不把配置中心塞入 Lockwire |
| 多节点模拟 | Medium World + endpoint Session Adapter | world creates endpoint views | 保留介质家族语义和相关拓扑故障 |

## 5. Implementation Order

本节是依赖顺序，不代表任务已进入实现。

1. 增加生产词汇守门，迁出 provider catalog 和 PROFINET fixture。
2. 建立 `lockwire/link_session` 的 Frame Lease、typed envelope、deadline/error、Run Epoch 和 capability contract。
3. 建立命名 truth point、Recording policy、strict transcript 和 fault copy-on-write/resource contract。
4. 实现 Sim/Replay/Fault Adapter 与自动化 Architecture Closed 基础测试。
5. 在 `fieldbus_core` 实现 MoonECAT HAL ↔ Link Session Adapter 和 `count_slaves` provider runner。
6. 接入 native live Adapter/gated runner，先保持 `live-unverified`。
7. 迁移全部调用者并删除 `lockwire/live_transport` 及旧 Bytes-first/global-handler surface，收缩根 facade。
8. 在真实设备窗口执行 Evidence Closed 验收。

每一步单独研究、实现、审计、验证和 `TASKS.md` 回填；不能用后一步 blocker 阻止前一步的纯软件闭合，也不能提前宣称后一步完成。

## 6. Risks And Open Questions

- `LinkSession[Envelope]`、Frame Lease 和 consuming transition 的具体 MoonBit 表达仍需 prototype；当前只固定语义，不固定语法。
- typed Deadline 已固定为绑定 clock domain/absolute instant 的核心输入；现有 MoonECAT HAL relative timeout 在 provider Adapter 调用入口一次性转换，总重试预算仍由协议拥有。
- Replayable/Forensic 的 trace 分支已闭合：使用单一版本化 `pcapng` 容器、有界 Trace Budget、Transcript/packet block 联合权威，以及 orderly drain 后唯一末尾 Commit 的完整性提交点。
- capability shape 分支已闭合：Capability/Requirement/Evidence/Authorization 职责分离，schema 版本化、封闭、强类型，NegotiatedCapabilities digest 冻结进入 epoch 和 replay。
- live fault authorization 分支已闭合：live I/O/fault 双授权、一次性 exact binding、allowlist/limit、Forensic gate 和 transcript evidence 均已固定。
- `count_slaves` 首条纵切分支已闭合：直接函数入口、单从站 provider fixture、strict Replay、drop-Rx fault、gated live，以及 offline/live External Oracle 分层和最低证据均已固定。
- 旧 live transport 分支已闭合：`lockwire/live_transport` 在调用者迁移后删除，有效平台实现进入 concrete Link Session Adapter，不保留兼容层或全局 registry。
- FramingDiscipline 与 Family Fault 分支均已闭合：byte-stream framing 使用封闭 typed stateful Adapter；family fault 使用编译期开放词汇和 Session-scoped typed executor。

## 7. Implementation Targets

- `lockwire/link_session/`：未来统一 interface 和不变量；本轮不创建。
- `fieldbus_core/moonecat_*_adapter/`：未来 provider Adapter；本轮不修改。
- `fieldbus_core/moonecat_master_harness/`：未来 `count_slaves` provider runner；本轮不修改。
- `lockwire/live_transport/`：未来调用者迁移后删除；`lockwire/Lockwire.mbt`：未来移除旧 re-export 并收缩根 facade；本轮不修改。
- `scripts/check-package-boundaries.ps1` 或新的 production-vocabulary checker：未来守门；本轮不修改。

## 8. Sources

- `docs/research/lockwire-whole-workspace-capability-boundary.md`，访问于 2026-07-28：全工作区能力、owner、seam 和边界债务基线。
- `docs/lockwire-plan.md`，访问于 2026-07-28：协议无关、Frame 生命周期、Medium 家族、decorator、backend 裁剪目标。
- `docs/Isochronon-architecture.md`，访问于 2026-07-28：整体分层、设备模型、Object/Protocol Contract 和 provider admission 约束。
- `lockwire/core/pkg.generated.mbti`、`lockwire/live_transport/live_transport.mbt`、`lockwire/trace/trace.mbt`、`lockwire/fault/fault.mbt`，访问于 2026-07-28：当前 public/runtime surface。
- `fieldbus_core/moonecat_live_adapter`、`fieldbus_core/profinet_live_adapter`，访问于 2026-07-28：现有 provider Adapter precedent。
- `TASKS.md`，访问于 2026-07-28：当前 Architecture/Evidence blocker 和 backlog 状态。
- 用户在 2026-07-27 至 2026-07-28 的 `grill-me` / `grill-with-docs` 逐项确认：D01-D49 accepted decisions。
