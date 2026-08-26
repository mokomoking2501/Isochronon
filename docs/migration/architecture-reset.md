# 架构重置迁移计划

## 迁移规则

本仓库处于实验阶段，不要求兼容旧 API。每个 package seam 迁移任务必须在**同一提交**完成：

1. 加入 replacement；
2. 迁移 workspace 内全部 consumer；
3. 更新 workspace 外 compatibility fixture；
4. 删除旧 package/import/type/function；
5. 审查公共 `.mbti` 和依赖方向；
6. 运行目标验证；
7. 回填 `TASKS.md`。

禁止 `V2`、`Legacy`、compatibility alias、`#deprecated` 或全局 fallback。Moon SemVer、module version、公开 `.mbti` 和显式 interface version 负责上下游管理。

## 阶段

| Phase | Task | 目标 | 主要删除项 | 完成信号 |
| ---: | --- | --- | --- | --- |
| 0 | `AR0-ARCHITECTURE-DOCUMENTATION-BASELINE` | 固定规范、ADR、术语、current status、裁决台账和迁移顺序 | 文档中的混合真相 | D01-D62 裁决覆盖、链接/审计 PASS |
| 1 | `AR1-ISOCONTENT-FOUNDATION` | 新建窄 `mokomoking2501/isocontent`；统一 canonical bytes/content digest/domain separation | 通用字符串 digest、sentinel、重复 canonical hash helper | 外部 consumer fixture + all-target tests |
| 2 | `AR2-LOCKWIRE-RUNTIME-RESET` | 建立 LinkBackend、SimulationKernel、RunTrace、fault/scenario/resource 终态和 backend registrations | live_transport、observe、生产 os/hal/reactor、平行 time/trace/fault executor、旧 plugin registry | 同一 protocol-neutral fixture 跨 sim/replay/fault/native-contract |
| 3 | `AR3-CONTRACT-CONCORD-CONFORMANCE` | 重建 Object Contract、GlobalProtocol AST、Local projection、新 isoconformance | ObserverBackend、重复 choreography contract steps、trace matcher object contract | 静态 lint/projection + terminal/incomplete conformance tests |
| 4 | `AR4-ISOPROJECT-ACTIVATION` | canonical ProjectDocument、ProjectInspection、Activated/Runnable revision、RunProfilePlan、三个 storage ports | LibraryRegistry、ProjectAssetRef/Kind、backend placeholder、重复 endpoint compiler | headless preview/activate/replacement/lifecycle |
| 5 | `AR5-PROVIDER-PROFILE-EXTRACTION` | typed manifests、profile/provider ownership、RunnerAdapter/action、删除 fieldbus_core | `fieldbus_core` 全模块和 re-export | 多协议 project + same runner backend matrix |
| 6 | `AR6-WORKBENCH-APPLICATION-RESET` | workbench_api/server/frontend release split、四 read models、typed client、composition root 外移 | runtime endpoint schema/manifest、generic decode、重复 report/evidence aggregate | Hurl/lifecycle/browser bundle gates |
| 7 | `AR7-REAL-BACKEND-AND-ASSURANCE` | scoped assurance/file store、target-specific native/embedded backend、stack-owned provider integration、Verification/Production run、真实设备 evidence 与 802.1AS | 全局 evidence rank、根 provider integration、重复 backend route、不安全 loader、self-proof API | exact scoped signed claim + one-time permit，不接受 descriptor/mock 替代 |
| 8 | `ECAT2-ETHERCAT-MASTER-CLOSURE` | 以 ETG.1500 Master Class B v1.0.0 为 target，在唯一 production path 上闭合 EtherCAT Base MainDevice、owner cleanup、Workbench、scoped hardware evidence 与 package release | MoonECAT direct host-native production CLI/backend、重复 Configuration Function/executor/runtime mechanics、过期 maturity 声明和旧 API | Base MainDevice implementation + feature-ID matrix + 分 scope evidence + external consumer；optional pack 单独验收 |

