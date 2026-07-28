# B6 Lockwire Link Session trace/fault/adapters 研究笔记

## 任务与边界

- 任务：在 B5 `mokomoking2501/lockwire/link_session` contract 之上实现离线 Sim/Replay、Recording/Fault 组合，固定 truth point、strict duplex transcript、pcapng 联合权威、Trace Budget、Commit/Abort、通用 fault 与 family executor seam。
- 依据：`TASKS.md` `B6-LOCKWIRE-LINK-SESSION-TRACE-FAULT-ADAPTERS`；`docs/research/lockwire-link-session-design-decisions.md` D04、D08-D09、D15-D17、D23、D28、D35、D39-D41、D44、D49；`docs/adr/0001-lockwire-link-session-seam.md`。
- 运行边界：自动验证只执行内存 Sim/Replay、文件格式 round trip 和本机离线 TShark parse；不打开 NIC，不调用 Npcap/raw socket，不构造 live I/O evidence，不关闭 Architecture Closed 或 Evidence Closed。

## 现有实现调研

| 来源 | 当前事实 | 处理 |
| --- | --- | --- |
| `lockwire/link_session` | B5 已固定 opaque lease/epoch、typed deadline、one-active-epoch、single receive pump、capability negotiation、decorator order、FaultPlanBinding 和 close report；尚无 trace、Commit、Replay 或 concrete adapter。 | 直接作为唯一运行 contract；B6 不另造 Bytes-first session facade。 |
| `lockwire/trace/trace.mbt` | `TraceLog`/`Recording`/`Replay` 面向旧 `core.TxEvent/RxEvent`，只有 event metadata/digest，没有 strict duplex truth-point/payload authority。 | 保留给既有观察/fixture consumer；新增 Session transcript schema，不把旧 `Replay` 宣称为 strict replay。 |
| `lockwire/trace/artifact.mbt` | `TraceArtifact` 的 canonical 内容是 `isotrace-text-v1` detached text + sidecar。 | D28/D39 下不兼容；strict replay reader 明确拒绝 legacy artifact schema。 |
| `lockwire/trace/pcapng.mbt` | pcapng 已有 SHB/IDB/EPB/Custom Block 最小 writer/parser，但 EPB payload 是 event golden-line 合成 Ethernet frame，reader 只信 Custom Block text，不交叉核验 packet bytes。 | 复用 block 编解码形状；新增 Session pcapng writer/parser，EPB 写真实 envelope bytes，Custom Block 引用 packet，缺失/重复/length/digest 不一致 fail closed。 |
| `lockwire/fault/fault.mbt` | 通用 `Delay/Drop/Corrupt/Duplicate/Reorder` 和 deterministic schedule 已有；输出为无界 `Array[Bytes]`，没有 FaultBuffer、copy-on-write lineage、truth point、capability/executor 或 live authorization。 | 保留旧 campaign fixture；新增 session-scoped bounded fault engine，并把 family seam 与运行期 mutable global registry 隔离。 |
| `lockwire/scenario` / `lockwire/sim` | 已有确定性事件与 Medium 模型，但不是 B5 LinkSession adapter。 | B6 只做协议无关内存 backend；B7 再接入首条 provider protocol vertical slice。 |

## 设计收口

### Canonical transcript

- 新 schema 使用单一 `pcapng` 容器；Session event、chunk、terminal Commit/Abort 放 Lockwire Custom Block，真实 link payload 放标准 packet block。
- 每个有 payload 的 transcript event 只能引用一个 packet block；packet reference、truth point、方向、长度和 digest 全部交叉校验。
- `DigestOnly` 可以没有 packet block且永久 `replayable=false`；`Replayable` 保存选定 Protocol/Wire view 的完整双工 payload；B6 `Forensic` 保存四个命名 truth point 与 packet payload reference。实际 provider fault lineage、live authorization/额度事实、provider backend detail、结构化 copy path、requested deadline/observed wake 都需要首个 concrete provider Adapter 才能形成不可伪造的真实来源，明确留给 B7，不在 B6 冒充闭环。
- strict replay 只接受 schema/version 已知、唯一末尾 Commit、自洽 count/digest、`TranscriptComplete`、指定 view 与 NegotiatedCapabilities digest 精确匹配的 artifact。
- 旧 `TraceArtifact`/`isotrace-text-v1` 不提供 migration，也不能进入 strict replay。

