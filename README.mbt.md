# Isochronon

Isochronon 是一个 MoonBit 工业通信架构工作区，把工程模型、对象契约、多角色协议、确定性运行/回放/故障、provider 和可审计工件组合为同一生命周期。

> 仓库正在执行 breaking architecture reset。`docs/architecture/` 描述目标，`docs/status/current-capabilities.md` 描述当前代码；两者不可混用。

## 文档

- [架构入口](docs/Isochronon-architecture.md)
- [规范架构](docs/architecture/README.md)
- [当前能力](docs/status/current-capabilities.md)
- [迁移计划](docs/migration/architecture-reset.md)
- [术语](CONTEXT.md)
- [任务清单](TASKS.md)

## 当前 Workspace

`moon.work` 当前包含：

- `isocontent`：versioned canonical bytes 与 domain-separated SHA-256 内容标识；
- `lockwire`：lease-oriented backend、固定 Recording/Fault 组合、单一
  `RunTrace` 与 `SimulationKernel` 组成的协议无关 run-test substrate；
- `isocontract`：对象契约；
- `concord`：协议 AST/choreography contract；
- `isoconformance`：对 exact `RunTrace` provenance 上的 normalized facts 给出唯一
  动态判定；
- `profile_cia402`：独立的 CiA 402 状态、contract/protocol 与 typed profile manifest；
- `provider_contracts`：provider-neutral binding normalization、typed manifest/bundle、
  runner/action selection 与 lifecycle contract；
- `provider_canopen`、`provider_modbus`、`provider_zenoh`：各自拥有离线
  wire binding/fixture；
- `MoonECAT/isochronon_provider`：stack-owned closed production operation catalog；当前只由
  exact identity r1 与 final MainDevice full-run r5/result-v4 contract 原子固定 family/requirements/effects/
  budget/result/cleanup/filter/scope，根 composition 只投影同一 contract 并 exhaustive typed
  映射 generic permit effects；根
  `provider_moonecat` 已删除；`provider_profinet` 仍是待迁移的根 integration；
- `isoproject`：canonical 工程文档、检查、激活、运行许可与三个持久化端口；
  file adapter 已覆盖 immutable revision closure、checksum transaction、CAS claim
  graph、recovery/quarantine 和 pin-aware GC；`VerificationRunApplication` 在同一
  frozen bundle 上固定 1..16 个 exact atomic scopes，并分别追加 assessment/claim；provider
  execute/backend terminal/abort以bounded multi-artifact step result原子返回partial evidence与
  failure，使Incomplete路径也不丢stack terminal artifact或Lockwire trace；
  `production_admission` 从 exact CAS graph 派生短期 grant、消费独立 one-time permit，
  冻结 canonical receipt 与 pre-run-only selection；
  filesystem capability 不新增 domain port；
- `workbench_api`：不依赖 framework owner 的六个 framework 顶层 read model、
  provider-neutral EtherCAT typed extension、route-specific request/response codec 与 typed
  client contract；
- `workbench_server`：headless application、composition root 和只接受
  `127.0.0.1` 的 native localhost server；从 exact
  Activated/Runnable/assignment/selected provider 建立固定 session，
  生成唯一 terminal/incomplete `RunArtifactBundle`，并单独投影 bounded
  Verification assessment/claim arrays 与只读 Production Admission receipt/grant/permit；
  E5V 可在 server 启动前用闭集 `ar7vf-fixed` selector 只读重开 exact accepted CAS graph，
  投影 interface/capture/evidence/historical grant，但不重跑现场 operation，也不把历史
  grant 变成当前 admission；不合成 global verified，也不提供 admission override；
  历史AR7M7曾将SafeOp operation-only composition接入
  `VerificationRunApplicationEntry`、fixed Windows/Npcap host、CAS/capture和独立verifier；
  AR7M7V 的 fresh session
  `ar7m7-136182921000000` 已在 exact VT EX CA20 target 完成 1000-cycle SafeOp
  read-only PDO run，并分别取得 link/PDO/WKC Passed assessment 与 Ed25519 claim。该证据
  仍可按CAS digest只读检查，但current SafeOp project/runner/verifier/CLI/provider API已breaking
  删除，不能重跑或扩展；它也不覆盖 OP、RxPDO/output、DC、4 ms timing 精度、多从站、重连或
  production readiness；
  独立 full-run composition 现只消费 MoonECAT provider-owned plan template，并选择exact MoonECAT
  device profile与CiA 402 application profile；provider manifest为v3/revision 3，并显式固定
  provider-owned opaque Base CoE probe digest。它按同一 canonical
  ProjectRevision 编译 immutable network-plan v4，并为 Simulation/Replay/Fault-over-Simulation/
  Native 固定四个互斥的运行前 operation-only Runnable；四者共用同一 plan/manifest/operation
  truth且均为零 runner assignment。Workbench composition 已把该 closure 投影为九分区
  EtherCAT read surface 和十五个 typed action；当前默认 active project 与该 full-run revision
  不同，`active_project_selected=false`，全部 action 在 active-revision/admission/provider-session
  gate 前保持 blocked，且不创建 LinkSession、permit/grant或live evidence。独立R3B1 no-live
  operation adapter在打开session前构造exact 8-cycle `MoonEcatFullRunProgram`，把composition、plan、
  provider probe与run nonce的完整digest
  写入session identity，进而由`RunConfiguration`与fresh VerificationRun permit共同固定；同一
  `VerificationRunApplicationEntry`可由headless或CLI执行Simulation/Replay/Fault/no-live Native，
  在同一bundle保留MoonECAT terminal artifact与Lockwire finish/abort trace。R3B2又增加显式
  `EtherCatVerifyRun`与pre-listen closed selector `moonecat-full-run-verification`：server先激活exact
  operation-only revision，再为每个fresh intent内部构造program/session/config/permit/output authority/
  entry；client不能提交permit/grant，也不能借Production `StartRun`执行该revision。default selector
  继续全部blocked，special selector的terminal bundle只投影九个Incomplete assessment与零claim；
  root live assurance plan固定Lockwire 1、MoonECAT protocol 7、CiA 402 effect 1的owner closure，并将
  V1七项与V2两个DC项保留在同一expected set；special selector不读取ProductionAdmission
  projection，且全部live/runtime/output/timing事实保持false。HTTP/Hurl/
  typed-client/lifecycle以及Edge extension真实browser load/click/read-model验收均已通过；E5VBV又对
  fixed accepted snapshot完成desktop/mobile viewport、console与截图验收，default verification
  button按typed blocked reason禁用，special composition的enabled path保持可用；
  `fixed_npcap_target`又把AR7V私有host truth抽为identity/full-run可共享的exact
  Windows/Npcap target：interface observation允许记录offline事实，但只有connected/100 Mbps
  exact row才能生成binding/catalog；fixed loader、dumpcap、tshark均以只读hash/version复核。
  `fixed_npcap_preflight` CLI只接受无参数或`--help`，输出canonical bounded artifact且明确
  adapter/capture/frame/live-evidence均为false；current“以太网 2”断链时typed拒绝为
  `link-offline`，不退化成live open；V1C4又增加fixed independent full-run verifier/issuer、
  default-dry-run native CLI与pre-listen selector `moonecat-full-run-native-verification`。verifier从CAS
  重开exact 13/14项owner graph（含canonical Program artifact）并逐PDU join provider/pcap/tshark；
  issuer签名前重新评估同一graph，
  V2 DC或forged Passed不能单独签名。当前filesystem oracle只按`TransportEvidenceOnly`进入诊断graph，
  不会产生physical-effect Pass；真实external sensor/hardwired adapter和fresh OP/PDO/SDO evidence仍由V1V承担；
