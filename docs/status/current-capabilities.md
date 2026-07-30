# 当前能力基线

本页记录 **AR0 开始前代码提交 `d88edb94d818515dc16bb0481ce102f45cf8b0c6`** 的能力事实。它描述迁移前实现，不描述 `docs/architecture/` 的目标已经完成。后续状态变化必须更新提交锚点和证据。

## 总览

| 区域 | 当前已有 | 仍未闭合 / 不得声称 |
| --- | --- | --- |
| workspace | `lockwire`、`isocontract`、`concord`、`fieldbus_core`、`isoproject`、Workbench frontend、MoonECAT、PROFINET members | 目标 module DAG；`isocontent`、`isoconformance`、provider release split |
| Lockwire | clock/core/fault/link_session/sim/trace/scenario/resource；native/live C/FFI 与多目标 evidence tooling | 统一 `LinkBackend`；单一 `SimulationKernel`/`RunTrace`；删除 observe/os/hal/reactor/live_transport；真正端到端 zero-copy |
| protocol runner | MoonECAT `count_slaves` 同一 runner 的 sim/replay/fault 测试纵切 | 通用 `RunnerAdapter`；同一真实协议栈跨 sim/replay/fault/native 的端到端闭环；设备 evidence |
| object/protocol | `isocontract`、Concord protocol AST/choreo contract、多个 `ObserverBackend` consumer | 新封闭 GlobalProtocol AST；删除重复 contract steps；`isoconformance`；删除 ObserverBackend |
| project/workbench | project document、validation、library registry、run plan、runtime journal/stream、report/artifact bundle、shared API/server/frontend | 单一 ProjectInspection/ActivatedProjectRevision；三个 storage ports；typed-only client；四 read models；composition root 移出 isoproject |
| composition | E17 embedded manifest bundle catalog、project selection/provenance；provider harness descriptors | typed-first manifest；统一 BackendComposition；runner assignments；删除 text/source path/symbol identity |
| providers/profiles | CIA402/CANopen/Modbus、MoonECAT/PROFINET adapters 和 evidence packages 集中于 `fieldbus_core` | provider/profile owner 拆分；删除 `fieldbus_core` |
| live evidence | no-live readiness/plan/checker/handoff、Npcap interface inventory、host mock/descriptor | provider connected、runtime verified、真实 NIC/device timing、pcap/tshark、ThreadX board、互操作与认证 |
| TSN/time sync | clock primitive、sim fabric/priority/IRT 相关离线模型与计划 | IEEE 802.1AS/gPTP protocol engine、BMCA/port state、hardware timestamp、servo、真实 sync measurement |

## Lockwire 当前事实

- `lockwire/link_session/session.mbt` 已实现 `LinkSession`、fault plan binding、recording authority 等 Frame-first seam。
- `lockwire/link_session/adapters/adapters.mbt` 已有 recording/fault/replay 相关 adapter 组合，但尚未形成规范中的统一 lease-oriented `LinkBackend` trait 和固定 decorator pipeline。
- `lockwire/trace/trace.mbt` 已有 `Recording`；`lockwire/fault/fault.mbt` 已有 `FaultPlan`。
- `lockwire/observe`、`lockwire/os`、`lockwire/hal`、`lockwire/reactor`、`lockwire/live_transport` 和 plugin/smoke 包仍在 workspace，说明 breaking cleanup 尚未执行。
- native FramePool/copied-slot、Npcap/raw socket/UDP/pcap 和 STM32/ThreadX descriptor/handoff 工作提供了接口与审计证据，但没有证明 DMA、AF_XDP、完整 hot-path zero-copy、真实板级运行或设备互操作。

因此当前可称为若干局部 `Architecture Closed` 纵切，不能整体称为新架构的 `ContractTested` 或 `DeviceVerified`。

## 协议与 provider 当前事实

- `fieldbus_core/moonecat_link_session_adapter` 的 `run_count_slaves` 使用同一调用路径通过 sim、strict replay 和 fault tests，证明了一个有价值的组合纵切。
- `fieldbus_core` 仍拥有 CIA402 profile、CANopen/Modbus、MoonECAT/PROFINET adapter、provider harness/evidence 和 manifest asset；这正是目标架构要求拆除的过渡层。
- 多个 provider/profile 函数仍返回 `@protocol_ast.ObserverBackend`。
- CIA402 runtime adapter manifest 仍提供 canonical text；manifest asset 仍持有 `text`、`source_package_id`、`source_symbol`。
- live harness 明确把 `live_evidence_present` 保持为 false；这与 `TASKS.md` 的 Blocked evidence rows 一致。

## IsoProject 与 Workbench 当前事实

现有包已覆盖相当完整的离线/本地工作台表面：document preview/activate、project validation、library/manifest selection、run-profile read model、deterministic local runner、bounded stream、report/history、artifact bundle、typed response boundary、server 和 frontend。

但它们仍有以下过渡结构：

- library registry、protocol manifest text asset 和 provider-oriented selection 分散；
- compile/inspection/read model 尚未收敛为单一 `ProjectInspection`；
- runtime profile/backend placeholder 与最终 runner assignment 尚未按新模型替换；
- report、artifact、operator evidence/handoff 包存在多条近似 artifact/evidence 真相；
- composition/server/package ownership 尚未按目标 release boundary 拆分。

## 证据口径

截至此基线：

- `Compiled`：部分包/目标有构建与接口证据；
- `ContractTested`：部分 sim/replay/fault、codec、Hurl/lifecycle 纵切有自动测试；
- `LoopbackVerified`：部分 UDP/native loopback 有受限证据；
- `DeviceVerified`：Lockwire/MoonECAT/PROFINET 的统一 runner、真实 NIC/设备、802.1AS、ThreadX board 均未闭合。

`TASKS.md` 中所有 live/device/pcap/timing/board rows 继续保持 `Blocked`，直到提供对应环境和可审计工件。

## 状态来源

- `moon.work`
- 公开 `pkg.generated.mbti`
- `lockwire/link_session/`
- `lockwire/trace/`
- `lockwire/fault/`
- `fieldbus_core/moonecat_link_session_adapter/`
- `fieldbus_core/cia402_scenario_loop/`
- `fieldbus_core/protocol_adapter_manifest_asset/`
- `fieldbus_core/moonecat_master_harness/`
- `isoproject/workbench_*`
- `TASKS.md`
