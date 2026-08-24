# ECAT2-R2B Base CoE 参考资料二次架构审查

## 范围

- 任务：使用新增的 ETG.1000.4/.5/.6、ETG.1500、ETG.2100、ETG.8200 与本地
  SOEM、EtherCrab、CherryECAT 参考实现，复审 `ECAT-P2-006` 的 mailbox/CoE
  结构，并把规范修正落入 root 架构和后续 nested 任务依赖。
- 运行阶段：PreOp startup mailbox、SafeOp/OP cyclic mailbox service、stop/reconnect
  清理边界；不实现具体 MoonBit runtime。
- 证据类别：repository-local specification、reference implementation、current code、
  no-live static review。
- 非目标：不打开 NIC/capture，不连接设备，不修改 Lockwire，不实现 CoE/DC/Workbench，
  不把 codec、mock 或文档提升为 hardware/live evidence。

## Existing Implementation Survey

| 来源 | 位置 | 具体行为 | Adopt/Reject | 原因 |
| --- | --- | --- | --- | --- |
| ETG.1000.4 | `MoonECAT/References/ETG1000_4_CHN_EcatDLLServices_V1i0i2_C01/ETG1000_4_CHN_EcatDLLServices_V1i0i2_C01.md` §8.2.4、A.3 | RMSM 是 SubDevice 侧每个 read mailbox SyncManager channel 的恢复状态机；write mailbox retry 使用同一非零 sequence number；read retry 使用 Repeat/RepeatAck 恢复备份数据 | Adopt | `Rmsm` 不能继续作为 MainDevice transaction tracker 的正式名称；同一 wire message 重传不能分配新 `Cnt` |
| ETG.1000.5 | `MoonECAT/References/ETG1000_5_CHN_EcatALServices_V1i0i2_C01/ETG1000_5_CHN_EcatALServices_V1i0i2_C01.md` §6.1.4 | normal/expedited/segmented/Complete Access、SDO Info、Abort、Emergency 都映射到 mailbox service；Emergency 是 server→client unconfirmed service | Adopt | Emergency 不是活动 SDO 的附属 callback，必须由持续工作的 mailbox/CoE dispatcher 接收 |
| ETG.1000.6 | `MoonECAT/References/ETG1000_6_CHN_EcatALProtocols_V1i0i2_C01/ETG1000_6_CHN_EcatALProtocols_V1i0i2_C01.md` §5.6、§6.4.2/.3 | normal 首帧携带 `Complete Size` 和 `Length-10` 初始数据；segment 使用 mailbox payload capacity；短段保持最小 0x0A；SDO Info 固定 `Incomplete`/`FragmentsLeft`；Mailbox Handler 与 CoESM 分层 | Adopt | 当前 7-byte-only download、短段 Length、Info continuation 和 CoE-owned receive loop 需要 replacement |
| ETG.1500 | `MoonECAT/References/ETG1500_V1i0i2_D_R_MasterClasses/ETG1500_V1i0i2_D_R_MasterClasses.md` §5.6/.7 | Base requirements 分离 401 mailbox、402 resilient layer、404 polling、501–505 CoE；mailbox 是 non-real-time service | Adopt | “已有同步 SDO API”不能证明 Base CoE；plan、持续 inbox service、recovery 和 scheduler 必须一起闭合 |
| ETG.2100 | `MoonECAT/References/ETG2100_S_R_V1i0i3_EtherCATNetworkInformation/hybrid_auto/ETG2100_S_R_V1i0i3_EtherCATNetworkInformation.md` §9.12/.13 | `MailboxRecvInfoType` 选择 `PollTime` 或 process-data `StatusBitAddr`；后者是相对 `Master:MailboxStates:StartAddr` 的 per-device bit offset，可把多个 SubDevice mailbox states 聚合进 cyclic data | Adopt | `EtherCatNetworkPlan` 必须保留 logical base、bitset length、per-device bit offset 和 exact FMMU bit mapping；该 bitset 不是应用 PDO input |
| ETG.8200 | `MoonECAT/References/ETG8200_V1i0i0_G_R_MailboxGateway/hybrid_auto/ETG8200_V1i0i0_G_R_MailboxGateway.md` | 外部配置工具经 UDP/TCP Mailbox Gateway 路由 raw mailbox telegram | Reject for Base CoE | 这是独立 gateway/feature-pack surface；root/Workbench 仍不得构造 raw CoE payload 或成为第二 mailbox owner |
| SOEM | `MoonECAT/Reference_Project/SOEM/src/ec_main.c`、`samples/ec_sample/ec_sample.c` | process data receive 后调用 bounded `ecx_mbxhandler(limit)`；inbound 优先、设备轮转、RMP 分步推进、按协议类型 dispatch | Adopt selectively | 采用 bounded work、inbound-first、公平轮转和中央 dispatch；不复制 blocking public SDO API、线程/锁或具体 C queue |
| SOEM CoE | `MoonECAT/Reference_Project/SOEM/src/ec_coe.c` | normal first frame 和后续 segment 都按 mailbox capacity 装载，短段补齐 7 bytes | Adopt | 用于 codec conformance；同步函数不能直接作为 cyclic deadline proof |
| CherryECAT | `MoonECAT/Reference_Project/CherryECAT/src/ec_coe.c` | normal download 使用完整可用 mailbox payload；segment 大于 7 时 `SegDataSize=0`，短段补齐到 7 | Adopt selectively | 佐证 enhanced mailbox framing；不采用它的同步 busy loop 或缺失 resilient-layer 行为 |
| EtherCrab | `MoonECAT/Reference_Project/ethercrab/src/mailbox/coe/mod.rs` | async API 仍等待完整 mailbox response；retry 明确 TODO；Emergency 在 request-response helper 中返回 error | Reject as scheduler model | async/await 本身不证明 PDO deadline isolation，也不提供 ETG.1000.4 recovery closure |
| 当前 network plan | `MoonECAT/isochronon_provider/network_plan_types.mbt`、`network_plan_compiler.mbt` | mailbox plan 只有 capability 和 SM index；`mailbox_queue_capacity`/`mailbox_transactions_per_cycle` 仅进入 digest | Replace/extend | 缺 `PollTime`/`StatusBitAddr`、internal status slice、真实 queue/action executor 和 deadline feasibility |
| 当前 protocol surface | `MoonECAT/mailbox/rmsm.mbt`、`protocol/mailbox_transport.mbt`、`protocol/sdo_transaction.mbt` | MainDevice tracker 被命名为 `Rmsm`；transaction helpers 同步轮询完整服务；大量 public FP/AP/retry/CA/Info 函数 | Replace | 形成浅 API、错误 retry identity、无法跨周期保存逻辑服务状态，并让 FoE 隐式依赖 SDO 文件常量 |

