# AR5 Provider / Profile Extraction 研究

## 范围

- 任务：把 `fieldbus_core` 中仍有价值的 profile、provider binding、normalization 与离线 protocol fixture 迁回明确 owner，建立 typed-first provider manifest、`RunnerAdapter` 与 `CommissioningAction` contract，并在同一 breaking migration 中删除 `fieldbus_core` 全模块、根 re-export、descriptor harness 与 text/source-symbol manifest。
- 运行阶段：project activation 后、Workbench application 前的 provider composition；覆盖 offline simulation/replay/fault/native-contract，不执行真实 NIC、设备或现场故障。
- 证据类别：本地 normative architecture、AR2/AR4 公开 `.mbti`、本地 MoonECAT/profinet_master 协议实现、既有 `fieldbus_core` 过渡实现和全 workspace tests。
- 非目标：不重建 AR6 server/frontend/session application；不实现 AR7 真实 backend、802.1AS/gPTP、pcap/tshark 或设备 evidence；不动态加载 provider，不扫描 source tree，不保留旧 import/re-export/CLI 兼容层。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Phase 5 规范 | `docs/migration/architecture-reset.md`、`docs/architecture/{module-dag,composition,runtime-and-link,conformance}.md` | AR5 必须交付 typed manifest、独立 profile/provider owner、runner/action seam，并删除 `fieldbus_core`；same runner 需跨 sim/replay/fault/native matrix。 | 采纳 | 这是本任务完成条件，不允许只改名或保留过渡 façade。 |
| AR4 activation | `isoproject/{model,document,activation,storage}` | project compiler 已分离 registration、exact assignment、Activated/Runnable pin；`RunProfilePlan` 不含 runner identity。 | 采纳 | provider composition 只能把 typed provider registrations 投影为 AR4 offers；不得在 provider 中重新编译工程。 |
| AR2 runtime | `lockwire/{runtime,backends,trace,fault}` | `LinkSession` 运行前冻结 backend registration/configuration，固定 Recording→Fault→Backend 顺序；已有 simulation、strict replay、fault decorator 和 no-live native-contract registration。 | 采纳 | `RunnerAdapter` 应消费已准备的 exact LinkSession，不创建第二套 backend 或 trace。 |
| 通用 normalization | `fieldbus_core/conformance_adapter` | `ResolvedProviderBinding` 把 provider label/address/codec/value source 归一化为 `isoconformance.NormalizedRun`。 | 迁移 | 该机制是共享 provider contract，不属于 profile、Lockwire 或 `fieldbus_core` 杂物层。 |
| CiA 402 profile | `fieldbus_core/profile_cia402` | 同一包同时拥有状态机/contracts/protocol 与 MoonECAT CoE binding、trace checker tests。 | 部分采纳 | state/transition/contracts/protocol 迁到独立 `profile_cia402`；CoE/CANopen/Zenoh binding 必须由各 provider 拥有，profile 不依赖 Lockwire/provider normalization。 |
| CANopen / Modbus / Zenoh | `fieldbus_core/{canopen,modbus,zenoh_mirror}` | 拥有各协议的地址、frame/framing、binding、normalized fixture 和离线 conformance。 | 迁移 | 分别成为 `provider_canopen`、`provider_modbus`、`provider_zenoh`，保留离线能力但不声称 live。 |
| MoonECAT adapter | `fieldbus_core/{moonecat_cia402_adapter,cia402_scenario_loop}` | 拥有 CoE/CiA 402 normalization 与 scenario；asset 仍暴露 `source_path`/`source_symbol`，scenario 仍导出 embedded text manifest。 | 部分采纳 | binding/scenario 迁到 `provider_moonecat`；删除 source identity 和 text manifest，改由 typed manifest 派生 digest。 |
| PROFINET bridge | `fieldbus_core/profinet_trace_bridge` | 把本地 PROFINET replay scenario 映射为 RunTrace 与 conformance input。 | 迁移 | 迁到 `provider_profinet`；真实 DCP/RT/live I/O 仍由 AR7 锁定。 |
| live adapter | `fieldbus_core/{moonecat_live_adapter,profinet_live_adapter}` | 直接暴露 backend kind/interface/allow-live 与 no-live `Report::passes`，不消费 AR4 exact permit/assignment。 | 拒绝 | 它们绕过最终 pre-run composition 与 permit seam；AR5 删除，AR7 以 target registration + exact permit 重建。 |
| descriptor / handoff / evidence | `fieldbus_core/{provider_harness_contract,*_master_harness,provider_handoff_evidence,cmd/main,*_smoke}` | 以 package path、source symbol、PolicyReport、SmokeReport、CLI inventory 和 file facts 自证明过渡 ownership。 | 拒绝 | 与 D40/D42/D44/D60 冲突；typed registration 和外部 fixture 取代它们，不保留改名后的同构接口。 |
| MoonECAT protocol core | `MoonECAT/protocol` 的 `count_slaves`、`read_register_fp` 与 `MoonECAT/hal.Nic` | 协议函数通过窄 `Nic` trait 收发实际 EtherCAT frame。 | 采纳 | provider-owned LinkSession→Nic adapter 可让同一 MoonECAT protocol function 跨 AR2 backend；`count_slaves` 只作为 commissioning action，持续 runner 使用独立 protocol cycle。 |
| PROFINET offline core | `profinet_master/simulation` | 提供 typed replay scenario 与真实 protocol fixture bytes，但不打开链路。 | 部分采纳 | provider runner 可消费该 fixture 做 contract-tested offline cycle；不得将其称为 live PROFINET runtime。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| profile owner | 独立 `mokomoking2501/profile_cia402` | state/transition/contracts/protocol + typed profile manifest | profile 只有语义真相，不依赖 provider、Lockwire 或动态 checker。 |
| provider shared contract | 独立 `mokomoking2501/provider_contracts` | `ProviderManifest`、`ResolvedProviderBinding`、normalization、runner/action registrations/catalog | 只定义开放 provider 接缝和不可变 catalog；无 concrete protocol、global registry、dynamic scan。 |
| typed manifest | validated `ProviderManifest` + owner-derived canonical JSON/digest | provider module 构造；composition root 投影 AR4 `ProviderManifestOffer` | identity/revision/interface/capability entry 是 typed value；不以 embedded text/path/symbol决定执行。 |
| runner registration | `RunnerAdapterRegistration` + exact `RunnerBackendRoute` | registration 绑定 provider/manifest/runner、project mode/target/backend 与 Lockwire base mode | 显式表达 Fault 是 decorator 而不是第四种 Lockwire backend，并使 project mode 到 base backend 的映射可审计。 |
| runner lifecycle | `PreparedRunnerAdapter` | `prepare → start → poll → stop → cleanup`，固定 Runnable/assignment/configuration/registration pin | 运行前只解析一次；active instance 不再访问 mutable catalog，禁止热切换。 |
| runner output | `RunnerArtifactContribution` | exact runnable/assignment/manifest/runner provenance + 唯一 `RunTraceArtifact` + normalized facts | provider 贡献事实，AR6 再负责 session aggregate/conformance/report；不产生平行 journal。 |
| commissioning | `CommissioningActionRegistration` + provider-specific typed result | action registration 与 runner registration 分离；MoonECAT `count_slaves` 通过专用 typed action 执行 | 一次性 action 不进入 `RunProfilePlan`，也不隐式决定持续 runner。 |
| permit scope | provider-neutral `OperationSubject` | runner execution 与 commissioning action 使用不同 exact subject | 现有只含 runner set 的 permit 无法安全授权 action；补成 typed subject 仍由 IsoProject 持有授权真相。 |
| provider owner | `provider_moonecat`、`provider_profinet`、`provider_canopen`、`provider_modbus`、`provider_zenoh` | 各 module 自有 binding/manifest/runner/action/fixture | 消除 `fieldbus_core` 横向杂物层和根浅 re-export。 |
| composition proof | workspace 外 `compat/provider_composition_consumer` | 多 protocol/provider ProjectDocument + exact assignments；同一 MoonECAT runner registration 跨四种 run route | 同时验证公开 `.mbti`、multi-provider activation、pre-run selection 与 backend matrix，而非只做包内自证明。 |

