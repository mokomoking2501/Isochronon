# B5 Lockwire Link Session Contract Prototype Research

## 范围

- Task：`B5-LOCKWIRE-LINK-SESSION-CONTRACT-PROTOTYPE`
- Runtime stage：协议无关 Link Session seam 的 breaking contract prototype
- Evidence class：accepted ADR/decision ledger、当前 MoonBit public interface、FramePool lifecycle、native/wasm contract tests、generated `.mbti`
- Non-goals：不实现 Sim/Replay/Recording/Fault decorator，不迁移或删除 `live_transport`，不选择 concrete backend，不打开 NIC/设备，不生成 live evidence

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| Accepted seam | `docs/adr/0001-lockwire-link-session-seam.md` | 单 endpoint、Frame-first、typed deadline、Run Epoch、显式 decorator config、无全局 registry | Adopt | B5 的直接 contract authority |
| Decision ledger | `docs/research/lockwire-link-session-design-decisions.md` D02-D05、D10-D15、D20-D22、D24-D26、D29-D33、D37-D38、D42-D43 | 固定 opaque lease、one-active-epoch、single receive pump、operation context、capability 四层模型和 close contract | Adopt | B5 只 prototype 这些已接受语义，不提前实现 B6 trace/fault |
| Core frame | `lockwire/core/core.mbt` | `Frame`/`FrameState` 是公开 value transition，payload 和 state 均可见 | Reject for new seam | 无法阻止复制句柄后的 double-submit/double-release，也暴露 payload owner state |
| Native FramePool | `lockwire/driver/native/native.mbt` | C pool 有 acquire/write/state/release 和 slot ref，已有生命周期证据 | Adopt as implementation precedent only | B5 lease 复用 generation/state-table 思路，但不能公开 native slot/C pointer 或绑定 FFI |
| Typed clock | `lockwire/clock/clock.mbt` | `Instant[D]` 同时携带 phantom domain type 与 runtime `DomainId` | Adopt | `Deadline[D]` 可复用编译期类型，并在 epoch 入口继续检查 runtime domain identity |
| Old live transport | `lockwire/live_transport` | Bytes-first、relative timeout、global handler registry | Reject | B5 不兼容该 surface；B8 在 concrete Adapter 迁移后删除 |
| Native link-session descriptors | `lockwire/driver/native/link_session.mbt` | provider/runtime descriptor 和 smoke 类型使用 LinkSession 名称，但不是统一 lifecycle seam | Reject as contract owner | 继续作为 B8 迁移来源；B5 新模块不 import native |

## Abstraction And Interface Proposal

依据 `codebase-design` 的 deep module/seam discipline，外部 interface 只暴露一次运行真正需要的生命周期操作；generation table、lease record、sequence cursor、Rx queue、capability canonicalization 和资源回收均留在 implementation 内。

| Concern | Proposed module/interface | Observable contract | Hidden implementation |
| --- | --- | --- | --- |
| Session seam | `LinkSession[Envelope, Domain]` | `begin_epoch`、TX acquire/write/submit/complete、single-pump RX poll/read/release、`drain`/`abort` | active epoch、lease table、queue、cursor、generation |
| Typed envelope | sealed `LinkEnvelope` + Lockwire-owned Ethernet/CAN/Serial link-fact types | caller 不能以自定义 Bytes wrapper 绕过 family constructor，也不能把不同 envelope family 混入同一 Session | payload storage 与 Adapter translation |
| Frame ownership | opaque `FrameLease[Envelope]`、`SubmittedFrame[Envelope]` | submit/release/complete 是消费式状态转换；复制旧 handle 会被 generation/state table 拒绝 | lease id、generation、slot record |
| Time | `Deadline[D]` wrapping absolute `Instant[D]` | 只接受 absolute deadline；负 duration、overflow、runtime domain mismatch fail closed | clock arithmetic guard |
| Ordering | typed `OperationContext` | epoch/task/channel/logical time/local sequence/parent event 全部显式；同 task/channel sequence 必须递增且 logical time 不回退，parent 必须来自同一 active epoch/generation 且不晚于 child | sequence cursor |
| Epoch | opaque `RunEpoch[D]` + immutable `RunEpochConfig[D]` | 同一 Session 一次只有一个 active epoch；seed/decorator order/typed FaultPlanBinding/Recording/resource/config/negotiated digest 冻结 | active state and generation |
| Capability | `SessionCapabilities`、`CapabilityRequirements`、`CapabilityEvidence`、`RunAuthorization` 四个独立类型 | pure negotiation、unknown schema/semantic fail closed、无自动降级；evidence/auth 不提升 capability | canonical set comparison/digest |
| Close | `CloseReport` | drain 仅在 queued/in-flight/leased resource 全部回收时成功；abort 强制回收并报告 reason、close 前后计数和未完成 event ids，且不声明 transcript complete | reclaim loop and counters |