截至 2026-07-31，Phase 0–6 已完成。Phase 4 已建立 validated
`ProjectDocument`、strict canonical JSON/显式 YAML import、不可变
`ProjectInspection`、`ActivatedProjectRevision`、`RunnableRevision` 和恰好三个
persistent storage ports。runner registration 与 exact per-revision assignment
已经分离，`RunProfilePlan` 不再持有 runner identity；旧 LibraryRegistry、asset/source
model、backend placeholder、重复 endpoint compiler、旧 Workbench server/frontend
实现均已删除。Phase 5 已删除整个 `fieldbus_core`，建立独立 profile/provider
release、typed provider bundle catalog、仅能从 activated manifest/profile pin
选择的 runner/action，以及 workspace 外 multi-provider backend matrix。Phase 6
已经以 `workbench_api`、`workbench_server` 和独立 frontend 重建四个顶层 read
model、strict typed codec/client、fixed multi-provider session、bounded cursor
stream、atomic project replacement 和唯一 terminal/incomplete
`RunArtifactBundle`；composition root 位于 server，旧 endpoint manifest、generic
decode 和临时 project projection 已删除。真实 NIC/device/evidence 仍由 Phase 7
独立硬件 row 验收；`native.npcap` transport 的能力只能由每个 exact scoped run 分别证明。

截至 2026-08-03，AR7M1–M3 已把 MoonECAT device profile、identity operation、
capture/assurance seam 迁入 `MoonECAT` owner，并删除根 `provider_moonecat`。默认
Workbench 的 selected offline preset 不再执行旧 MoonECAT 伪周期 runner；typed
`inspect-bus-identity` 由后续 `VerificationRunApplication` 独立编排。

2026-08-03/04，AR7V 已对 fixed “以太网 2”/Npcap/MoonECAT 单从站 target 完成首次
真实 `VerificationRun`：同一 frozen bundle 的 link-I/O 与 bus-identity 两个 atomic
scope 各取得 Passed assessment 和 signed claim。该纵切不包含 cyclic、timing、
zero-copy、多从站或 production admission；完整记录见
[`ar7v-windows-moonecat-device-evidence.md`](../research/ar7v-windows-moonecat-device-evidence.md)。

2026-08-04，E5V 已把 AR7VF/AR7C 的 fixed accepted CAS graph 接入只读 Workbench
Verification v3 projection。它只允许 server 启动前选择 deployment-owned
`ar7vf-fixed`，不重跑现场 operation、不签 claim、不执行 admission，historical grant
也不改变 Production Admission 的 `not-observed` 状态。

2026-08-05，AR7M7 已把 exact SafeOp operation-only runnable 接入唯一
`VerificationRunApplicationEntry`，复用 fixed Windows/Npcap host、capture、CAS、独立
verifier 与 claim issuer，并提供 no-live `ar7m7` CLI composition。MoonECAT result `.v2`
内嵌并独立关联同次 identity trace/SII raw evidence；root 不解析 PDO/WKC。该迁移尚未
执行设备 run，SafeOp/PDO/WKC live evidence 继续由独立 hardware row 验收。

同日两次 AR7M7V 尝试稳定观察到设备活动 `0x1602/0x1a02` 与 activated ESI
`0x1600/0x1a00` 不一致。nested ECAT-P1-008 已提供默认关闭、运行前冻结的 TwinCAT-like
PDO Assignment/Configuration 下载，AR7M8 仅在 exact VT EX CA20 SafeOp composition
显式启用两项；root 不解释 PDO/SDO，live readback/WKC/claim 仍由后续 AR7M7V 验收。

同日修复后的下一次现场运行已走完 PDO 下载与 online entry readback，但在约 2250 个 trace
event 后触达原 15 s operation deadline。AR7M9 将 SafeOp runnable/request 与 capture cap
同步固定为 30 s、permit 为 35 s，frame/byte/event/transaction 上界保持不变；该迁移只调整
运行和证据预算，不改变 MoonECAT 协议语义，最终 live claim 仍由 AR7M7V 独立验收。

随后 AR7M10 消除 `RunTrace` O(n²) 热路径，AR7M11 扩充仍有界且进入 provenance 的
provider/trace/capture 容量，AR7M12 分离 dumpcap autostop 与 pipe/ISB finalize grace，
AR7M13/AR7M14 按 MoonECAT stack-owned Wireshark projection 语义重建 fixed independent
verifier，AR7M15 收口 signer 的 exact verifier identity eligibility。每项均独立提交，历史
graph 不重签。最终 fresh session `ar7m7-136182921000000` 完成 1000-cycle SafeOp
read-only PDO run；4188 packets、1000/1000 payload 与 WKC exact join 使 link/PDO/WKC
三个 scope 分别取得 Passed assessment 和 Ed25519 claim，AR7M7V hardware row 因而闭合。
该迁移不扩大为 OP/output/DC/timing/multi-slave/reconnect/production 或 object-level verdict。