### Budget、sink 与终结

- `TraceBudget` 冻结 `max_events`、`max_payload_octets`、`chunk_event_count`、`chunk_octets`、`max_pending_chunks`。
- 事件数和 octet 阈值确定性封 chunk；record 热路径只做有界 enqueue，不用 wall clock。
- Replayable/Forensic 的 budget、pending queue 或 sink 失败默认进入 `AbortRequired`；`ContinueIncomplete` 只记录首次 loss/counter 并永久撤销 Commit、strict replay 和 Evidence Closed 资格。
- 只有 `LinkSession::drain` 产生的 opaque `DrainCompletion` 才能让 recorder flush 并写唯一末尾 Commit；raw Commit 不公开，`CloseReport` 不可构造；abort、deadline、sink failure、重复/非末尾 terminal 都保持 incomplete。

### Adapter composition

- `SimAdapter`、`ReplayAdapter` 是 backend；`RecordingAdapter`、`FaultAdapter` 是显式外层 decorator。
- 构造时把实际 adapter 形状与 B5 `DecoratorPipeline` 精确比较；不支持任意未命名 stage，也不靠全局 handler registry。
- `EnvelopeCodec[E]` 是 session-scoped typed seam：B6 内置 Ethernet/CAN/Serial codec，用于真实 packet bytes、copy-on-write fault 和 replay decode；公共入口仍以 `E : LinkEnvelope` 为 frame 主体。
- Replay 显式选择 `ProtocolView` 或 `WireView`；Tx 按 truth point/顺序/time/length/digest/bytes 比较，Rx 只按 transcript 时间注入，extra/missing/mismatch/unexhausted 全部 fail closed。

### Fault 与 live authorization

- 通用 core fault 仍是 Delay/Drop/Corrupt/Duplicate/Reorder；delay/duplicate/reorder 使用冻结的 `FaultBufferBudget(max_frames, max_octets, max_hold_ns)`，超限返回 `RejectFault` 或 `ResourceExhausted`，不隐式扩容。
- family fault 使用编译期开放词汇与 `FamilyFaultCapability` + session-scoped typed `FamilyFaultExecutor[E]`；B6 固定类型、协商 token、binding/digest 与 test-only mock，但没有实际 family consumer，故 generic `FaultAdapter` 对带 family binding 的 epoch 显式拒绝。composition-root 注入与 decorator 委派仍由 B9 在出现真实 serial/CAN family consumer 后闭合，不提交假 concrete executor。
- 既有通用 `FaultKind` 直接改为 `extenum`；test-only `lockwire/fault/test_family_vocab` 证明跨包编译期扩展。`FamilyFaultExecutor[E]` 只能由 `NegotiatedFamilyFault` token 构造，generic `BoundedFaultPlan` 遇到扩展 kind 在执行前拒绝，避免把 family fault 偷渡到通用字节变换。
- live I/O grant 与 `LiveFaultAuthorization` 是两个类型。后者绑定 epoch/config、backend、exact endpoint、FaultPlanDigest、scope/limit、operator/source/time/nonce；Session 维护一次性 nonce ledger。
- live fault 必须是 `LiveRun` + Forensic Recording + negotiated fault capability + exact scope；live-I/O grant 不能替代 live-fault grant。自动正例只验证授权状态机与 exact-scope preflight，不打开 backend。
- fresh-eyes audit 证明：若 B6 允许 caller 传入 bytes/flags 来铸造“verified hit”，该命中并未绑定 `BoundedFaultPlan` 或 provider 的真实 outcome；不同 Session 的 report 也可能被 graft 到另一个 recorder。若公开 trace constructor 直接接收 fault digest，同样可以伪造 lineage。因此 B6 删除 live execution、quota consumption、`LiveFaultFact` producer以及 caller-supplied fault digest入口，只冻结一次性 nonce、grant、scope/limit 与 revoke 门禁。pcapng schema 保留相关字段，但 B6 artifact validator 对它们 fail-closed；B7 concrete provider adapter 必须以不可伪造的 backend outcome 同时绑定 epoch/generation、truth point、direction、target、plan digest、actual input/output/timing 后，才允许消耗额度和写入 lineage/fact。

