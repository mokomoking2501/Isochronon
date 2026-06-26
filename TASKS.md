# Isochronon 任务清单

来源：根据 `docs/Isochronon-architecture.md`、`docs/lockwire-plan.md`、`docs/clock-layer.md` 在 2026-06-26 拆分。状态词保持英文，任务说明使用中文；硬件、真机 trace、发布凭据缺失时保持 `Blocked`。

## Current Unfinished Tasks

当前未完成任务只包含 `Open`、`Blocked`、`Deferred`。dev-loop 选取下一项时只从本节读取；`Done` 项必须移入 `Archived Tasks`，避免归档任务干扰后续选择。

### Lockwire MVP Backlog

| Status | ID | Scope | Reference / Trigger | Target | Acceptance / Blocker |
| --- | --- | --- | --- | --- | --- |
| Blocked | M7-PACKAGING | mooncakes 发布、第三方安装复现、发布文档整理。 | `docs/lockwire-plan.md` §14.3 `M7 Packaging`。 | `README.mbt.md`、包元数据、发布脚本。 | Blocked：需要发布凭据和最终包名裁决。 |

### Contract / Protocol Backlog

| Status | ID | Scope | Reference / Trigger | Target | Acceptance / Blocker |
| --- | --- | --- | --- | --- | --- |
| Deferred | W-1-CONTRACT-KERNEL | `isocontract` 与 `concord/protocol_ast` 的最小闭环：Object Contract、binding AST、contract lint、Protocol AST、local projection、monitor。 | `docs/Isochronon-architecture.md` §7 `W−1 Contract Kernel`。 | 后续 `isocontract`、`concord` 包。 | 依赖 Lockwire skeleton 与 trace/monitor 基础；同一 trace 同时过 ObjectMonitor 与 ProtocolMonitor。 |
| Deferred | W0-CIA402-PROFILE | 将 CiA 402 状态机抽为 profile + object contract 层。 | `docs/Isochronon-architecture.md` §7 `W0`。 | 后续 profile 包与协议适配包。 | 依赖 Contract Kernel；需要 moonecat 或等价协议资产接入。 |

## Archived Tasks

归档任务只包含 `Done`。归档行保留完成证据、audit 结论和验证命令；不得作为 dev-loop 的下一项候选。

### Workflow / Skill Archive

| Status | ID | Scope | Reference / Trigger | Target | Evidence |
| --- | --- | --- | --- | --- | --- |
| Done | RESEARCH-REFERENCE-CLONE-SKILL | 允许研究记录阶段在 `References/` 下克隆参考仓库，并统一文档根目录为 `docs/`，要求 skill、workflow、audit 记录可追踪证据。 | 用户要求“研究记录阶段，允许在Refernces git clone仓库，记录在skill里，重点在于参考，审计，skill提交，作为额外提交”与“统一docs”；`docs/research/research-reference-clone-skill.md`。 | `docs/`、`.codex/skills/research/SKILL.md`、`.codex/skills/dev-loop/SKILL.md`、`.codex/skills/impl-conventions/SKILL.md`、`.codex/skills/audit-checklist/SKILL.md`、`.codex/agents/auditor.md`、`.codex/skills/*/agents/openai.yaml`、`.codex/workflows/dev-loop.md`。 | Done 2026-06-26：audit PASS；`git diff --check`、skill frontmatter shape check、`agents/openai.yaml` shape check、research note shape check、`TASKS.md` current/archive split check、`rg` 路径一致性检查均通过；未修改 MoonBit 代码或 public API，未运行 `moon test`。 |

### Lockwire MVP Archive

