# AR7M6 MoonECAT SafeOp project composition

## 目标

AR7M5 已在 root composition 注册 exact VT EX CA20 SafeOp asset，AR7M5P 已建立只读
CiA 402 semantic profile。本任务把二者装入独立的 `ProjectRevisionRecord`、
`RunProfilePlan` 和 `RunnableRevision`，使后续 live task 可以引用一个完整且不可变的
运行前闭包，同时不修改历史 `default_project()`、`default_moonecat_identity_composition()`
或 AR7V identity evidence graph。

## 现有实现证据

- `isoproject/activation/inspection.mbt` 只为 `TaskBinding.protocol_role_binding_ids()` 中
  的 role 产生 `RunnerAssignmentRequirement`。空数组会保留 resolved link 和 plan，且
  runner requirement/assignment 均为空。
- `promote_runnable_revision()` 会核对 exact composition pin、backend availability 和
  budget；零 assignment 时不会发明 runner。
- `ProjectRevisionRecord::new()` 只保存 inspection 实际解析的 dependency closure，并由
  `matches_activated()` 重新比对 selected assets 与 composition pin。
- MoonECAT public seam 已拥有 ESI projection、activated profile、device instance binding、
  SafeOp policy、capture filter、operation/result schema 与 PDO/WKC atomic scopes。

## 实现裁决

新增 `MoonEcatSafeOpProjectComposition`，固定：

- project `moonecat-safeop-readonly`、revision 1；
- preset `safeop-readonly`，`Native` / `NativeHost`，backend `native.npcap`；
- position 0、station `0x1001` 的 exact VT EX CA20 profile/binding；
- 4 ms period、2 ms deadline、10 s duration、4096 frames、2048 frame octets、16384 trace
  events；
- `CiA402SafeOpReadonlyObservation` 的 8 个只读 contract；
- provider manifest `moonecat.safeop-readonly-pdo.manifest.v1`；
- assurance policy `policy.moonecat.windows-npcap.safeop-readonly-pdo`，分别要求
  `lockwire.windows-npcap.link-io`、`moonecat.safeop-readonly-pdo`、
  `moonecat.safeop-wkc` 三个 atomic claims。

provider manifest digest 为
`adeba3cdee81e498c5daa43f9d54ff146fdec28a018bf2c4804ac9c72c508694`，policy digest 为
`a4058c33cf0257960e80e8f1b418ffecbf9fb91a728fcde32a03107d0dd290cf`，最终 composition
digest 为 `b3df351d6de08fc65b159c989a6f5ac8cbde8c8a30975790cba2d9a1a4fbc98e`。

## RunProfilePlan 与 provider operation

selected deployment 的 task binding 故意使用 `protocol_role_binding_ids=[]`。因此
`RunProfilePlan` 只冻结本 operation 所需的 task/link/timing/backend/budget，activated
revision 的 runner requirement、resolved runner assignment 和 terminal runner assignment
均为零。

工程仍声明 `ethercat-controller` role，并与 `ProviderDeviceInstanceBinding` 的
device/role/provider identity 做 exact 交叉校验。SafeOp operation 由 composition 和后续
`VerificationRun` request/`RunPermit` 选择，而不是塞进 `RunnerAdapter`。若以后建立持续
EtherCAT task，则必须恢复显式 role 与 exact runner assignment，不能复用本例的零 assignment。

## Fail-closed 与非声明

resolver 要求 record/runnable 来自同一 revision/composition，selected asset 恰好为一组
object-contract、protocol、profile、provider manifest，role/device/binding、link、plan、budget
和 policy 全部 exact。测试覆盖 missing manifest、duplicate manifest、ambiguous backend、
向 operation-only task 注入 runner assignment、历史 identity closure 混用、虽可通过通用
inspection 但改变 composition pin 的额外未选 catalog entry，以及 defensive copy。通用
project compiler 仍允许 closed-world catalog 扩展；只有这个具名 exact composition resolver
要求固定 catalog pin。

本任务只建立 no-live 结构闭包。`RuntimeAvailability` 表示 composition 对
`native.npcap` registration 的运行前选择，不证明 NIC 已打开、provider connected、设备
已到 SafeOp、PDO 已解码或 WKC 已通过。它不创建/消费 `RunPermit`，不启动 capture，不发送
frame，不生成 assessment/claim/grant；未来 verifier 和 hardware run 必须另行验收。