## Abstraction And Interface Proposal

| 关注点 | 提议抽象 | Caller surface | 适配原因 |
| --- | --- | --- | --- |
| 纯协议形状 | `mailbox` package 的 `MailboxFrame`/`CoeFrame`/SDO codec | bounded encode/decode；无 NIC/clock/scheduler | 保持 EtherCAT AL 语义在 MoonECAT，同时使所有 target 共用相同 protocol oracle |
| MainDevice mailbox link state | `protocol.MailboxClientChannel` | per-device、plan/session/generation-bound；唯一持有 SM availability、分配新 message `Cnt`、复用 retry `Cnt`、last observed SubDevice TX `Cnt`、Repeat driver、pending message 和 wire-step state | 不冒充 SubDevice RMSM，并防止 handler/dispatcher/CoE machine 形成第二份 counter/recovery truth |
| 协议分发 | `protocol.MailboxDispatcher` | 只接收 channel 已完成 shape/sequence 验证的 `MailboxFrame`，先处理 ERR，再按 mailbox type/CoE service 分发；不持有 SM/Cnt/Repeat | 对齐 ETG.1000.6 Mailbox Handler；Emergency、SDO response 和 optional pack 不再竞争读取同一 SM；Handler 仅是 channels+dispatcher subsystem 名 |
| Base CoE 服务状态 | resumable `protocol.BaseCoeMachine` | enqueue typed request；`step()` 最多推进一个 bounded scheduler transition/零或一个完整 wire action；产生 typed progress/result | SDO logical request 可跨 cycle，EtherCAT datagram 不跨 cycle outstanding；normal/segment/info/abort 共用状态机 |
| inbox 运行真相 | `MailboxInboxPolicy::PollInterval` / `CyclicStatusBit` | `PollInterval` 保存 validated positive ENI milliseconds + checked canonical interval ns，runtime 从当前 session clock 生成 absolute deadline且不 catch-up；`CyclicStatusBit` 固定 bitset mapping | 闭合 ETG.2100 `PollTime`/`StatusBitAddr`，不猜时间单位；没有 ENI 时也必须由显式 project policy 选择，而非默认 heuristic |
| internal cyclic data | `EtherCatMailboxStatePlan` + bounded bitset slice | 固定 `Master:MailboxStates:StartAddr` logical base、bitset length、per-device `StatusBitAddr` bit offset/FMMU mapping；进入 compiled datagram/WKC plan但独立于 application `input_image` | 多个状态位可以随 cyclic data 聚合读取，又不会泄漏为 PDO/Object Contract 数据或退化成每站一个 byte |
| provider arbitration | `EtherCatMailboxScheduler` | PDO snapshot 完整发布后，按 cutoff、inbound-first、device round-robin 推进 `max_mailbox_wire_actions_per_cycle` | 与 P2-005 共用 session/clock/deadline/attempt counter/cleanup，不创建第二 transport |
| 生命周期投影 | PreOp coordinator 与 cyclic scheduler 共用同一 Base CoE machine | startup PDO download 在 process SM/FMMU 前执行；periodic SDO 只是 scheduled request | 共用 protocol truth，但配置期和周期期保持不同 lifecycle owner |
| 结果 | cycle outcome + bounded final result | 每周期公开 mailbox progress/completion/Emergency，final result 原子绑定 plan/session/request/result digest | 避免只能在 run 结束时看到在线 SDO，且不建立 parallel result channel |