## 计划修改

- `lockwire/link_session`：补齐 family fault capability negotiation、epoch/config inspection、typed live-fault authorization/grant/scope preflight。
- `lockwire/trace`：新增 Session transcript recorder、strict replay reader、真实 packet pcapng writer/parser 和正负测试。
- `lockwire/fault`：新增 bounded session fault engine、copy-on-write lineage、family capability/executor seam 和正负测试。
- `lockwire/link_session/adapters`：新增 Sim/Replay/Recording/Fault 显式组合与端到端离线测试。
- `lockwire/README.mbt.md`、generated `.mbti`、package-boundary evidence、`TASKS.md`：在 audit/validation PASS 后回填。

## 证据计划

- `moon check` / `moon test`：B6 packages `--target all`，再跑 workspace `--target all` / wasm-gc 全量。
- `moon info`：审查新 transcript、grant、executor、adapter 的 public surface；确认 grant/terminal/internal queue state 仍 opaque。
- pcapng：MoonBit round trip 覆盖真实 Ethernet bytes、packet reference 缺失/重复/篡改、Commit 缺失/重复/非末尾、digest/capability mismatch。
- TShark：只对 B6 离线 fixture 执行本机 parse，证明 pcapng/真实 Ethernet packet block 可被外部工具读取；不声称协议 dissector或 live capture。
- audit：fresh-eyes 检查 no-live、no protocol vocabulary、no Bytes-first compatibility、strict replay fail-closed、budget/sink/terminal、一次性 live-fault grant、无 caller-forgeable live outcome producer和 family seam 边界。

## 参考

- `docs/research/lockwire-link-session-design-decisions.md`，访问日期 2026-07-29：D04、D08-D09、D15-D17、D23、D28、D35、D39-D41、D44、D49。
- `docs/adr/0001-lockwire-link-session-seam.md`，访问日期 2026-07-29：LinkSession、provider composition 和 breaking prototype 边界。
- `docs/research/b5-lockwire-link-session-contract-prototype.md`，访问日期 2026-07-29：B5 public contract 与未实现项。
- `lockwire/trace/trace.mbt`、`artifact.mbt`、`pcapng.mbt`，访问日期 2026-07-29：旧 trace/replay 和 synthetic EPB 过渡实现。
- `lockwire/fault/fault.mbt`，访问日期 2026-07-29：现有 deterministic generic fault campaign。

## 当前离线证据

- `moon run lockwire/cmd/main --target native -- b6-session-pcapng-hex` 生成 `400` bytes 的确定性 Session pcapng，SHA256 `713BDC68C82F6621E451FC42B1E3CFF2AC550B2F38AEFE406BBC5259B6D745AC`。
- `tshark -n -r <fixture> -Y eth -T fields -e frame.number -e frame.len -e eth.dst -e eth.src -e eth.type -E separator=,` 输出 `2,60,02:00:00:00:00:02,02:00:00:00:00:01,0x88b5`，证明标准 EPB 保存并可解码真实 Ethernet frame bytes；其他 Custom Block 仍由 Lockwire parser 负责 Session authority 校验。
- 该 fixture 完全离线生成；命令没有接口参数、不枚举或打开 NIC、不发送/捕获 frame，因此不是 live、设备互操作或真实 trace-source evidence。