- `isoproject_workbench_frontend`：只依赖 `workbench_api` 的 typed frontend；
- `MoonECAT`、`profinet_master`：本地 provider worktree。

目标模块 DAG、删除项和发布边界见 [module DAG](docs/architecture/module-dag.md)。当前存在某个 package、descriptor、CLI 或 mock 不代表目标架构已闭合，也不代表真实设备 evidence。

## 开发流程

从 `TASKS.md` 的 `Current Unfinished Tasks` 选择一个任务，执行：

```text
research -> implementation -> audit -> validation -> TASKS backfill -> one commit
```

MoonBit 变更至少运行 `moon fmt`、`moon check`、目标测试和 `moon info`，并审计 `pkg.generated.mbti`。文档变更必须验证内部链接、裁决覆盖和 `git diff --check`。

R3B1 的 MoonECAT full-run no-live fixture 可从同一 headless entry 执行：

```powershell
moon run workbench_server/cmd/moonecat_full_run_fixture --target native -- --mode simulation
moon run workbench_server/cmd/moonecat_full_run_fixture --target native -- --mode replay
moon run workbench_server/cmd/moonecat_full_run_fixture --target native -- --mode fault
moon run workbench_server/cmd/moonecat_full_run_fixture --target native -- --mode native-contract
```

`native-contract`仍是deterministic no-live contract fixture，不打开Npcap、dumpcap或设备；真实full-run
只由`ECAT2-V1`的fresh permit、机械安全条件和现场证据验收。

V1B fixed-host preflight只读重观察Windows row并校验固定工具，不打开adapter：

```powershell
moon run workbench_server/cmd/fixed_npcap_preflight --target native
moon run workbench_server/cmd/fixed_npcap_preflight --target native -- --help
```

Ready返回0；typed rejection返回1。不存在interface/path/upload/execute参数，Rejected artifact也不产生
permit、assessment或claim。

V1C4 native入口默认只运行同一no-open preflight：

```powershell
moon run workbench_server/cmd/moonecat_full_run_native --target native -- --dry-run
```

`--execute-once`是server/operator入口而不是一般用户便利命令；它还要求persisted Ready preflight、同一
preflight上的短期`safety.ready`及真正由V1V注入的physical-effect-eligible oracle。仓库内固定directory
handoff只有transport diagnostic等级，不能解除该gate。CLI只在`provider-operation` stage completed时输出
`live_executed=true`；post-permit/provider失败或effectful异常报告`unknown`，不会伪报false。当前R3B1
program现通过MoonECAT provider-owned descriptor在同一safe PDO program中enqueue bounded read-only
Base CoE probe，root/Workbench不构造index/subindex/payload；independent verifier只调用provider exact
matcher，不再接受generic“无abort结果”。这仍是no-live fixture证据，V1V必须在fresh Ready链路与真实
external physical-effect oracle下重新执行，才可尝试七项V1现场闭环。

## Live 边界

默认不打开 NIC、不连接设备、不注入 live fault。simulation、replay、host mock、descriptor、command plan 或 interface listing 均不能替代真实 NIC/device/timing/pcap/tshark/board evidence。live 操作必须有 exact permit，并按 `TASKS.md` 中独立 validation row 验收。

fixed native `ar7v` executable 只有零个用户参数可进入 live identity run；仅
`--inspect-assessment DIGEST` / `--inspect-bundle DIGEST` 两个 exact argv 形状可执行
只读 CAS inspection，任何 unknown、缺值、空值、额外或混合参数都在 host clock、CAS、
session/permit、capture 和 NIC side effect 前 fail closed。该 CLI gate 不替代 run 内部 permit。
历史fixed native `ar7m7` SafeOp executable及对应current verifier branch已退役；需要复核旧
artifact时只读CAS/Git history，不通过current binary重跑retired schema。
