# PROTOSTACK-READINESS 协议栈接入可行性审查研究

## 范围

- 任务：审查当前 Isochronon 是否已经可以从本地协议资产进入“协议栈接入”阶段。
- 运行阶段：dev-loop / task-breakdown / research；本轮不实现 MoonBit 代码。
- 证据类别：本地源码、本地 `pkg.generated.mbti`、架构文档、已归档任务证据。
- 审查对象：`fieldbus_core/canopen`、`MoonECAT/`、`profinet_master/`、`lockwire/trace`、`isocontract`、`concord/protocol_ast`。
- 后续校正：readiness 审查只回答“可接入边界在哪里”，不应直接跳到 bridge 实现；若主架构仍缺 `partitionable=true`、Fabric、partition/heal 等最近支撑面，应先补 K1。K1 后的 MoonECAT 路线也不应先写 `fieldbus_core` bridge，而应先在 `MoonECAT/` 独立分支内验证 Medium 六件套可行性，再考虑只读消费适配。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| W1A 本地 CANopen binding | `fieldbus_core/canopen/canopen.mbt` | 已有 CANopen COB-ID、NMT 状态/命令、CiA 402 `ObjectBinding`、contract、protocol、trace fixture、ObserverBackend report。 | 采纳为“对象/协议契约已可接入”的证据 | 它证明 CoE 与 CANopen 可共享 W0 contract，但仍没有真实 CAN frame、SDO/PDO 编解码、`ArbitratedBusMedium` 或 external oracle。 |
| MoonECAT root package | `MoonECAT/pkg.generated.mbti` | root `mokomoking2501/MoonECAT` 只导出 `version`。 | 拒绝直接接 root | 接入真实 EtherCAT 能力必须显式 import `mokomoking2501/MoonECAT/runtime`、`hal`、`protocol`、`mailbox` 等子包。 |
| MoonECAT runtime package | `MoonECAT/runtime/pkg.generated.mbti` | 暴露 `scan`、`run`、`run_until_fault`、`run_monitors`、`RunReport`、`MonitorResult`、`Verdict`、configuration/diagnostic/validation 等 runtime 面；多数核心入口泛型约束为 `N : @hal.Nic`。 | 部分采纳 | 适合作为 Medium 六件套可行性验证的改造入口；不应先在 Isochronon 侧桥接，而应先让 MoonECAT 自身产出中立 runtime/diagnostic/evidence surface。 |
| MoonECAT HAL | `MoonECAT/hal/pkg.generated.mbti` | `Nic`/`ZeroCopyNic` trait 单态 Bytes I/O，`EcError` 覆盖 link、recv、WKC、ESM、mailbox、SDO、SII、config 等错误。 | 采纳为适配边界证据 | HAL 已接近 Isochronon `Medium` 草案，但错误分类和时间/FramePool 类型仍需桥接，不应直接把 HAL 暴露成 `lockwire/core` API。 |
| MoonECAT protocol/mailbox package | `MoonECAT/protocol/moon.pkg`、`MoonECAT/mailbox/moon.pkg` | protocol 依赖 hal/mailbox 且启用 `proof-enabled`；mailbox 依赖 hal。 | 部分采纳 | 可用于 EtherCAT/CoE 语义参考；直接纳入主线时要验证 proof/toolchain 与 target-all，不宜作为第一步。 |
| PROFINET root package | `profinet_master/pkg.generated.mbti` | root `mokomoking2501/profinet_master` 暴露大量 encode/decode/live/format/measure API，包含 DCP、RPC、AR、IO、record、alarm、GSD、live setters 等。 | 部分采纳 | 适合 offline parser/trace/oracle bridge；不适合直接作为 W5 live stack 入口，因为 live API 和 native raw network 需要设备、pcap、权限和阶段证据。 |
| PROFINET AR/RPC/IO/record 子包 | `profinet_master/ar/pkg.generated.mbti`、`rpc/pkg.generated.mbti`、`io/pkg.generated.mbti`、`record/pkg.generated.mbti` | 暴露 DCE/RPC header、Endpoint Mapper、AR/IOCR block、ApplicationReady/PrmEnd/Release、cyclic IO frame、IOD read/write/control 类型和 encode/parse。 | 采纳为 offline trace bridge 候选 | 子包依赖集中在 frame/rpc/record/io，适合先把解析结果映射为 `TraceEvent` 和 `ProtocolMessage`，不触碰 live NIC。 |
| Isochronon trace/conformance 层 | `lockwire/trace/pkg.generated.mbti`、`concord/protocol_ast/pkg.generated.mbti`、`isocontract/pkg.generated.mbti` | 已有 `TraceLog`、`TraceArtifact`、pcapng custom block、`ObjectBinding`、`ObjectMonitor`、`ObserverBackend`。 | 采纳为协议栈接入落点 | 当前最稳妥的接入方式是“协议栈输出/解析结果 -> TraceLog -> Object/Protocol monitor”，而不是把第三方 runtime 直接塞入 PDES kernel。 |
| 架构接入清单 | `docs/Isochronon-architecture.md` §4 | 协议接入需跑 Medium、节点模型、Object Contract、包络、Oracle、Profile/Protocol Contract 六件套。 | 采纳为判定标准 | 当前只完成 W1A 的清单③/⑥局部，未完成真实 Medium、节点模型、包络和 oracle。 |
| K2 插件调用链 | `lockwire/plugin_vocab`、`plugin_slot`、`plugin_mock`、`plugin_mock_vocab`、`plugin_smoke` | 已验证 `virtual package` slot、`implement` provider、entry `overrides`、companion `extenum` vocabulary 的最小调用链。 | 采纳并修正接入边界 | 外部资产依赖不是一律拒绝，而是必须落在插件 provider/companion/entry 层；核心包不能反向依赖外部资产。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 第一阶段接入形态 | `MediumSixpackEvidence` 风格的协议栈内证据面：协议资产先在自身仓库暴露 Medium 六件套证据，再由 Isochronon 只读消费 | `MoonECAT/` 分支 `isochronon-medium-sixpack`，后续才考虑 `fieldbus_core` adapter | 避免让 `fieldbus_core` 过早反向塑造 MoonECAT；先验证 MoonECAT 自身能否表达 Medium、节点模型、对象绑定、包络、oracle、profile/protocol 六件套。 |
| 插件化依赖链 | 核心 `plugin_vocab` / virtual `plugin_slot`；协议资产 provider 用 `implement`；可 import evidence 放 companion package；最终入口显式 `overrides` | K2 已验证，MC1A 应按此形状改造 MoonECAT 接入面 | 解决本地协议资产的插件化问题：允许依赖外部资产，但依赖方向和入口选择必须可审计。 |
| MoonECAT 接入 | `MoonEcatMediumSixpack`：在 MoonECAT runtime/HAL/mock/diagnosis 层增加中立 evidence/report/artifact surface | 后续 `MC1A-MOONECAT-EVIDENCE-SCHEMA` 到 `MC1D-MOONECAT-ENVELOPE-ORACLE-ARTIFACT`，`MC1E` 才进入 Isochronon 只读 adapter | MoonECAT runtime 已有 `RunReport`/monitor/verdict，但缺六件套显式证据；第一步应在 MoonECAT 分支内改造，而不是在 Isochronon 侧直接写 runtime trace bridge。 |
| PROFINET 接入 | `ProfinetOfflineTraceBridge`：`rpc/ar/io/record` parse summary 转阶段化 trace label | 后续 `PN1-PROFINET-OFFLINE-TRACE-BRIDGE` | `profinet_master` 子包 parse surface 足够，但 live Connect/RT/Alarm 仍应保留 blocked。 |
| CANopen 接入 | 保持 W1A 本地 binding；下一步先做 frame/medium 或 external oracle，而不是继续扩对象契约 | `fieldbus_core/canopen` + 后续 `W1B` / ArbitratedBus task | 对象契约已证明可复用，真正缺口是 frame/SDO/PDO 编解码、vcan/CANopenNode oracle 和 CAN medium。 |
| 依赖边界 | 具体协议栈只能由 bridge 包 import，`isocontract`、`concord`、`lockwire/core` 不反向依赖协议资产 | `moon.pkg` 层控制 | 保持架构中“契约核协议无关”的方向，降低未来发布时本地资产缺失的破坏面。 |