## 固定不变量

1. 同一 physical bus 继续只有一个 caller-owned Lockwire `LinkSession` 和一个
   MoonECAT provider session；mailbox 不打开 NIC、不开线程、不建 sleep loop。
2. 每个 SubDevice 同时最多一个活动 mailbox service；不同设备可按 round-robin 交错。
   ETG.1500 #403 simultaneous protocols per device 是 optional，不属于 Base CoE v1。
3. 一个 wire action 恰好是一个 EtherCAT datagram request-response：SM status read、mailbox
   write/read、Repeat control read/write/ack read 分别计 action、exact WKC 和 attempted-wire；
   internal status-bit check 是纯状态转换。scheduler 只在
   `now + per_wire_timeout <= cutoff` 时启动 action；它必须在本周期完成或触发
   session-integrity fault/统一 cleanup。只有逻辑 CoE state 可以跨周期。
4. 发送新的 mailbox message 才推进 MainDevice TX `Cnt`；同一 message 重传保持 canonical
   mailbox header/payload 和相同 `Cnt`，外层 EtherCAT PDU index 仍由 transport transaction
   分配。last observed SubDevice TX `Cnt` 独立形成 MainDevice RX sequence，用于 receive
   loss/repeat detection。
5. `PollTime` deadline 和 request deadline 分离；inbound/Emergency service 不依附于是否存在
   application SDO request。`PollTime` 的规范单位是 milliseconds，plan 必须 checked 转换为
   canonical interval ns；missed interval 不触发 catch-up burst。
6. SDO Abort、shape/capability mismatch 是 request-local failure；LinkSession deadline、ambiguous
   outstanding、queue/result overflow 或 mailbox channel integrity loss 终止 run 并走 safe cleanup。
7. generic download effect 必须来自 activated request/operation contract；MoonECAT 不从
   index/subindex 猜测 persistent、physical 或 CiA 402 含义。
8. reconnect/new runnable 创建新的 channel、counter、queue 和 request set；不继承旧 pending
   request、Emergency cursor、output generation 或 arm。

## 任务拆分与依赖

现有 `ECAT-P2-006-BASE-COE-SCHEDULER` 改为 umbrella，按单一 owner/单一提交拆成：

1. `ECAT-P2-006A-COE-CODEC-CONFORMANCE`：normal/expedited/segmented/CA/Info/
   Abort/Emergency 纯 codec 与规范 fixture。
2. `ECAT-P2-006B-MAILBOX-CLIENT-CHANNEL`：删除 `Rmsm`/重复 `MailboxSession` 语义，
   建立 same-Cnt retransmit、independent RX sequence、Repeat driver 和 central dispatcher，
   同步迁移所有 consumer/optional-pack compile surface。
3. `ECAT-P2-006C-IMMUTABLE-MAILBOX-SERVICE-PLAN`：扩展 ENI/project→plan 的
   `PollTime`/`StatusBitAddr`、MailboxStates logical base/bitset/per-device offset、SM
   address/length、queue/action/result bounds。
4. `ECAT-P2-006D-RESUMABLE-BASE-COE-MACHINE`：实现可跨周期的 bounded request state、
   segment/info/abort/Emergency typed result，不接 provider lifecycle。