Phase 8 从上述 exact identity 与 SafeOp evidence 出发，但不把它们升级为产品完成。它先固定
EtherCAT/MoonECAT 产品边界和双层任务树，再依次闭合唯一 production operation contract、
immutable network plan、完整 ESM/双向 PDO/CoE/DC/多从站恢复、Workbench typed surface、
scoped hardware evidence、旧 API/maturity 清理和 package release。规范见
[`ethercat-and-moonecat.md`](../architecture/ethercat-and-moonecat.md) 与 ADR-0010。

## 阶段依赖

```text
AR0
  -> AR1
      -> AR2
      -> AR3
          -> AR4
              -> AR5
                  -> AR6
                  -> AR7
                      -> ECAT2
```

AR2 与 AR3 可在 AR1 后按独立包并行研究，但 `isoconformance` 需要两者稳定接口。AR7
的 no-live architecture/implementation 不能提前签发 claim 或解除 hardware blocker；
AR7V 已只对首个 exact target 解除对应 blocker，其他 hardware rows 保持独立。
ECAT2 的 implementation row 与 hardware evidence row 继续分离；只有 exact scope 的
现场 task 可以解除对应 blocker，旧 SafeOp claim 不得重签或扩展。

## 现有任务重映射

现有 Open/Deferred/Blocked row 不直接删除或宣称完成；在相应 AR phase intake 时逐项审计：

| 现有任务族 | 新阶段 | 处理原则 |
| --- | --- | --- |
| `B8`、`B9`、Lockwire D/L rows | AR2 / AR7 | B8 的 live transport 迁移并入完整 runtime reset；live/device rows 保持独立 evidence gate |
| `CH1B`–`CH5` | AR3 / AR5 / AR7 | GlobalProtocol owner 和 moonchor implementation 分离；不保留 ObserverBackend |
| `E5C3B2A1` | AR7B | 历史 `count_slaves` 被 typed `inspect-bus-identity` + VerificationRunApplication 取代 |
| `E5C3B2A2` | AR7B / AR7C | runner assignment 已由 AR5/AR6 固定；真实 provider lifecycle 和 production gate 进入 AR7 |
| `E5V`、`D1V`、`D57V` 等 | AR7V / E5V / AR7EV | AR7V 已覆盖 fixed Windows/Npcap/MoonECAT identity slice，E5V 已闭合该 graph 的只读 Workbench projection；D1V/D57V 的 Linux/embedded/zero-copy/cyclic/timing 等剩余 scope 仍独立 Blocked |
| `R1V` | AR7D / target-specific follow-up | 不恢复通用 reactor；只验收具体 target lifecycle/timing owner |
| `E17` | AR4 / AR5 | 保留已证明的 closed-world/deterministic selection 测试意图，替换 text/source-symbol asset model |
| `fieldbus_core` profile/provider rows | AR5 | 逐 owner 迁移后删除过渡 module，不做 re-export |

每个现有 row 在被新任务实际覆盖时必须记录 `superseded by` 或迁移结果；仅发布本计划不改变其状态。

## Phase 2 Lockwire 子顺序

1. 定义 `LinkBackend` 与 lease/buffer ownership；
2. 建立 explicit immutable backend registrations；
3. 统一 `RunTrace` 与 artifact schema；
4. 固定 Recording/Fault/backend decorator order；
5. 建立 `SimulationKernel` 和 `MediumModel` bridge；
6. 统一 fault、scenario、resource；
7. 迁移 native/embedded adapters；
8. 删除 observe/os/hal/reactor/live_transport 和生产 plugin/smoke API；
9. 用同一协议无关 fixture 验证 backend matrix。

802.1AS/gPTP 的协议实现属于 AR7T；AR2 只应先稳定 generic clock/time-sync measurement seam 和 trace vocabulary。

## Phase 7 子顺序

1. `AR7A`：scoped assurance、独立 verifier contract 和基本文件存储；
2. `AR7B`：深化现有 Windows/Npcap、capture/pcapng 和 VerificationRun application；
3. MoonECAT stack-owned `DeviceProfile`/ESI、provider operation/result/assurance integration；
4. `AR7V`：在 fresh exact permit 下取得 Windows/Npcap/MoonECAT 真实设备 evidence；
5. `AR7C`：用 exact claims/grant 建立 ProductionRun gate；
6. `E5V`：只读投影 fixed accepted graph，不形成第二个执行/签名/admission 入口；
7. `AR7D`/`AR7EV`：embedded runtime/file store 与外部设备证据；
8. `AR7T1`/`AR7T2`/`AR7TV`：分开实现 IEEE 802.1AS core、assurance integration 与 hardware evidence；
9. `AR7P1`/`AR7P2`/`AR7PV`：分开提交 PROFINET stack owner、root composition migration 与 live AR/RT evidence。