## 风险与开放问题

- `moon.work` 已把 `MoonECAT/`、`profinet_master/` 列为成员，但它们仍是未跟踪本地资产目录；后续不是禁止依赖它们，而是必须用 K2 验证过的 provider/companion/entry 分层控制依赖方向。核心包不得直接 import 本地协议资产；可选插件包或入口包可以依赖并显式 `overrides`。
- MoonECAT root 包只导出 `version`；真正 runtime 接入需要改造子包，public API 面较大且带泛型 `N : @hal.Nic`。第一步应在 MoonECAT 分支内定义中立 evidence/report surface，不碰真实 NIC。
- PROFINET root public API 包含 live 操作，不能因为 parser 可用就声称 W5 可做。Endpoint Mapper/Connect/PrmEnd/AppReady/RT/alarm 仍需要阶段化 trace 和 pcap/live 证据。
- W1B 仍 blocked：缺 SocketCAN/vcan、CANopenNode/python-canopen oracle 和可归档 CAN trace。
- K1 已由 `docs/research/k1-fabric-partition-min.md` 和 `lockwire/sim/fabric.mbt` 补齐最小 `partitionable=true`、partition/heal、drop/late/reorder trace vocabulary；完整 Fabric、背景流量和 netload 仍后置到 W5。

## 实现目标

