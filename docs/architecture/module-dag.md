# 模块依赖 DAG

## 目标依赖

```text
isocontent
  ├─> isocontract
  │     └─> concord
  │            ┐
  └────────────┼─> isoconformance <─ lockwire trace API
               │
isoproject core ┘  (只依赖纯 contract/protocol/content 接口)

isoassurance ──> isocontent + signature/trust contract
                 (不依赖 project/protocol/capture/filesystem/Workbench)

isoproject application ──> isoproject core + isoassurance contracts

lockwire  (不依赖 isocontract/concord/isoproject/provider)

profile_cia402 ──> isocontract + concord + isocontent

MoonECAT/device_profile ──> MoonECAT/engineering/device_description
MoonECAT/engineering/configuration_tool (optional)
  ──> engineering/device_description + engineering/sii + engineering/eni

MoonECAT/coe ──> MoonECAT/mailbox ──> MoonECAT/datalink
MoonECAT/{foe,eoe,soe,aoe,voe} optional delivery packages ──> MoonECAT/mailbox
MoonECAT/network_plan
  ──> engineering/eni + device_profile + datalink + mailbox + coe
      + typed project/link requirements
MoonECAT/main_device
  ──> main_device/link_port + network_plan + datalink + mailbox + coe
MoonECAT/isochronon_provider
  ──> provider_contracts + network_plan + main_device + main_device/link_port + lockwire
profinet_master/isochronon_provider -> provider_contracts + PROFINET stack + profile(按需)
stack-owned other integrations ────> provider_contracts + owning protocol stack

provider_contracts ──> normalization contracts + isoproject activation ports
                       + lockwire runtime/trace

workbench_api
  ├─> workbench_server / composition root
  │      ├─> isoproject application
  │      ├─> isoconformance
  │      ├─> isoassurance application ports
  │      ├─> lockwire
  │      └─> providers
  ├─> fixed_npcap_target -> Lockwire native binding + fixed host tools
  │      ├─> AR7V identity composition
  │      └─> full-run guarded entry（V1C）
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
| `isoassurance` | policy、assessment、scoped signed claim、revocation/supersession、grant、trust verification | protocol/capture/filesystem/project/Workbench/NIC/private-key implementation |
| `lockwire` | transport/time/order/fault/scenario/trace/backend | PDO/SDO/WKC、profile、project、MPST |
| `isoproject` core | document/revision/inspection/activation/plan/ports | concrete provider、composition root |
| IsoProject application | VerificationRun lifecycle、ProductionRun exact claim graph/grant/permit admission | concrete provider、NIC/tool/private-key implementation |
| profile | reusable state/contract/protocol semantic assets + typed manifest | wire address、runner、Lockwire |
| `provider_contracts` | binding normalization、typed bundle catalog、runner/action selection contract | concrete protocol、global registry、dynamic loading |
| protocol stack device-description engineering | bounded ESI/SCI bundle、candidate activation；ESI companion closure explicit、SCI fixed/self-contained with exact matching ESI pin | SII/ENI model、active execution、project truth、arbitrary path loading、runtime plan mutation |
| protocol ENI document | bounded ETG.2100 document/candidate activation；preserve full selected closure | Configuration Tool、Network Plan Compiler、live I/O、active plan mutation |
| optional protocol Configuration Function | exact device-description、optional SII、engineering intent→ENI generation | MainDevice execution、live observation as mutable config、direct ESI/SII→runtime plan |
| protocol Network Plan Compiler | activated ENI + exact project/profile/link requirements→immutable runtime plan；聚合 lower-owner plan fragments | XML file I/O、live I/O、复制 datalink/mailbox/CoE DTO、active plan mutation |
| protocol stack core | wire/protocol/state-machine implementation、plan consumption、typed protocol facts | project truth、backend open/close、generic trace/fault/time/file semantics |
| stack-owned provider integration | binding、manifest、execution requirements、Lockwire adapter、runner/action、result normalization、assurance decoder | protocol-core implementation、engineering compiler、project truth、generic Lockwire semantics |
| `workbench_api` | typed wire contract/client | provider/runtime implementation |
| server/root | composition、storage adapters、application hosting | duplicated domain compiler |
| fixed host target integration | exact host interface/loader/tool pins、no-open observation/preflight、resolved backend resources | protocol state/PDO/SDO/WKC、profile/object semantics、permit/claim、project path、在preflight中open/capture/transmit |
| frontend | interaction and read-model state | domain truth、generic JSON dispatch |

## 删除项

- 删除 `fieldbus_core`；其 profile、provider、adapter、assurance 内容迁回各自 owner。
- 删除 `profile_core` 设想；profile 是独立领域模块。
- 删除 `lockwire/observe`、通用生产 `os/hal/reactor`、平行 trace/fault executor。
- 删除 IsoProject 中的 provider implementation selection 和 composition root。
- 删除 production facade 中的 package inventory、source scanning、self-proof reports。
- 根 `provider_moonecat` 已在 AR7M3 迁入 `MoonECAT/isochronon_provider` 后直接删除；
  `provider_profinet` 等迁入各自 stack owner 后同样直接删除，不保留 compatibility re-export。
- MoonECAT P7（nested `f51963f`）已删除 `device_profile -> runtime` 依赖倒置、public legacy
  `runtime.Runtime` 与 production `EtherCatEsmSession` 双 executor，以及 `hal.Nic.open_/close`、
  MoonECAT Clock/FileAccess/FramePool/ZeroCopy lifecycle。MainDevice 只接受 caller-owned
  already-running link port；这些旧入口不得在后续任务恢复。
- MoonECAT `mailbox` 不再聚合 SII/FMMU 与 CoE/FoE/EoE/SoE；DLL mailbox、Base CoE 和 optional
  application protocol pack 分包并由运行前 selected catalog 组合。
- MoonECAT 不再把 online configuration 与启动 network observation 合并为 `scan` truth；Base 选择
  ENI reading，现场读取只产生 typed observation/diff。

## 外部兼容验证

workspace 内部实现不得作为唯一兼容性证据。每个发布 seam 使用 workspace 外 consumer fixture，依据：

- 公共 `.mbti`；
- Moon SemVer；
- 显式 interface version；
- canonical wire fixtures。

实验阶段不提供 `V2`、`Legacy`、compatibility alias 或 `#deprecated` 迁移层。一个迁移任务必须加入 replacement、迁移全部消费者、删除旧接口并通过审计。
