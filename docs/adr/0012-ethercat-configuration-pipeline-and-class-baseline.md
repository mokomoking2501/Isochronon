# ADR-0012：EtherCAT 配置流水线与 Class B baseline

## Status

Accepted — 2026-08-24

本 ADR 部分取代 ADR-0011 把产品直接固定为 Master Class B、把 ESI/SII/ENI 一次编译为
runtime plan、以及同时选择 online scanning 与 ENI import 的决定；ADR-0011 的
MainDevice/provider/Lockwire owner、already-running link port 和 cleanup-before-evidence 继续有效。

## Decision

1. ETG.1500 D(R) 1.0.2 的 Master Class B v1.0.0 只作为
   `Base MainDevice Closure` 的最低 versioned implementation baseline。Isochronon/MoonECAT
   framework 不预先自我分类为 Class B；具体 release/device 的 class、conformance 和 certificate
   分别按 exact target 与 evidence 决定。
2. feature 301 选择 **ENI reading**，不选择 online configuration。MainDevice 启动时的
   topology/identity/config/EEPROM observation 只履行 302/303/305 和 commissioning，不能生成、
   修补或替换 ProjectRevision、ENI 或 active plan。
3. 配置链分成两个不可混用的模块：可选 `EtherCAT Configuration Function` 从 exact
   ESI/SCI、optional SII 和 engineering intent 产生 ENI；必需 `EtherCAT Network Plan Compiler` 从 activated
   ENI 和 exact project/profile/link requirements 降低为 immutable `EtherCatNetworkPlan`。
   MainDevice 只消费 plan，不解析 ESI/SCI/SII/ENI。
4. `engineering/device_description` 用一个 bounded `DeviceDescriptionBundle` interface 持有
   distinct ESI/SCI variants。ESI 可带 explicit digest-pinned companion closure；SCI 是 fixed、
   self-contained configuration，但 bundle 仍必须声明 exact matching ESI pin；SCI 不能作为 ESI
   alias 或 runtime truth。
5. `network_plan` 聚合 `datalink`/`mailbox`/`coe` owner 定义的 immutable plan fragments，并固定
   ENI Ethernet envelope（含 optional EtherType 缺省为 pinned 0x88A4）、InitCmd/Cyclic/ProcessImage 全序和语义、feature 1201 CopyInfo graph、expected WKC、retry/validate/
   deadline、protocol InitCmd capability 与 link compatibility。未选择 optional protocol/task 的
   ENI 可以 parse，但 activation 必须 fail closed，不能静默跳过。
6. 当前 legacy Device Emulation path 与 ETG.1500 feature 103 相反地设置 Error Indication Ack，
   因此当前 capability 降级为未闭合；final MainDevice replacement 必须在 device-emulation plan
   为 true 时所有 normal/error/cleanup path 都禁止该 Ack，并删除旧 public helper/claim。
7. ETG.1500 feature 1201 Slave-to-Slave Communication 是 Base Required。Network Plan Compiler
   必须验证 ENI `CopyInfo` source/destination/size/ownership；MainDevice 只在完整有效 input snapshot
   后把 copy 写入下一 output image，最长两 cycle，并复用普通 output 的 safe/effect/permit gate。

## Consequences

- `engineering/configuration_tool`/full SII online configuration 是 optional engineering track，
  不阻塞 ENI-driven Base；Feature 305 EEPROM read state machine仍是 Base Required。
- `network_plan` 与 `main_device` 分成两个独立迁移任务；006B–006E 是 final package 内部状态
  slice，不新增 public executor facade。
- AoE 901 等 `should` feature 在 matrix 中显式记为 Not selected + rationale，不伪装成
  conditional ETG Feature Pack；正式 ETG Feature Pack 仍只按其独立版本交付。

## Rejected Alternatives

- **继续同时实现 online configurator 与 full ENI import**：会形成两份 configuration truth，
  并把 SII 全量 parser错误放进 Base runtime critical path。
- **ESI/SII/Project 直接编译 runtime plan**：绕过规范 ENI interchange seam，无法证明完整
  InitCmd/Cyclic/ProcessImage closure。
- **让 network plan 自己复制所有 lower-layer DTO**：增加浅接口与映射漂移，删除模块后复杂度
  不会消失。
