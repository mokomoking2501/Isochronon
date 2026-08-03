# 组合与 Provider

## BackendComposition

最终 composition root 显式构造一个不可变 `BackendComposition`。它保留三个语义不同的 subcatalog：

1. implementation catalog：backend、runner、commissioning action registration；
2. manifest catalog：provider-owned typed protocol/asset descriptors；
3. assignment catalog：按 project/revision 把已解析任务和角色分配给 runner。

三者共享一个 positive generation 和 composition digest，但不得混成一个“provider config”对象。

`ProjectCompositionResolution` 记录 project requirement 到 registration/manifest/assignment 的精确匹配。声明顺序不影响结果或 digest；输入 collection 必须 defensive copy；duplicate、ambiguous、missing、unconsumed selected entry 一律拒绝。

## Registration

生产 composition 使用显式不可变 registration/catalog：

- 不使用 global init；
- 不动态扫描插件或 source tree；
- 不读取工程给出的任意路径；
- 不从 `source_package`、`source_symbol` 或文本 manifest 动态解析执行入口；
- 不在 active session 期间热切换；
- 不提供声称能力但返回 unsupported 的生产 fallback。

host mock 只能在测试 composition 中注册；其 registration 不能携带 live claim、grant 或 self-verified field。

## Provider-owned manifest

provider manifest 是 typed-first immutable value。canonical bytes、`ContentDigest` 和 wire DTO 由 typed value 派生。不得把 embedded text round-trip、source path 或 source symbol 当作身份。

manifest identity 与 provider identity 是显式 typed identity；version/revision/digest 独立。工程只声明 `ProjectDependencies` 和资产要求，不能引用实现文件或动态入口。

provider bundle digest 必须覆盖 manifest pin 以及实际 binding、runner execution requirements、action
effect/operation shape；仅覆盖 entry id 不足以固定执行实现。raw registration 只暴露
metadata，执行能力由 catalog 在核对 activated provider manifest/profile pin 后生成的
selected registration 持有。额外未选 bundle 不参与该 selection，也不得改变已选
bundle digest。

static `BackendRegistration` 与 per-run `ResolvedBackendBinding` 必须分离。后者固定 exact implementation、interface、config、filter/tool/DLL identity 和 digest；`RunnableRevision` 同时 pin selected provider operation requirements digest 与 resolved binding digest。provider 不再重复保存 `RunnerBackendRoute[]`。

## Runner assignment

assignment 在 activation 时解析并冻结，结构上至少引用：

- activated revision；
- application deployment；
- task binding；
- protocol role binding；
- runner registration pin；
- resolved link plan；
- run profile plan pin。

一个 project 可以组合多个 protocol/provider/runner。assignment 是 N 对 N 的已解析结果，不是 `RunProfilePlan` 的重复副本。

## Commissioning

`CommissioningAction` 与持续 `RunnerAdapter` 分离。`inspect-bus-identity`、device scan 等 action 只有在显式选择、获得 `RunPermit` 并满足目标能力时执行；它们不属于 Lockwire，不隐式决定持续 runner，也不因离线 sim/replay 结果产生 live claim。MoonECAT 历史 `count_slaves` 根 action 已由 AR7M2/M3 的 typed ordered identity operation 取代。

## Release boundary

目标 release units：

- `isocontent`
- `isocontract`
- `concord`
- `isoconformance`
- `isoassurance`
- `isoproject`
- `lockwire`
- stack-owned integration，例如 `MoonECAT/isochronon_provider`、`profinet_master/isochronon_provider`
- `workbench_api`
- `workbench_server`
- frontend

根 facade 只暴露少量 use-case API。删除 package id/name/scope inventory、浅 re-export 和生产 source scanning。

CANopen、Modbus 和 Zenoh integration 同样位于各自 stack module。实验阶段迁移不保留根 `provider_*` compatibility re-export。

## 当前组合根

`workbench_server/composition` 是当前 executable composition root：

- 默认 project 含 MoonECAT/CiA 402 与 PROFINET 两个 protocol/provider requirement；
  selected offline preset 只把 PROFINET deployment 分配给 runner，MoonECAT
  `inspect-bus-identity` 是独立 revision-bound operation composition，不是 runner；
- MoonECAT composition 从 stack-owned `DeviceProfile`/instance binding 和
  `ProjectRevisionRecord` exact selected profile/manifest pin 构造，operation、result
  schema、capture filter、policy、ordered topology 与 closure 共同进入 digest；
- provider catalog 同时含一个合法但未选的 Modbus bundle，用来证明选择只受 exact
  activated binding 影响；
- application 只接收 immutable catalog/factory/evaluator registration，不直接导入
  concrete provider；
- start 之前完成 runner selection、Lockwire configuration 和 prepare；任一步失败
  都清理此前已准备 adapter；
- active session 不重新解析 catalog，也不因 project replacement 改变 composition；
- Host read model 只报告该组合根已注册/已选择的静态事实，不把 registration 提升为
  connected、runtime verified 或 live evidence。
