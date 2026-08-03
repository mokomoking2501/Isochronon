# AR7M3 根 MoonECAT Provider 组合迁移调研

## 范围

- 任务：根 composition 与全部 root consumer 切换到
  `mokomoking2501/MoonECAT/isochronon_provider`，用 immutable
  `ProjectRevisionRecord` 固定 exact selected MoonECAT device profile closure，并删除
  `provider_moonecat`。
- 运行阶段：no-live composition/activation/storage/consumer migration。
- 非目标：不打开 NIC、不启动 capture、不连接从站、不执行
  `inspect-bus-identity`、不产生 assessment/claim，也不恢复旧 `count_slaves` 或周期
  runner。

## Existing Implementation Survey

| 来源 | 迁移前事实 | 处理 |
| --- | --- | --- |
| `provider_moonecat/provider.mbt` | 根包同时拥有 CoE/CiA 402 normalization、四 backend 伪周期 runner、`count_slaves` string receipt action 和 concrete `RunnerBackendRoute[]`。 | 删除。AR7 已拒绝 route duplication、string facts 和把 identity action 混入 runner。 |
| `MoonECAT/device_profile` | AR7M1 已提供 bounded embedded ESI candidate → preview → activate、multi-model catalog、optional serial、`DeviceProfilePin` 与 `ProviderDeviceInstanceBinding`。 | 直接消费公开 `.mbti`；根不解析 EtherCAT XML 字段，不扫描路径。 |
| `MoonECAT/isochronon_provider` | AR7M2 已提供 typed `inspect-bus-identity`、ordered topology、policy/result/effect/echo、provider capture filter 与 assurance decoder；明确不是 cyclic runner。 | 作为唯一 MoonECAT provider owner；根只组合公开 typed values。 |
| `isoproject/storage/ProjectRevisionRecord` | AR7A2 已把 activation 解析出的 object/protocol/profile/provider manifest exact pin 持久化为 canonical selected asset closure，并在 runnable promotion 前复核。 | 不新增第四个 storage port；把 MoonECAT `DeviceProfile` 投影为 generic `ProfileRequirement/ProfileOffer`，自然进入既有 record closure。 |
| `workbench_server/composition` | 默认 project 同时运行 MoonECAT 与 PROFINET assignment，application 通过旧 `ProviderBundleCatalog` 选择两个 runner。 | 默认工程仍能声明 protocol 组合，但 selected offline preset 只执行仍有 owner 的 PROFINET fixture；MoonECAT identity 作为独立 pre-run/verification operation composition。 |
| `compat/provider_composition_consumer` | workspace 外 fixture 直接导入旧根包，运行四 backend runner 和 `count_slaves` action。 | breaking 重写为只从根 composition 公共 `.mbti` 读取 stack-owned package/operation/schema/filter/policy/topology/profile closure，并验证 offline runner 仍可终止。 |

## Abstraction And Interface Proposal

根 composition 新增窄 `MoonEcatIdentityComposition`，只负责把已经由各 owner 建立的
typed value 绑定到同一个 revision：

```text
MoonECAT DeviceProfileCatalog
  -> ActivatedDeviceProfile
  -> ProviderDeviceInstanceBinding[] (ordered physical position)
  -> Project ProfileRequirement/ProfileOffer
  -> ActivatedProjectRevision
  -> ProjectRevisionRecord exact profile + provider manifest pins
  -> MoonEcatIdentityComposition
       package / operation / result schema
       capture filter / policy / expected topology
       selected profile requirement ids + digests
       domain-separated composition digest
```

组合构造必须逐项核对：

- binding 的 device/role 确实属于 record 中的 canonical `ProjectDocument`；
- profile requirement 被 application 消费，并与 activated profile、binding pin、
  persisted selected profile pin 精确一致；
- stack-owned assets 派生的 provider manifest 与工程 requirement、persisted provider
  manifest pin 精确一致；
- ordered topology 连续且无重复 device/role/station；
- record 中不存在未消费的 selected MoonECAT device profile；
- returned arrays defensive copy；额外合法但未选的 ESI candidate 不改变 closure 或
  digest。

`ProjectDocument` 仍只保存 generic requirement identity/revision/digest，不新增 vendor、
product、SII、PDO、mailbox、physical position 或 capture BPF 字段。具体 EtherCAT 值只在
composition root 调用 stack-owned type 时出现。`inspect-bus-identity` 的执行、permit、
lease、capture、artifact、verifier 和 assessment 继续由 AR7B3 承担。

## 实现与验证记录

- `workbench_server/composition/moonecat_identity.mbt`：exact closure resolver、typed
  composition digest 与 embedded no-live declared fixture；fixture 只证明 composition，
  不是现场 ESI/live identity evidence。
- `workbench_server/composition/default.mbt`：MoonECAT profile/manifest pin 进入 project
  compiler 与 `ProjectRevisionRecord`；offline selected preset 不再注册 MoonECAT 周期
  runner。
- 删除 `provider_moonecat`、迁移 external consumer、package-boundary oracle、provider
  contract script 与 current docs；不保留 alias/re-export/deprecated surface。
- provider composition contract v2 同时输出 bundle catalog、MoonECAT identity
  composition、provider manifest 和 exact selected profile digest；runner artifact 仍只
  来自 selected PROFINET offline runner，MoonECAT operation 不伪装为周期 runner。

fresh-eyes audit 首轮发现并修复：

- stack-owned manifest digest 最初未覆盖 operation result schema、capture filter 和
  verification policy，现使用独立 content domain 将 package/provider/manifest、
  operation/schema/filter/policy 和去重后的 exact profile asset closure 全部纳入摘要；
- 两个物理 device instance 复用同一 activated profile 时最初被当作重复 profile
  selection 拒绝，现 profile closure 去重而 ordered binding/topology 仍逐实例进入摘要；
- Hurl replacement fixture 仍使用旧 `cia402`/`moonecat.typed` pin，现改为 exact
  stack-owned profile/manifest pin；删除伪 MoonECAT runner 后 journal 不再溢出，Hurl
  断言同步为单 selected runner 的 `dropped_before_cursor == 0`。

最终审计 `PASS`，Critical/High/Medium/Low 均为 0。验证：

- `moon check --target all`：`PASS`，52 个 nested 既有 warning、0 error；
- root `moon test --target all`：wasm/wasm-gc `3005/3005`、JS `3006/3006`、
  native `3151/3151`；
- composition/package-boundary/verification-kit 四目标分别 `10/10`、`22/22`、
  `35/35`；
- external composition workspace 全量四目标：wasm/wasm-gc/JS `2989/2989`、
  native `3135/3135`；external consumer targeted 四目标各 `2/2`；
- provider composition contract/check `PASS`，provider `2`、runner `1`、typed
  provider operation `1`、`executes_live_io=false`；
- localhost lifecycle port 8997：Hurl `20/20`、typed client、deterministic frontend
  gzip、server stop `PASS`；
- targeted `moon fmt --check`、public `.mbti`、PowerShell AST、strict no-newline
  JSON、Markdown relative links、source retirement scan、`git diff --check` 均
  `PASS`。

## Evidence Boundary

本任务所有 fixture 的 `live_verified` 仍为 false。没有枚举或打开接口，没有加载
Npcap/Wireshark DLL/tool，没有发送 EtherCAT frame，没有连接设备，也没有生成 pcapng、
timing、assessment、claim 或 grant。AR7V/E5V 等真实 evidence row 不因本任务解除。
