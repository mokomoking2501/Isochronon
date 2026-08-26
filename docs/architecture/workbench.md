# Workbench 与应用端口

## Headless use cases

以下能力必须在无 UI 条件下可用：

- project document import/export；
- inspection、preview、activate、replacement；
- execution prepare/start/poll/cancel；
- conformance evaluation；
- report/artifact projection；
- project/run/artifact lifecycle；
- host discovery 和 commissioning request construction。
- VerificationRun/ProductionRun admission、capture 和独立 verifier orchestration。

Workbench server 组合这些 use case；frontend 只调用 `workbench_api`。

## 分离的动作

- `HostDiscoveryAction`：读取主机接口、权限和设施事实；
- `CommissioningAction`：一次性 scan、identify、read/write commissioning；
- `RunnerAdapter`：持续执行 task/session。

三者 effect、permit、lifecycle 和 assurance scope 独立。Host discovery 不证明设备连接；commissioning 成功不隐式选择 runtime runner。

`VerificationRunApplication` 属于 IsoProject application layer，CLI 与 Workbench 直接调用同一入口。server 不 spawn provider CLI。ProductionRun 必须同时满足 exact `AssuranceGrant` 与 one-time `RunPermit`；VerificationRun 可以在无既有 claim 时由 permit bootstrap。

## Shared API

`workbench_api` 提供 typed DTO、request/response codec 和 client。禁止：

- runtime endpoint manifest；
- schema-name string dispatch；
- generic endpoint decode switch；
- frontend 自行猜测 JSON shape；
- provider package直接导入 frontend。

core validated object 与 wire DTO 分离。所有 persistent payload 采用 versioned strict codec 和 canonical JSON。

## Read model

Workbench core 只维护六个 framework 顶层 read model：

- Project
- Run
- Artifact
- Host
- Verification
- Production Admission

每个 read model 显式携带适用 pin。Validation、Libraries、Protocols、Profiles 是 Project read model 的投影；Tasks、Diagnostics、Objects 是 Run 投影；Reports、Timeline、Evidence 是 Artifact 投影；Interfaces/Permissions 是 Host 投影。

provider-specific detail 不扩张 core mutable truth。composition root 可以注册 bounded typed
extension；当前 EtherCAT extension 是独立 aggregate route，包含 Bus/Topology、Profile/Mapping、
Commissioning、Run/Stop、PDO、SDO/OD、Diagnostics、DC/Timing、Capture/Evidence。它由 application
在每次读取/动作时比较 registered revision 与 current active `ProjectRevisionRecord`；不匹配时
`active_project_selected=false`，所有 action 必须 disabled。

read model 不能重新编译 project、重新运行 conformance、签发 claim 或提升 assurance。

Workbench 必须分别显示 configured、permit、capture、run、assessment、claim、grant 和 artifact，禁止合成全局 `verified` 绿灯或提供绕过 admission 的 override button。provider-specific detail 只能经编译期注册的 bounded projection 展示；frontend/core 不解析 EtherCAT/PROFINET。

## Composition root

composition root 不属于 `isoproject`。`workbench_server` 或专用 executable 显式导入 provider，构造 `BackendComposition` 和 storage adapters，然后注入 headless application。

发布边界至少分为 `workbench_api`、`workbench_server` 和 frontend。前后端共享 typed contract，但不共享可变状态或 provider implementation。

## AR6/AR7B3/AR7C/E5V 当前实现

- `workbench_api` 不依赖其他 `mokomoking2501/*` owner package，只公开 Project、
  Run、Artifact、Host、Verification DTO 与逐 route codec；
- `workbench_server/application` 依赖 owner contracts 和 provider-neutral
  `provider_contracts`，不导入具体 provider/profile；
- `workbench_server/composition` 显式注册 MoonECAT、PROFINET 和额外未选 Modbus
  bundle，并为默认双协议工程构造 exact assignments、backend catalog 与
  conformance evaluator；ECAT2-R3 另把 final MoonECAT full-run candidate 注册为 provider-specific
  typed extension，但默认 active 工程不选择该 revision；R3B1的exact no-live operation/CLI仍是
  独立headless entry。R3B2通过显式pre-listen composition selector安装同一exact revision和
  server-owned launch closure，client只提交typed intent与expected pins，不能提交permit/grant；