每个步骤继续拆成一任务一提交；无 live 子任务不得打开 NIC、启动 capture 或连接设备。

## Phase 8 EtherCAT 子顺序

1. `ECAT2-00`：固化 Q1–Q63、ADR-0010、当前边界和 root/nested task tree；
2. `ECAT2-R1` / `ECAT-P2-001..002`：固定 stack-owned production operation contract，
   让 IsoProject/Lockwire/MoonECAT 共用唯一入口并删除重复 runtime ownership；
3. `ECAT2-R2B/R2C/R2D` / `ECAT-P2-006R`、nested `3a6a5a7` 的 000C 和 `8e3dda6` 的 000D：先固定 Base CoE wire/state semantics，再依据
   ETG.1500/2000/2010/2100 将 Master Class B v1.0.0 固定为最低 implementation baseline，
   选择 ENI reading，并建立 Configuration Function→ENI→Network Plan Compiler→MainDevice Core→
   Isochronon Provider Integration 的 deep module seam；
4. `ECAT2-R2` / `ECAT-P2-003..005`、`ECAT-P2-006A`、nested `ECAT-P2-006P1..P7`、
   `ECAT-P2-006B..006E`、`ECAT-P2-007..008`：保留已验证 plan/ESM/PDO semantics，先把 CoE
   codec 放入最终 `coe/`，再依次切分 device-description/full ENI、把 legacy SII 移出 mailbox
   （full SII/online Configuration Function 保持 optional）、datalink/mailbox、already-running
   link port、Network Plan Compiler、MainDevice core、legacy runtime/optional packs（P7由nested `f51963f`完成）；
   006B nested `11ec974`已闭合mailbox channel，006C nested `be2a7d2`已闭合immutable inbox plan/
   internal MailboxStates/executor bounds，006D nested `691768f`已闭合resumable Base CoE machine；
   006E nested `cef0aab`已闭合cyclic-startup integration，007 nested `af9051f`已闭合
   deterministic DC，008 nested `c8a5294`已闭合deterministic multi-slave recovery，008A
   nested `03ca113`已提供provider-owned full-run plan template；root R2现已建立exact
   project/profile/provider manifest、四个运行前operation-only Runnable和project-bound
   network-plan closure；
5. `ECAT2-R4` / `ECAT-P2-009`：已由nested `934c7ef`与root R4完成。P7删除旧
   runtime/backend与重复mechanics，R2消费final interface；P2-009/R4随后breaking删除历史SafeOp
   provider API、project/runner/verifier/CLI、专用profile与过期release surface，不保留兼容层。
   历史CAS/claim只读保留，不能通过current binary重跑retired schema；
6. `ECAT2-R3`：已完成。只对 final MainDevice/provider seam 建立九分区 Workbench typed
   read model、十五个 action 和 provider-neutral application registration；current active revision、
   trusted production admission、permit/grant 与 provider session 均 fail closed。`ECAT2-R3B1`已完成
   exact pre-session program/config/permit-pinned headless/CLI no-live producer；`ECAT2-R3B2`已实现与
   Production `StartRun`分离、核对active revision且只持server-owned authority的HTTP/UI action，
   special/default Hurl、typed client、lifecycle和Edge extension真实browser load/click均已通过；
7. `ECAT2-V1..V3`：对 cleanup 后 exact runnable/binary 分别取得 OP/PDO/SDO、DC/timing、
   multi-slave/recovery/soak scoped hardware evidence；每次使用 fresh permit、capture、assessment
   和 claim；其后改变 exact executor/plan/operation/provider adapter 必须重跑相关 evidence；
8. `ECAT2-R5`：闭合 public `.mbti`、SemVer、workspace 外 consumer、依赖 pin、发布文档和
   registry 安装复现；optional feature/platform pack 保持独立。

root 与 nested MoonECAT 是独立 Git repository。跨 owner 阶段以相互引用的独立任务和提交
闭合；任一提交不得夹带另一个 repository 的 user-dirty 文件。

## 真实证据门

真实 backend task 必须在 intake 时列明：

- provider、operation 和 exact interface/device/topology；
- OS/driver/permission；
- hardware timestamp 或 board capability；
- fresh one-time `RunPermit` 和 exact effect set；
- capture/oracle 工具；
- run window；
- terminal artifact graph、independent verifier 和 claim scope。

缺任何关键条件时保持 `Blocked`，不得用 host mock、descriptor、编译成功或 manual command presence 代替。
