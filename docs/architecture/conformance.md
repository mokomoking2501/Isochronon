# Object Contract、Concord 与一致性

## isocontract

`isocontract` 只描述单个逻辑对象：

- typed `ValueSchema`；
- value/transition constraints；
- producer/consumer authority；
- freshness、timeout 和 validity；
- lifecycle 与 command/query/event 语义。

它不包含 wire payload、frame offset、PDO/SDO mapping、trace event matching 或 provider identity。

## Concord

Concord 描述多个角色之间的 conversation/control flow。`GlobalProtocol` 是持久和静态分析的唯一协议真相；moonchor 是可选执行实现，不再保存第二份 contract step。

目标 `GlobalProtocol` 是封闭 AST：

```text
Send
Choice
Rec
Continue
Timeout
Fault
Parallel
```

`LocalProtocol` 必须从 global projection 派生。静态检查覆盖 role、knowledge of choice、递归守卫、continue target、timeout/fault recovery 和 parallel independence。

`Interaction` 使用 typed role ID 与 contract ID。协议 AST 只引用对象契约，不复制其 value schema。

## Profile

profile 是独立领域模块。CiA 402 profile 拥有唯一的 state machine、transition rule、object contract 和 reusable protocol assets；CANopen/CoE provider 分别拥有 wire binding。不得建立 `profile_core` 或把 profile 放入 Lockwire。

`ResolvedObjectBinding` 把逻辑 object contract 映射到 provider/protocol address、codec 和 observation normalization。语义与 binding 可独立版本化。

## isoconformance

`isoconformance` 是纯判定模块，依赖：

- `isocontract`
- `concord`
- Lockwire trace schema/read interface

它消费 normalized RunTrace facts，输出 typed `ConformanceVerdict` 和 evidence references。它不执行 provider、不打开链路、不注入 fault。

删除 `ObserverBackend`。provider 在运行边界把 wire observation normalization 成 typed object/interaction facts；checker 对这些事实和原始 trace provenance 做判定。

## 静态与动态边界

- 静态：schema、AST、projection、lint、binding type-check、capability resolution；
- 动态：RunnerAdapter、Lockwire backend、trace recording；
- 判定：isoconformance 对 terminal/incomplete trace 给出相应 verdict；
- 展示：Workbench/read model 投影 verdict，不重新执行 checker。

`GlobalProtocol` 的存在价值是持久化、跨实现的协议真相；moonchor 的价值是执行。两者不能互相冒充。