- `workbench_server/cmd/main` 只接受 `127.0.0.1`，拒绝 wildcard/remote bind，提供
  localhost HTTP lifecycle 和确定性 gzip frontend；`--composition`只接受唯一的`default`或
  `moonecat-full-run-verification`值，verification selector与historical evidence snapshot互斥；
- `isoproject_workbench_frontend` 只依赖 `workbench_api`，response 先读 text，再由
  route-specific typed decoder 写入状态；EtherCAT panel 只提交 opaque digest/typed intent，
  不解码 PDO/SDO payload。`Run EtherCAT Verification`完成后同时刷新EtherCAT action response和
  唯一Verification read model；R3B2已由Edge extension实际完成browser load/click验收，而非以
  Hurl/Node替代。E5VBV又在fixed accepted snapshot上完成desktop/mobile visual验收；该button的
  disabled、`aria-disabled`和blocked reason由typed `EtherCatVerifyRun` action同步，default blocked
  surface不可点击，explicit special composition的enabled path保持可用。

session start 后 composition、Runnable 和 selected adapters 都冻结。project
replacement 可为下一次运行替换 active revision，但不能改变当前 session。Run stream
保留 8 条 read projection 并返回 cursor/drop 事实；persistent journal 不因此截断。
每条 adapter/configuration/contribution 都固定 deployment、task binding、protocol role
和 collision-safe assignment session identity；同一 provider 可合法服务多条 exact
assignment，不能用 provider id 代替 assignment identity。cancel 走 provider
`cancel → cleanup` 并只生成一个 incomplete artifact。terminalization 是可重试的
pending intent：已取得的 contribution、cleanup 和 provider lifecycle event 不重复；
唯一 staged terminal event 与 artifact 在 storage adapter 内原子提交。

Host 当前只投影 composition/provider 和 listener 事实，所有 NIC/device/pcap/tshark/
802.1AS/live 字段为 false；host discovery 和 commissioning application 纵切仍是独立
后续任务，不能由静态 registration 冒充。

AR7B3 的 Verification read model 独立投影 authorization、execution terminal、
assessment、claim 和 frozen execution stage records；默认值是 `not-observed`。Workbench
application 的执行方法与 CLI helper 都依赖同一 `VerificationRunEntryPoint`，server route
只读取 projection，不接收 provider executable、permit override 或 signing key。

R3B2的`EtherCatVerifyRun`与Production `StartRun`是两个不同purpose。special composition只在
listen前安装零`RunnerAssignment`的operation-only revision；application核对active revision、
runnable/operation/target、registration、runner idle、one-time request和process-wide session
freshness后，才调用server closure。launch之前失败返回`executed=false`；已产生terminal bundle但
registration/freshness不满足时返回failed且`executed=true`并保留session/bundle，不能通过失败形状
隐藏已经发生的执行。project replacement后该action失效，运行期间不能热切换program/backend。

AR7C 增加独立 `ProductionAdmissionReadModel` 与只读
`GET /api/production-admission`。它分别显示 receipt、grant、selected claim digests、
consumed permit 和 exact pre-run binding/configuration/target；默认值为 `not-observed`。
Workbench application 只能观察 headless gate 已产生的 validated result。API 不定义
production admission request、claim selector、permit construction 或 override codec，
对该路径的 POST 不存在。

E5V 将 AR7VF/AR7C 已接受的固定现场 graph 作为 deployment-owned immutable
snapshot 投影，而不是再次执行 live operation。`workbench_server/e5v_evidence` 只从
固定 file CAS 重开 exact bundle、authorization、四份 evidence、两个 assessment、
两个 claim 和 historical grant；同时重新验证 direct references、canonical digest、
claim trust、grant 派生及 Lockwire trace/pcap correlation。server 启动只接受闭集
`--evidence-snapshot none|ar7vf-fixed`，不接受路径、digest、latest selector 或上传内容。

Verification read model breaking 升为 v3，增加 bounded `evidence_artifacts`、
`interface_evidence`、`capture_evidence` 和 `related_grants`。historical grant 显式保留
issued/expiry，只表示相关历史工件；固定 snapshot 启动时 Production Admission 仍为
`not-observed`。HTTP 仍只有 GET projection，不存在 load、rerun、sign、admit 或 override
route；切换只能发生在 server/run 启动前。

AR7 的 VerificationRun、capture、claim/grant 和 pre-run-only switching 见 [真实 Backend、验证运行与 Assurance](real-backend-and-assurance.md)。
