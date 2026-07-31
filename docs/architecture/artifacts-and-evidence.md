# 工件、证据与授权

## RunArtifactBundle

一次 terminal execution 只产生一个 canonical `RunArtifactBundle`。至少包含：

- activated/runnable/session/composition pins；
- `RunTraceArtifact`；
- terminal outcome；
- conformance verdicts；
- provider/backend contributions；
- content-addressed blobs；
- completeness/loss summary；
- bundle canonical digest。

report、timeline、pcap、metrics、download view 和 UI read model 都是 bundle projection。不得把 report 或 evidence package 作为第二个运行真相。

AR6 的 canonical bundle 同时保存 Lockwire owner 产生并用于 typed trace digest 的
canonical trace bytes，以及完整 trace header、event、含未被 event 引用项的
content-addressed blob table、terminal/loss、conformance evidence、violation 和
timeout-action evaluation；Workbench 不重新定义 trace canonical encoding，也不只
保存摘要或 digest。正常完成走 provider `stop → cleanup`，cancel 走
`cancel → cleanup` 并生成 `complete=false` 的唯一 terminal bundle。bundle 独立固定
activated、runnable 与 composition digest，因而 project replacement 后仍可证明旧
session 使用的运行身份。

## 存储端口

headless application 只定义三个持久端口：

- `ProjectRevisionStore`
- `RunJournalStore`
- `ArtifactStore`

实现可使用文件、数据库或测试内存，但 storage choice 不进入领域对象。已持久的
non-terminal events 只来自 `RunJournalStore`；唯一 terminal event 先作为同一
unit-of-work 的 staged record 参与 bundle canonicalization，再与 content-addressed
artifact 原子提交。提交后 journal 仍是 durable sequence/event truth，不能出现
terminal journal 与 artifact 只成功一边的 partial pair。AR6 的 in-memory adapter 在
既有两个 port 上提供该原子提交；真实数据库/文件 adapter 必须提供等价事务语义，
不得增加第四个领域存储真相。live session 不自动恢复；异常中断 journal 固化为
incomplete bundle。

## EvidenceEntry

`EvidenceEntry` 是 typed、可追溯事实，至少引用：

- subject identity/pin；
- claim type；
- evidence level；
- producer；
- observation/run/artifact reference；
- timestamp domain；
- content digest。

evidence 不授予权限，也不改变 capability。`connected=true`、`verified=true`、`passes_no_live_boundary=true` 等自我声明字段不能替代外部可审计证据。

标准 evidence level：

```text
Compiled
ContractTested
LoopbackVerified
DeviceVerified
```

每一级必须由明确验证活动产生。simulation/replay、host mock 或 descriptor 不能提升为 `DeviceVerified`。

## OperationEffect 与 Permit

所有可能改变外部状态的 use case 声明 typed `OperationEffect`。实际执行必须获得短期、exact `OperationPermit`，绑定：

- action；
- activated/runnable revision；
- provider/backend/runner；
- target/interface/device；
- effect；
- expiry 和 nonce。

配置、UI 选择、历史 evidence 或 capability 声明都不能授权。`FaultPermit` 是 fault injection 的专用 permit。

## Budget 与 loss

分开建模：

- `ProtocolLimit`：协议规范边界；
- `ServiceLimit`：服务实现和部署边界；
- `ResolvedRunBudget`：本次运行的显式可用预算。

不允许 silent clamp。trace 必须为 terminal/loss record 保留容量；预算耗尽要产生 typed rejection、loss 或 execution failure。

## Persistent document policy

每种持久文档由其领域 owner 定义独立的 versioned typed codec、canonical JSON 和 domain-separated digest。core validated object 与 wire DTO 分离。不得建立一个“通吃所有领域”的 universal schema；YAML 只允许作为显式 import format，不能作为 canonical storage 或 digest 输入。

## Assurance tooling

Hurl、tshark、external oracle、source audit、release checklist 和 smoke report 是 bundle/evidence 的外部验证工具。生产 API 不暴露 `PolicyReport`、`FileFact` 或 source scanning 来证明自己。

## 测试分层

- unit：validated object、codec、state transition、pure algorithm；
- contract：公开 `.mbti`、interface version、consumer fixture；
- simulation/replay/fault：同一 runner/backend seam 的确定性行为；
- loopback：受限 host transport 与 lifecycle；
- live/device：真实 interface/device/timing/pcap/board；
- external oracle/assurance：独立工具验证 terminal artifact。

高层测试不能替代其下方所需证据，低层 descriptor/mock 也不能冒充 live/device。