## 风险与待确认

- AR4 `RunMode::Fault` 与 Lockwire 三种 base `BackendMode` 语义不同；AR5 必须由 `RunnerBackendRoute` 显式记录 `Fault → Simulation/Replay + fault decorator`，不能给 Lockwire 增加 `FaultMode`。
- `OperationPermit` 当前只记录 runner ids；commissioning action 若复用该形状会把 runner 授权错误扩大到一次性动作，因此需要 breaking typed subject。
- old live adapters 缺 AR4 exact pin/permit，直接改目录会继续保留绕过路径；本任务应删除，真实 target adapter 在 AR7 重建。
- MoonECAT `count_slaves` 是 commissioning action，不得为了 backend matrix 测试塞进持续 `RunnerAdapter`；runner 应使用独立 protocol cycle。
- PROFINET 当前可无设备证明的是 fixture/replay bytes 与 normalization，不是 live AR/RT session；manifest/registration evidence 上限保持 `Compiled` 或 `ContractTested`。
- 历史文档可保留当时路径作为历史证据；normative/current docs、当前 backlog、active scripts/tests 和 generated interfaces 不得继续把 `fieldbus_core` 当作当前 owner。

## 实现目标

- `provider_contracts/`：typed manifest、binding normalization、immutable catalogs、runner/action registration 与 lifecycle tests。
- `profile_cia402/`：纯 profile state/contracts/protocol、typed profile identity/digest，删除 CoE binding。
- `provider_{canopen,modbus,zenoh}/`：迁移各自 binding/fixture/conformance owner。
- `provider_moonecat/`：CoE binding、scenario、LinkSession Nic adapter、持续 runner、`count_slaves` commissioning action、typed manifest。
- `provider_profinet/`：offline trace bridge、fixture runner registration、typed manifest。
- `compat/provider_composition_consumer/`：workspace 外 multi-protocol project、manifest/catalog order invariance、assignment activation 与 same-runner backend matrix。
- `lockwire/test/package_boundary/`、`scripts/check-package-boundaries.ps1`：拒绝 `fieldbus_core` member/import/source 与 provider→project/compiler 反向依赖。
- `moon.work`、README、architecture/current status、`TASKS.md`：更新 release units、当前能力和 AR5/AR6/AR7 blocker。
- 删除 `fieldbus_core/`、旧 provider harness scripts/CLI 与 active test inventory；不保留 re-export、Legacy/V2/deprecated alias。