## Interface Depth And Rejected Shapes

- 不把 `LeaseRecord`、pool slot、generation token、Rx queue 或 backend callback 暴露给 caller；否则接口会与 implementation 同样复杂。
- 不在 B5 引入 concrete Adapter trait/registry。B6 将提供至少 Sim/Replay/Fault 多个真实 Adapter 后再固定内部 port；当前 prototype 先证明统一 lifecycle seam。
- 不让 `RunAuthorization` 或 `CapabilityEvidence` 进入 `negotiate` 参数；两者不能改变机制能力。
- 不用 `supports_xxx : Bool` bag、`Map[String, Any]` 或字符串 extension；schema、family、truth point、recording/copy path 和 determinism 都是封闭 typed vocabulary。
- 不把 `Bytes` 作为 Session 主接口；sealed `LinkEnvelope` 只由本包 Ethernet/CAN/Serial concrete type 实现，Bytes 只存在于 typed link envelope payload 内。
- 不在 root `mokomoking2501/lockwire` facade re-export 本实验接口，避免绕过 B4 的稳定 facade allowlist；caller 显式 import `mokomoking2501/lockwire/link_session`。

## 风险与未决问题

- MoonBit 当前没有 affine/linear type；B5 以 opaque copyable handle + epoch/lease generation state table 在运行时拒绝重复消费，并用负例证明。真正编译期 consuming type 若未来语言支持可另行升级。
- B5 的 in-memory Rx staging 只用于 contract prototype 和后续 Adapter 接入点，不代表 Sim/Replay/live backend 已实现。
- `drain` prototype 不驱动 Reactor；存在 pending/in-flight/leased resource 时返回 typed deadline failure，caller 先完成/释放或选择 abort。B6 Adapter 才负责实际推进和 flush。
- capability digest 是 schema v1 的稳定 canonical digest，用于 epoch 冻结；B6 必须把同一 digest 写入 Commit/replay，不另造输入。
- B5 只冻结 typed `FaultPlanBinding`（`FaultPlanDigest` + required mechanism set），并要求 mechanism 已显式进入 requirements/negotiation；不定义 FaultPlan 内容或 executor，plan schema、generic/family executor 与 live grant 仍由 B6 实现。
- single receive pump 的 `poll_rx` 继续校验 consumer `TaskId`，拒绝其他 task 复用复制的 pump handle；opaque handle 的同 task 顺序调用由 single-thread deterministic core 串行化。
- 当前任务不删除 `lockwire/core.Frame` 或 native FramePool surface；旧调用者迁移和删除属于 B8。

## Implementation Targets

- `lockwire/link_session/types.mbt`：typed ids、envelope、deadline、operation context、copy path、stable error。
- `lockwire/link_session/capability.mbt`：四层模型、pure negotiation、canonical digest、unknown fail-closed。
- `lockwire/link_session/session.mbt`：opaque lease/pump/epoch、one-active-epoch、ordering、resource reclaim、drain/abort。
- `lockwire/link_session/*_test.mbt`：native/wasm portable lifecycle、negative transition、capability separation 和 deadline tests。
- `lockwire/link_session/moon.pkg`、`lockwire/README.mbt.md`、generated `.mbti`、`TASKS.md`：package/interface evidence 与闭环回填。

## Sources

- `TASKS.md`, accessed 2026-07-28：B5 scope、dependencies 和 acceptance。
- `docs/adr/0001-lockwire-link-session-seam.md`, accessed 2026-07-28：accepted seam 和 breaking consequences。
- `docs/research/lockwire-link-session-design-decisions.md`, accessed 2026-07-28：D02-D05、D10-D15、D20-D22、D24-D26、D29-D33、D37-D38、D42-D43。
- `lockwire/core/core.mbt`, accessed 2026-07-28：现有公开 Frame value lifecycle。
- `lockwire/clock/clock.mbt`, accessed 2026-07-28：typed `Instant[D]` / runtime `DomainId`。
- `lockwire/driver/native/native.mbt`, accessed 2026-07-28：FramePool state/release precedent。
- `lockwire/live_transport/live_transport.mbt`, accessed 2026-07-28：待 B8 删除的 Bytes/global-handler source。