- `TASKS.md`：归档本轮 readiness 审查，新增后续协议栈接入切片；后续已校正为 `MC1-MOONECAT-MEDIUM-SIXPACK-BRANCH` umbrella，并拆为 `MC1A` 到 `MC1F`；K2 已补插件化调用链 smoke。
- 后续 `MoonECAT/` 分支：`MC1A` 先做 Medium 六件套 evidence/report schema，`MC1B-D` 依次验证 EtherCAT medium 语义、节点/对象 evidence、包络/oracle artifact，再决定 `MC1E` Isochronon 侧是否需要只读 adapter。
- 后续 `fieldbus_core/profinet_trace_bridge/`：先做 PROFINET offline parser summary 到 `TraceLog` 的阶段化 bridge。

## 来源

- `TASKS.md`，访问日期 2026-06-29：当前 Open/Blocked/Deferred 与 W1A 完成证据。
- `moon.work`，访问日期 2026-06-29：`MoonECAT/` 与 `profinet_master/` 已是 workspace member。
- `docs/Isochronon-architecture.md` §4、§7，访问日期 2026-06-29：协议接入六件套和路线顺序。
- `docs/research/w1a-canopen-cia402-local.md`，访问日期 2026-06-29：CANopen 本地 binding 已完成但不含 external oracle。
- `MoonECAT/pkg.generated.mbti`，访问日期 2026-06-29：root package 只导出 `version`。
- `MoonECAT/runtime/pkg.generated.mbti`，访问日期 2026-06-29：runtime scan/run/monitor/report 接入面。
- `MoonECAT/hal/pkg.generated.mbti`，访问日期 2026-06-29：`Nic`/`ZeroCopyNic`/`EcError` HAL 边界。
- `MoonECAT/runtime/moon.pkg`、`MoonECAT/protocol/moon.pkg`、`MoonECAT/mailbox/moon.pkg`，访问日期 2026-06-29：子包依赖和 proof/toolchain 边界。
- `profinet_master/pkg.generated.mbti`，访问日期 2026-06-29：root public API 包含 parser、formatter 和 live API。
- `profinet_master/ar/pkg.generated.mbti`、`rpc/pkg.generated.mbti`、`io/pkg.generated.mbti`、`record/pkg.generated.mbti`，访问日期 2026-06-29：offline parse/encode 子包接入面。
- `lockwire/trace/pkg.generated.mbti`、`concord/protocol_ast/pkg.generated.mbti`、`isocontract/pkg.generated.mbti`，访问日期 2026-06-29：TraceLog、TraceArtifact、Object/Protocol monitor 接入落点。
- `docs/research/k2-plugin-call-chain-smoke.md`、`lockwire/plugin_*`，访问日期 2026-06-29：插件化调用链工具链验证。
