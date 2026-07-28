# CH1A Concord moonchor 编舞契约二次扩展研究

## 范围

- 任务：依据 `docs/Isochronon-architecture.md` 的 Protocol AST + moonchor 双工件约束，为 Concord 增加可审计、可跨目标使用的 choreography contract 与静态 alignment seam。
- 运行阶段：static/offline contract lint；不执行 moonchor runtime，不进入 native live I/O、真实总线、设备或热 PDO 数据面。
- 证据类别：本地架构文档、本地 Concord/Object Contract 源码、Mooncakes 发布源码、上游 GitHub 源码与本机编译探针。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon 架构 | `docs/Isochronon-architecture.md` §1.3、§4⑥、§5.5 | Concord 必须同时保留显式 Protocol AST 与可执行 moonchor choreography；两者通过 `protocol_id + label set + object contract reference` 对齐，控制面进入编舞，周期 PDO 热路径留在手写路径。 | 采纳 | 这是 CH1A 的直接职责边界；本任务只建立双工件静态对齐，不把任一工件反推为另一工件。 |
| Concord Protocol AST | `concord/protocol_ast/protocol_ast.mbt` | `GlobalProtocol` 当前保存线性 ordered `ProtocolMessage` 与 terminal label，可 projection、lint、monitor；`ProtocolMessage` 只有 from/to/label/object_id，没有 payload schema 或 choreography location。 | 采纳并保持兼容 | CH1A 用 companion package 添加 location/schema metadata，不修改已有高扇出 AST 形状。 |
| Object Contract | `isocontract/contract.mbt` | `ContractRegistry.objects` 以 object id 提供 `Schema`、timing、safety 与 bindings；`Schema::label()` 有稳定文本。 | 采纳为 payload schema 语义源 | choreography contract 显式声明 payload schema，alignment 从 registry 查同一 object id 并比较，不在 Protocol AST 重复保存 schema。 |
| moonchor 0.18.0 choreography | `.repos/Milky2018/moonchor/0.18.0/src/choreo.mbt` | 同一 `Choreo[T]` 经 `run_choreo` 按 role 执行；`locally` 产生 `Located[T,L]`，`comm` 在 location 间传值，`broadcast`/`locally_broadcast` 提供 Knowledge of Choice，`enclave`/`announce` 提供子编舞组合。 | 采纳 location、ordered comm、同一编舞多角色语义；其余后续 | 当前线性 Protocol AST 能可靠对齐的是 labeled comm edge；Choice/Rec/Timeout/Fault/Parallel 和 broadcast/enclave 的静态形状由 CH2 承接。 |
| moonchor 0.18.0 backend | `.repos/Milky2018/moonchor/0.18.0/src/backend.mbt`、`src/location.mbt` | `Location`/`Message` 是开放 trait，但 `Backend` 是私有封闭 `Local | Http` enum；send/recv/run 与 `ChoreoContext::new` 私有，comm payload 只有 JSON，没有 protocol/label/object/schema hook。 | 拒绝把它称为可注入 backend seam | 外部 Concord 包无法实现架构中的 Sim/Bus/Observer/Zenoh backend；Logger 文本也不是可靠 protocol evidence。 |
| moonchor 上游 master | <https://raw.githubusercontent.com/Milky2018/moonchor/master/src/backend.mbt>、<https://raw.githubusercontent.com/Milky2018/moonchor/master/src/choreo.mbt> | Backend 已变为 struct，并增加 async locally/spawn；内部仍由私有 `Messager::Local | Http` 驱动，send/recv 和 context construction 仍不开放。 | 暂不直接依赖 | master 仍没有外部 transport/backend trait，且不是本任务已固定的 Mooncakes release。 |
| 依赖与工具链探针 | 研究时用户工作树暂存的 `concord/moon.mod` dependency、`moon -C concord tree`、`moon -C .repos/Milky2018/moonchor/0.18.0 info --target native` | 暂存 dependency 让 workspace 将 moonchor 的 async 解析到 `moonbitlang/async@0.19.2`；发布源码仍使用旧 HTTP API。独立 0.18.0 + async 0.9.0 在当前 `moonc v0.10.3` 报 `[4173] Value type is not allowed for using abstract type as field type`。 | 拒绝在 CH1A 保留或 import runtime dependency | 仅在 `moon.mod` 声明 dependency 而没有 `moon.pkg` import 时，现有 check 不会编译 moonchor；不能把该假通过当成 runtime 兼容证据。CH1A 最终从 module dependency closure 移除 moonchor，版本/源码证据只留给 CH1B。 |
| 现有 Concord Observer | `concord/protocol_ast/protocol_ast.mbt` 的 `ObserverBackend` | 聚合 `ObjectMonitor` 与每角色 `ProtocolMonitor`，只读消费既有 `TraceLog`。 | 保留但不改名扩义 | 它不是 moonchor Backend，也没有拦截实际 comm；CH1A 不声称执行或通信 evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 双工件 choreography descriptor | `ChoreographyContract` | `mokomoking2501/concord/choreo_contract` | 显式保存 `protocol_id`、location-role bindings 与 ordered comm steps；不依赖 opaque choreography 函数反射。 |
| location 到 protocol role | `LocationRoleBinding` | `ChoreographyContract::bind_location` | moonchor 的 Location identity 由 `name()` 给出；companion contract 必须拒绝空名、重复 location 与重复 role，避免 channel/map identity 污染。 |
| labeled comm edge | `ChoreographyStep` | `ChoreographyContract::comm` | 每个 `ctx.comm` companion step 显式携带 from/to location、label、object id 与 payload schema；后续 native envelope 可复用同一形状。 |
| 稳定结构化诊断 | `ChoreographyAlignmentIssueKind` / `ChoreographyAlignmentIssue` / `ChoreographyAlignmentReport` | `ChoreographyContract::align` | 按固定阶段检查 binding、protocol id、step count、endpoint、label、object 与 schema，便于测试和工程层消费，不依赖错误文本解析。 |
| 示例闭环 | `axis_authority_choreography_contract()` | Concord facade re-export | 与现有 `axis_authority_protocol()` 和 `axis_authority_contracts()` 形成静态三工件 fixture，证明四条 edge 顺序和 schema 对齐。 |
| 防御性所有权 | `copy()` 与 builder copy-on-append | 所有 public Array 字段 | 延续现有 Concord/Isocontract defensive copy 约定，防止调用方修改输入数组或派生工件后污染 registry。 |