5. `ECAT-P2-006E-CYCLIC-AND-STARTUP-INTEGRATION`：接入 P2-005 session、PreOp PDO
   downloads、post-PDO arbitration、operation/result revision、catalog 和 provider fixtures。

`ECAT-P2-007` 明确等待 006E，因为 DC/host deadline 预算必须覆盖最终 cyclic+mailbox
schedule；`ECAT-P2-008` 在此基础上验证 channel cancel/reconnect/multi-device fairness；
`ECAT-P2-009` 只清理剩余 legacy surface，不能把已被 replacement 的危险 API 延后删除。

## 风险与待实现验证

- `StatusBitAddr` 会扩展 compiled cyclic read plan 和 expected WKC；必须证明
  `Master:MailboxStates:StartAddr`/per-device bit offset/FMMU mapping exact，且 internal bitset
  不改变 application input offsets/digest。
- 多设备同时 mailbox-ready 时 arrival rate 无法无限吸收；queue full、retained result full、
  Emergency overflow 必须显式 fault/terminal，不能 silent drop。
- Npcap/host timeout contract 只能证明 deadline API 行为；真实 PDO/SDO wire timing 仍由
  `ECAT2-V1/V2` 的 fresh capture/oracle 分 scope 验证。
- 旧 `runtime`/CLI 同步 API consumer 很多；006B 必须通过 `.mbti`/consumer search 一次迁移，
  不保留 deprecated alias 或两套 counter truth。

## Implementation Targets

- `docs/architecture/ethercat-and-moonecat.md`：精化 E03/E05/E06 的 mailbox plan、RMSM、
  dispatcher 和 micro-action scheduler 规范。
- `docs/architecture/decision-ledger.md`：记录本次规范复审修正及任务拆分。
- root `TASKS.md`：让 `ECAT2-R2` 引用 nested 006A..E，保持 root 不解析 CoE payload。
- nested `MoonECAT/TASKS.md`：006 umbrella + 006A..E 唯一 Open 顺序。
- nested `MoonECAT/docs/research/ecat-p2-006-base-coe-scheduler.md`：替换原同步
  `_bounded` 草案，引用本研究并形成 nested implementation baseline。

## Sources

- `MoonECAT/References/ETG1000_4_CHN_EcatDLLServices_V1i0i2_C01/ETG1000_4_CHN_EcatDLLServices_V1i0i2_C01_origin.pdf`，accessed 2026-08-24：RMSM、write Cnt retry、Repeat/RepeatAck。
- `MoonECAT/References/ETG1000_5_CHN_EcatALServices_V1i0i2_C01/ETG1000_5_CHN_EcatALServices_V1i0i2_C01_origin.pdf`，accessed 2026-08-24：CoE service interactions、Emergency。
- `MoonECAT/References/ETG1000_6_CHN_EcatALProtocols_V1i0i2_C01/ETG1000_6_CHN_EcatALProtocols_V1i0i2_C01_origin.pdf`，accessed 2026-08-24：mailbox/CoE state machines and encodings。
- `MoonECAT/References/ETG1500_V1i0i2_D_R_MasterClasses/ETG1500_V1i0i2_D_R_MasterClasses_origin.pdf`，accessed 2026-08-24：features 401–404、501–505。
- `MoonECAT/References/ETG2100_S_R_V1i0i3_EtherCATNetworkInformation/hybrid_auto/ETG2100_S_R_V1i0i3_EtherCATNetworkInformation_origin.pdf`，accessed 2026-08-24：MailboxSend/RecvInfo、PollTime、StatusBitAddr。
- `MoonECAT/References/ETG8200_V1i0i0_G_R_MailboxGateway/hybrid_auto/ETG8200_V1i0i0_G_R_MailboxGateway_origin.pdf`，accessed 2026-08-24：external gateway boundary。
- `MoonECAT/Reference_Project/SOEM/src/ec_main.c`、`src/ec_coe.c`、`samples/ec_sample/ec_sample.c`，accessed 2026-08-24：bounded cyclic mailbox handler and mailbox-capacity framing。
- `MoonECAT/Reference_Project/CherryECAT/src/ec_mailbox.c`、`src/ec_coe.c`，accessed 2026-08-24：normal/segment framing comparison。
- `MoonECAT/Reference_Project/ethercrab/src/mailbox/coe/mod.rs`，accessed 2026-08-24：async transaction comparison and explicit retry gap。
- current `MoonECAT/mailbox`、`protocol`、`isochronon_provider/network_plan_*`、P2-005 cyclic runtime，accessed 2026-08-24：implementation gap and package/API evidence。