## 来源

- `TASKS.md`，访问日期 2026-07-31：AR4 后 provider/workbench/live task 重映射与 no-live blocker。
- `docs/migration/architecture-reset.md` Phase 5，访问日期 2026-07-31：AR5 scope、删除项和完成信号。
- `docs/architecture/{module-dag,composition,runtime-and-link,conformance,workbench}.md`，访问日期 2026-07-31：module owner、typed manifest、RunnerAdapter/action、permit 与 evidence 规范。
- `docs/adr/0003-module-ownership-and-fieldbus-core-removal.md`，访问日期 2026-07-31：删除 `fieldbus_core` 且不留 re-export 的 accepted decision。
- `isoproject/{model,activation}/pkg.generated.mbti`，访问日期 2026-07-31：ProjectCompilationCatalog、RunnerOffer/Assignment、Activated/Runnable/Permit public seam。
- `lockwire/{runtime,backends,trace,fault}/pkg.generated.mbti` 与源码，访问日期 2026-07-31：backend registration、LinkSession、fixed decorator 与 matrix fixture。
- `fieldbus_core/` 全 19 个 active packages 与 71 个 tracked source/config files，访问日期 2026-07-31：迁移/删除 inventory。
- `MoonECAT/{hal,protocol}`、`profinet_master/simulation`，访问日期 2026-07-31：实际 protocol HAL、`count_slaves`/register cycle 与 offline replay fixture。
