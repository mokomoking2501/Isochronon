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
- `MoonECAT/isochronon_provider`：stack-owned closed production operation catalog；当前
  exact identity r1、SafeOp read-only PDO r2 与 final MainDevice full-run r4 contract 原子固定 family/requirements/effects/
  budget/result/cleanup/filter/scope，根 composition 只投影同一 contract 并 exhaustive typed
  映射 generic permit effects；根
  `provider_moonecat` 已删除；`provider_profinet` 仍是待迁移的根 integration；
- `isoproject`：canonical 工程文档、检查、激活、运行许可与三个持久化端口；
  file adapter 已覆盖 immutable revision closure、checksum transaction、CAS claim
  graph、recovery/quarantine 和 pin-aware GC；`VerificationRunApplication` 在同一
  frozen bundle 上固定 1..16 个 exact atomic scopes，并分别追加 assessment/claim；
  `production_admission` 从 exact CAS graph 派生短期 grant、消费独立 one-time permit，
  冻结 canonical receipt 与 pre-run-only selection；
  filesystem capability 不新增 domain port；
- `workbench_api`：不依赖 framework owner 的六个顶层 read model、route-specific
  request/response codec 与 typed client contract；
- `workbench_server`：headless application、composition root 和只接受
  `127.0.0.1` 的 native localhost server；从 exact
  Activated/Runnable/assignment/selected provider 建立固定 session，
  生成唯一 terminal/incomplete `RunArtifactBundle`，并单独投影 bounded
  Verification assessment/claim arrays 与只读 Production Admission receipt/grant/permit；
  E5V 可在 server 启动前用闭集 `ar7vf-fixed` selector 只读重开 exact accepted CAS graph，
  投影 interface/capture/evidence/historical grant，但不重跑现场 operation，也不把历史
  grant 变成当前 admission；不合成 global verified，也不提供 admission override；
  SafeOp composition 固定 exact VT EX CA20 asset、只读 CiA 402 profile、provider
  manifest、operation contract digest、operation-only `RunProfilePlan` 与零 runner assignment
  runnable；identity/SafeOp target、Verification/Production admission 和 RunPermit 不再手写
  operation metadata/effect 数组；AR7M7 已把
  它接入唯一 `VerificationRunApplicationEntry`、fixed Windows/Npcap host、CAS/capture、
  独立 verifier 和三个 atomic scope；AR7M7V 的 fresh session
  `ar7m7-136182921000000` 已在 exact VT EX CA20 target 完成 1000-cycle SafeOp
  read-only PDO run，并分别取得 link/PDO/WKC Passed assessment 与 Ed25519 claim。该证据
  不覆盖 OP、RxPDO/output、DC、4 ms timing 精度、多从站、重连或 production readiness；
  独立 full-run composition 现只消费 MoonECAT provider-owned plan template，按同一 canonical
  ProjectRevision 编译 immutable network-plan v4，并为 Simulation/Replay/Fault-over-Simulation/
  Native 固定四个互斥的运行前 operation-only Runnable；四者共用同一 plan/manifest/operation
  truth且均为零 runner assignment。该 closure 不创建 LinkSession、permit/grant或live evidence；
- `isoproject_workbench_frontend`：只依赖 `workbench_api` 的 typed frontend；
- `MoonECAT`、`profinet_master`：本地 provider worktree。

目标模块 DAG、删除项和发布边界见 [module DAG](docs/architecture/module-dag.md)。当前存在某个 package、descriptor、CLI 或 mock 不代表目标架构已闭合，也不代表真实设备 evidence。

## 开发流程

从 `TASKS.md` 的 `Current Unfinished Tasks` 选择一个任务，执行：

```text
research -> implementation -> audit -> validation -> TASKS backfill -> one commit
```

MoonBit 变更至少运行 `moon fmt`、`moon check`、目标测试和 `moon info`，并审计 `pkg.generated.mbti`。文档变更必须验证内部链接、裁决覆盖和 `git diff --check`。

## Live 边界

默认不打开 NIC、不连接设备、不注入 live fault。simulation、replay、host mock、descriptor、command plan 或 interface listing 均不能替代真实 NIC/device/timing/pcap/tshark/board evidence。live 操作必须有 exact permit，并按 `TASKS.md` 中独立 validation row 验收。

fixed native `ar7v` executable 只有零个用户参数可进入 live identity run；仅
`--inspect-assessment DIGEST` / `--inspect-bundle DIGEST` 两个 exact argv 形状可执行
只读 CAS inspection，任何 unknown、缺值、空值、额外或混合参数都在 host clock、CAS、
session/permit、capture 和 NIC side effect 前 fail closed。该 CLI gate 不替代 run 内部 permit。
fixed native `ar7m7` SafeOp executable 更窄：只接受零个用户参数，不提供 inspection、
`--run` 或兼容 alias；任何其他 argv 同样在副作用前拒绝。