| Status | ID | Scope | Reference / Trigger | Target | Evidence |
| --- | --- | --- | --- | --- | --- |
| Done | M6-SEGMENT-TOY | EtherCAT-like segment medium demo，不含协议语义。 | `docs/lockwire-plan.md` §10.2、§14.3 `M6 Segment Toy`；`docs/research/m6-segment-toy.md`。 | `lockwire/sim/sim.mbt`、`lockwire/sim/sim_test.mbt`、`lockwire/cmd/main/main.mbt`、`lockwire/sim/pkg.generated.mbti`、`lockwire/pkg.generated.mbti`、README。 | Done 2026-06-26：audit PASS；`moon check`、`moon test lockwire\\sim`、`moon test`、`moon fmt`、`moon info`、`moon run lockwire\\cmd\\main -- m6-segment --seed 42`、`moon run --target wasm lockwire\\cmd\\main -- m6-segment --seed 42`、`moon check --target all`、`git diff --check`、`TASKS.md` current/archive split check 均通过；M6 是 protocol-neutral segment toy，只实现线序遍历、在途 `FrameWindow`、端口延迟累加和文本 timeline，未引入 WKC/ESM/SDO/PDO/FMMU/SM、DC latch verdict、真实 I/O 或浏览器 timeline UI。 |
| Done | M5-NATIVE-WASM-DIFF | native-sim 与 wasm-sim 同场景 digest 对比。 | `docs/lockwire-plan.md` §11.2、§14.3 `M5 Native/Wasm Diff`；`docs/research/m5-native-wasm-diff.md`。 | `lockwire/trace/trace.mbt`、`lockwire/wasm/wasm.mbt`、`lockwire/cmd/main/main.mbt`、`scripts/m5-native-wasm-diff.ps1`、`lockwire/*/pkg.generated.mbti`、README。 | Done 2026-06-26：audit PASS；`moon check`、`moon test lockwire\\trace`、`moon test lockwire\\wasm`、`moon test`、`moon fmt`、`moon info`、`moon run --target wasm lockwire\\cmd\\main -- m5-digest --seed 42`、VS DevCmd 包裹的 `moon run --target native lockwire\\cmd\\main -- m5-digest --seed 42`、`powershell -ExecutionPolicy Bypass -File scripts\\m5-native-wasm-diff.ps1 -Seed 42`、`moon check --target all`、`git diff --check`、`TASKS.md` current/archive split check 均通过；M5 是 P2P simulation/offline 的 CLI/script digest 差分 MVP，未声称浏览器 timeline viewer、seed-pool matrix、segment/fabric media、真实 I/O 或硬实时能力。 |
| Done | P0-CLOCK-KERNEL | 建立 `lockwire/clock` 类型层、trait、纯算法核、VirtualClock 骨架，并验证 MoonBit 幽灵域参数表达力。 | `docs/clock-layer.md` §4 `P0`；`docs/research/p0-clock-kernel.md`。 | `lockwire/clock/clock.mbt`、`lockwire/clock/clock_test.mbt`、`lockwire/clock/pkg.generated.mbti`、`lockwire/Lockwire.mbt`、`lockwire/pkg.generated.mbti`、README、`docs/clock-layer.md`。 | Done 2026-06-26：audit PASS；`moon check`、`moon test lockwire\\clock`、`moon test`、`moon fmt`、`moon info`、`moon check --target all`、`git diff --check`、`TASKS.md` current/archive split check 均通过；`Instant[D]` 和 `ClockRelation[A,B]` 泛型域路径可用，trait 域绑定回退为 `DomainId` / `DomainInstant` / `DomainCrossStamp` 并已记录；P0 是 simulation/offline，未实现 OS/HAL/web clocks、PHC/PTP、`timerfd`、HLC/Allan servo、完整 `core.VTime` 迁移或真实 I/O。 |
| Done | M4-FAULT-RESOURCE | 实现基础故障注入和 Resource/Container/Store 最小资源竞争模型。 | `docs/lockwire-plan.md` §7.4、§9、§14.3 `M4 Fault+Resource`；`docs/research/m4-fault-resource.md`。 | `lockwire/fault/fault.mbt`、`lockwire/fault/fault_test.mbt`、`lockwire/resource/resource.mbt`、`lockwire/resource/resource_test.mbt`、`lockwire/Lockwire.mbt`、`lockwire/*/pkg.generated.mbti`、README。 | Done 2026-06-26：audit PASS；`moon check`、`moon test lockwire\\fault`、`moon test lockwire\\resource`、`moon test`、`moon fmt`、`moon info`、`moon check --target all`、`git diff --check`、`TASKS.md` current/archive split check 均通过；M4 是 simulation/offline，未声称真实 I/O、协议 verdict、完整 PreemptiveResource、partition/heal、clock-skew、buggify、swarm shrink 或 native/wasm diff。 |
| Done | M3-TRACE-REPLAY | 实现 Recording/Replay/digest/golden trace 和 Probe 最小 hook。 | `docs/lockwire-plan.md` §8、§13.4、§14.3 `M3 Trace+Replay`；`docs/research/m3-trace-replay.md`。 | `lockwire/trace/trace.mbt`、`lockwire/trace/trace_test.mbt`、`lockwire/observe/observe.mbt`、`lockwire/observe/observe_test.mbt`、`lockwire/Lockwire.mbt`、`lockwire/*/pkg.generated.mbti`、README。 | Done 2026-06-26：audit PASS；`moon check`、`moon test lockwire\\trace`、`moon test lockwire\\observe`、`moon test`、`moon fmt`、`moon info`、`moon check --target all`、`git diff --check` 均通过；M3 是 simulation/offline 自有 trace schema，未声称 pcapng、real I/O、native/wasm diff、fault/resource、协议 verdict 或完整 `Recording(SimMedium)` 装饰器。 |
| Done | M2-SCENARIO-EVENT | 实现 `SimEnv`、`Event[T]`、`Timeout`、`ProcessHandle`、`AnyOf` / `AllOf`、`run/step/peek/checkpoint` 的最小闭环。 | `docs/lockwire-plan.md` §7、§13.2、§14.3 `M2 Scenario/Event`；`docs/research/m2-scenario-event.md`。 | `lockwire/scenario/scenario.mbt`、`lockwire/scenario/scenario_test.mbt`、`lockwire/Lockwire.mbt`、`lockwire/*/pkg.generated.mbti`、README。 | Done 2026-06-26：audit PASS；`moon check`、`moon test lockwire\\scenario`、`moon test`、`moon fmt`、`moon info`、`moon check --target all`、`git diff --check` 均通过；M2 是 simulation/offline，未声称 resource contention、trace/replay、native/wasm diff、fault 注入或真实 I/O。 |
| Done | M1-CORE-P2P | 实现 `lockwire/core` 的 Frame/Endpoint/Medium/Reactor 最小契约、Channel 线性化骨架、PDES MVP 和 P2P medium。 | `docs/lockwire-plan.md` §5、§6、§10、§14.3 `M1 Core+P2P`；`docs/research/m1-core-p2p.md`。 | `lockwire/core/core.mbt`、`lockwire/sim/sim.mbt`、`lockwire/Lockwire.mbt`、`lockwire/*/pkg.generated.mbti`、README。 | Done 2026-06-26：audit PASS；`moon check`、`moon test lockwire\\core`、`moon test lockwire\\sim`、`moon test`、`moon fmt`、`moon info`、`moon check --target all`、`git diff --check` 均通过；M1 是 simulation/offline，未声称 native/wasm diff、trace replay、fault 注入或真实 I/O。 |
| Done | TASK-ARCHIVE-WORKFLOW | 将 `TASKS.md` 拆为当前未完成任务与归档任务，并补齐 dev-loop 相关 skill 的 current/archive 规则。 | 用户要求“task分成归档或者当前未完成的任务，查看skill是否实现了，并补充”；`docs/research/task-archive-workflow.md`。 | `TASKS.md`、`.codex/skills/dev-loop/SKILL.md`、`.codex/skills/task-breakdown/SKILL.md`、`.codex/skills/audit-checklist/SKILL.md`、`.codex/workflows/dev-loop.md`、`.codex/skills/*/agents/openai.yaml`。 | Done 2026-06-26：audit PASS；`git diff --check`、`moon check`、`moon test`、skill frontmatter shape check、`agents/openai.yaml` shape check 均通过；后续 dev-loop 只从 `Current Unfinished Tasks` 选项。 |
| Done | M0-SKELETON | 建立 MoonBit workspace 骨架、`lockwire` 成员模块、Lockwire 包命名入口、CLI smoke 入口、README 和本地测试入口。 | `docs/lockwire-plan.md` §14.3 `M0 Skeleton`；用户确认 Isochronon 是框架/workspace。 | `moon.work`、`lockwire/moon.mod`、`lockwire/moon.pkg`、`README.mbt.md`、`lockwire/README.mbt.md`、`lockwire/cmd/main`、`lockwire/*` 包骨架。 | Done 2026-06-26：audit PASS；`moon check`、`moon test`、`moon run lockwire/cmd/main`、`moon fmt`、`moon info`、`moon check --target all`、`git diff --check` 均通过；未实现 PDES、trace、fault 真实逻辑，留给 M1-M4。 |