## 风险与开放问题

- CH1A 只证明独立编写的 choreography descriptor 与 Protocol AST/Object Contract 对齐，不能证明 opaque moonchor 函数实际调用了相同步骤；后续 CH1B 需要 contract envelope/cursor 和实际 native async run。
- `Milky2018/moonchor@0.18.0` 当前不可在本工具链直接编译，且 Backend 不开放；采用 upstream 兼容版本还是维护 Apache-2.0 fork 属于新的依赖治理裁决，不能通过修改 `.mooncakes` 或 `.repos` 缓存规避。
- `broadcast`、`locally_broadcast`、`enclave`、`announce` 的静态控制流需要 CH2 的 Choice/Rec/Parallel 与 participant scope；CH1A 不把多 send 的手工展开冒充完整 choreography AST。
- duplicate label 在未来循环中可能合法，因此 CH1A 不按 label 全局去重；只按 ordered step index 精确对齐。
- CH1A 不执行 HTTP backend，不打开端口/NIC，不声明 deterministic SimBackend、BusBackend、MoonchorObserverBackend、ZenohBackend、真实 timing 或设备证据。

## 实现目标

- `concord/choreo_contract/moon.pkg`：建立全 target portable companion package，只依赖 `protocol_ast` 与 `isocontract`。
- `concord/choreo_contract/choreo_contract.mbt`：实现 public contract/step/binding/report、defensive builder/copy 与 deterministic alignment。
- `concord/choreo_contract/choreo_contract_test.mbt`：覆盖 AxisAuthority 正例以及 empty/duplicate location、missing/extra binding、missing/extra/reordered/endpoint/label/object/schema mismatch。
- `concord/Concord.mbt`、`concord/moon.pkg`：只 re-export portable CH1A API，不 re-export native moonchor runtime。
- `concord/README.mbt.md`：说明静态 companion 用法、当前兼容边界和后续 native runner/backend 路线。
- `TASKS.md`：完成后归档 CH1A，保留 CH1B Blocked 与 CH2-CH5 Deferred。

## 来源

- `docs/Isochronon-architecture.md`，访问日期 2026-07-13：Protocol AST + moonchor 双工件、四 backend、控制面/热数据面分工与对齐验收。
- `concord/protocol_ast/protocol_ast.mbt`、`isocontract/contract.mbt`，访问日期 2026-07-13：现有 global/local protocol、monitor、object registry 与 schema owner。
- `.repos/Milky2018/moonchor/0.18.0`，Mooncakes package `Milky2018/moonchor@0.18.0`，repository <https://github.com/Milky2018/moonchor.git>，访问日期 2026-07-13：已检查 `moon.mod.json`、`README.md`、`src/backend.mbt`、`src/choreo.mbt`、`src/location.mbt`、`src/msg.mbt`。
- <https://raw.githubusercontent.com/Milky2018/moonchor/master/src/backend.mbt>、<https://raw.githubusercontent.com/Milky2018/moonchor/master/src/choreo.mbt>，访问日期 2026-07-13：核对上游 master 的 current Backend/Messager 与 choreography public surface；未克隆到 `References/`。
- `moon version --all`、`moon -C concord tree`、`moon -C .repos/Milky2018/moonchor/0.18.0 info --target native`，执行日期 2026-07-13：当前工具链、依赖解析与发布版兼容失败证据。
