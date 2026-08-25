# ADR-0010：EtherCAT Master 产品闭环

## Status

Accepted, partially superseded by ADR-0011 — 2026-08-24

本 ADR 扩展 ADR-0003、ADR-0004、ADR-0005、ADR-0007 和 ADR-0009。历史
MoonECAT roadmap、CLI 文档或 maturity table 如果把 mock、replay 或 API existence
表述为 production/live capability，以本 ADR 和
[EtherCAT 与 MoonECAT 产品闭环](../architecture/ethercat-and-moonecat.md) 为准。

ADR-0011 进一步固定 ETG.1500 Master Class B v1.0.0 target、Configuration Function/
MainDevice/provider 三角色、DLL/AL package seam、full ENI 和 cleanup-before-evidence 顺序；
这些具体决定以 ADR-0011 为准。

## Context

本ADR制定时的legacy MoonECAT曾包含ESM、PDO、CoE、DC、simulation/HIL和native CLI等广泛实现；
Isochronon 也已经通过同一个 VerificationRun application 在固定 Windows/Npcap target
上取得 identity 与 SafeOp read-only PDO/WKC 的 scoped evidence。但这两类事实不能合并成
“EtherCAT 已完成”：当前没有通过唯一 production path 闭合 OP、受控输出、通用 live
SDO、DC timing、多从站恢复和 Workbench 操作面，也没有 Linux、embedded、第三方互操作或
ETG certification 证据。

直接把 MoonECAT 旧 native CLI/backend、现有协议 API 或单从站现场结果当作产品入口，会
重新产生 backend/lease/capture/evidence 双真相，并让 root 解析 EtherCAT 应用层细节。把
所有能力压成一个 `EtherCATVerified` 又会丢失 target、operation 和 evidence scope。

## Decision

1. EtherCAT 完成度分为 `Base Master Closed`、optional feature pack 和 scoped evidence
   三层；任何一层都不得替代另外两层。
2. 唯一 production path 固定为 `IsoProject application → Lockwire LinkSession →
   MoonECAT stack-owned provider operation`。CLI 和 Workbench 只调用同一 headless
   application。
3. MoonECAT provider 暴露 bounded typed operation，而不是万能字符串命令。identity、
   commissioning、cyclic、diagnostics 和 mailbox transfer 分别拥有 effect、budget、result、
   cleanup 与 assurance contract。
4. active EtherCAT runtime 只消费 immutable `EtherCatNetworkPlan`。ESI 是 device-type
   asset，ProjectRevision 是工程意图，ENI 是候选导入，online scan 是 observation；只有
   activated compiler output 是 runtime truth。
5. Base Master 包含完整 ESM、双向 PDO、per-datagram WKC、基础 CoE、capability-gated
   DC、多从站工程模型、停止/恢复和 Workbench typed control surface。FoE、EoE、SoE、
   CiA 402 controller、Linux、embedded 和 true zero-copy 是独立 feature/platform pack。
6. RxPDO/output 必须由 generic one-time `RunPermit` 的 exact effect 授权，先装载 safe
   image，再显式 arm。MoonECAT 不自动执行 CiA 402 enable sequence；故障或 reconnect
   不自动恢复旧输出。
7. transport、clock primitive、ordering、fault、trace/replay 和 backend lifecycle 归
   Lockwire；EtherCAT frame/PDU、SII/ESI、ESM、PDO/WKC、mailbox/CoE、DC 和 topology
   归 MoonECAT。MoonECAT 的中立 native backend/capture/clock/evidence duplication 必须
   删除，EtherCAT VirtualSlave 和协议偏差模型保留在 MoonECAT。
8. MoonECAT 只向 root 提供 address/layout/codec 与 typed protocol observations；profile
   和 `isoconformance` 解释 object semantics。Workbench 不解析 ESI/PDO/SDO/WKC。
9. assurance 按 link、identity、mapping、ESM、TxPDO、RxPDO transmission/effect、WKC、
   mailbox、DC configuration/lock、timing 和 recovery 分离；implementation、设备 evidence、
   interoperability 与 certification 不互相推导。
10. 仓库处于实验阶段。迁移直接删除旧 production API、CLI path、backend duplication、
    alias 和过期 maturity 声明；不建立 `Legacy`、`V2`、`#deprecated` 兼容层。

## Consequences

- root 与 nested MoonECAT 使用相互引用但独立提交的任务树；每个 seam 仍是一任务一提交。
- MoonECAT final `main_device` 只接受 already-running `EtherCatLinkPort`；deterministic fixture与
  stack-owned Lockwire adapter实现该port，嵌入式由board package注入同一port contract。旧抽象
  `hal.Nic`、host-native CLI/backend和public `runtime` facade已删除，不是Isochronon production surface。
- 工程或 profile/backend/topology/mapping 改变时必须生成新 revision/runnable/plan；active
  session 禁止热切换。
- full runtime hardware validation 必须产生新的 permit、capture、result、assessment 和
  claim；历史 identity/SafeOp claim 不得重签或升级。
- 当前能力页必须把fixed target identity与SafeOp read-only PDO/WKC标为历史scoped evidence；
  P2-009/R4删除SafeOp current executor后，该graph只能只读检查，不能作为current capability重跑。

## Rejected Alternatives

- **保留 MoonECAT 与 Lockwire 两套 native production backend**：拒绝，因为会形成 lease、
  capture、time 和 evidence 双真相。
- **把 EtherCAT 应用层模型放入 Lockwire 或 root composition**：拒绝，因为破坏协议中立
  transport 边界。
- **把所有 EtherCAT 能力合并为一个 maturity/verified flag**：拒绝，因为无法表达 scoped
  evidence 和 optional feature/platform pack。
- **以现有 API、mock/replay 或单从站 SafeOp run 宣称产品完成**：拒绝，因为它们没有证明
  OP/output、DC timing、多从站和恢复闭环。
