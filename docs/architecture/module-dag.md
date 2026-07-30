# 模块依赖 DAG

## 目标依赖

```text
isocontent
  ├─> isocontract
  │     └─> concord
  │            ┐
  └────────────┼─> isoconformance <─ lockwire trace API
               │
isoproject ────┘  (只依赖纯 contract/protocol/content 接口)

lockwire  (不依赖 isocontract/concord/isoproject/provider)

provider_moonecat ─┐
provider_profinet ─┼─> provider contracts + isoproject ports + lockwire
other providers ──┘

workbench_api
  ├─> workbench_server / composition root
  │      ├─> isoproject application
  │      ├─> isoconformance
  │      ├─> lockwire
  │      └─> providers
  └─> frontend
```

图只表达允许方向，不要求所有模块直接依赖箭头终点。

## 模块职责

| 模块 | 拥有 | 禁止拥有 |
| --- | --- | --- |
| `mokomoking2501/isocontent` | canonical bytes、content digest、domain separation | project、protocol、provider、storage、JSON domain schema |
| `isocontract` | logical object schema/constraint/authority/validity | wire address、trace matcher、provider |
| `concord` | GlobalProtocol、projection、static lint | link I/O、对象值真相、provider |
| `isoconformance` | trace + contract/protocol verdict | execution、NIC、fault injection |
| `lockwire` | transport/time/order/fault/scenario/trace/backend | PDO/SDO/WKC、profile、project、MPST |
| `isoproject` | document/revision/inspection/activation/plan/ports | concrete provider、composition root |
| provider | protocol implementation、binding、manifest、runner/action registration | project truth、generic Lockwire semantics |
| `workbench_api` | typed wire contract/client | provider/runtime implementation |
| server/root | composition、storage adapters、application hosting | duplicated domain compiler |
| frontend | interaction and read-model state | domain truth、generic JSON dispatch |

## 删除项

- 删除 `fieldbus_core`；其 profile、provider、adapter、assurance 内容迁回各自 owner。
- 删除 `profile_core` 设想；profile 是独立领域模块。
- 删除 `lockwire/observe`、通用生产 `os/hal/reactor`、平行 trace/fault executor。
- 删除 IsoProject 中的 provider implementation selection 和 composition root。
- 删除 production facade 中的 package inventory、source scanning、self-proof reports。

## 外部兼容验证

workspace 内部实现不得作为唯一兼容性证据。每个发布 seam 使用 workspace 外 consumer fixture，依据：

- 公共 `.mbti`；
- Moon SemVer；
- 显式 interface version；
- canonical wire fixtures。

实验阶段不提供 `V2`、`Legacy`、compatibility alias 或 `#deprecated` 迁移层。一个迁移任务必须加入 replacement、迁移全部消费者、删除旧接口并通过审计。
