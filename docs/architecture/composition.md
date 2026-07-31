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

host mock 只能在测试 composition 中注册，且 evidence level 不得高于其实际证明。

## Provider-owned manifest

provider manifest 是 typed-first immutable value。canonical bytes、`ContentDigest` 和 wire DTO 由 typed value 派生。不得把 embedded text round-trip、source path 或 source symbol 当作身份。

manifest identity 与 provider identity 是显式 typed identity；version/revision/digest 独立。工程只声明 `ProjectDependencies` 和资产要求，不能引用实现文件或动态入口。

provider bundle digest 必须覆盖 manifest pin 以及实际 binding、runner route、action
effect/route shape；仅覆盖 entry id 不足以固定执行实现。raw registration 只暴露
metadata，执行能力由 catalog 在核对 activated provider manifest/profile pin 后生成的
selected registration 持有。额外未选 bundle 不参与该 selection，也不得改变已选
bundle digest。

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

`CommissioningAction` 与持续 `RunnerAdapter` 分离。`count_slaves`、device scan 等 action 只有在显式选择、获得 permit 并满足目标能力时执行；它们不属于 Lockwire，不隐式决定持续 runner，也不因离线 sim/replay 结果提升 live evidence。

## Release boundary

目标 release units：

- `isocontent`
- `isocontract`
- `concord`
- `isoconformance`
- `isoproject`
- `lockwire`
- provider modules，例如 `provider_moonecat`、`provider_profinet`
- `workbench_api`
- `workbench_server`
- frontend

根 facade 只暴露少量 use-case API。删除 package id/name/scope inventory、浅 re-export 和生产 source scanning。
