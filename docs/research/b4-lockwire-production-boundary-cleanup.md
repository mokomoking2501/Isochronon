# B4 Lockwire Production Boundary Cleanup Research

## 范围

- Task：`B4-LOCKWIRE-PRODUCTION-BOUNDARY-CLEANUP`
- Runtime stage：协议无关 production vocabulary、package owner 和 facade；离线静态/仿真重构
- Evidence class：local code、generated `.mbti`、package-boundary oracle、architecture decisions
- Non-goals：不实现 `LinkSession`，不迁移或删除 `live_transport`，不打开 NIC，不连接设备，不生成 live evidence

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| Accepted boundary | `docs/research/lockwire-link-session-design-decisions.md` D01、D27 | production interface 不出现协议/provider 专名；根 facade 不再聚合 concrete backend、manual smoke 和 fixture | Adopt | B4 的直接验收依据 |
| Driver catalog | `lockwire/driver/driver.mbt` | `LinkDriverSource`、driver id、reference path 和 catalog 直接包含 MoonECAT/PROFINET identity | Reject as owner | 通用 driver kind/runtime/capability 属于 Lockwire，provider identity 属于 `fieldbus_core` harness |
| Native capability catalog | `lockwire/driver/native/live_capability.mbt` | 通用 native capability 通过 `unblocks_binding` 指向 PROFINET binding id | Reject as owner | capability 可以保留，provider binding 关系必须由 provider Adapter/harness 拥有 |
| OS catalog | `lockwire/os/os.mbt` | Linux raw NIC descriptor 引用 MoonECAT source path | Reject | OS capability 应引用 Lockwire 自身 backend owner |
| Fabric load mechanism | `lockwire/sim/load_profile.mbt` | generic flow/run mechanism 与 `ProfinetRtLoad`、DCP/SNMP label、ART/PI evidence 字段耦合 | Partially adopt | 通用 cyclic/background/acyclic/placeholder mechanism 留在 Lockwire；协议 fixture 和认证语义上移 |
| Provider harnesses | `fieldbus_core/moonecat_master_harness`、`fieldbus_core/profinet_master_harness` | 已拥有 provider descriptor、binding、CLI handoff 和 evidence ownership | Adopt | 是 provider catalog/identity 的现有正确 owner |
| Root facade | `lockwire/Lockwire.mbt`、`lockwire/pkg.generated.mbti` | 重导出 driver/native/HAL/OS/reactor/sim fixture/manual smoke，掩盖包边界 | Reject | concrete backend 和 fixture 应显式导入子包 |
| Boundary oracle | `scripts/check-package-boundaries.ps1`、`lockwire/test/package_boundary` | PowerShell 收集 package facts，MoonBit 执行 dependency policy | Adopt and extend | 延续“shell 收集事实、MoonBit 拥有策略”的既有模式 |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| Driver vocabulary | protocol-neutral `LinkDriverSpec` catalog，使用 Lockwire-owned id/path 和 generic kind/runtime | `mokomoking2501/lockwire/driver` | 新 provider 不再要求修改 Lockwire |
| Provider mapping | provider harness 的 `driver_ids` / binding records 显式映射到 Lockwire generic driver id | `fieldbus_core/*_master_harness` | provider identity 与协议交付元数据保持在上层 owner |
| Fabric load | `FabricLoadClass` generic variants、`run_fabric_load_profile(profile, seed)`、generic report | `mokomoking2501/lockwire/sim` | Lockwire 只负责 flow 怎样运行和记录 |
| PROFINET fixture | profile builder、DCP/SNMP label、ART/PI evidence boundary | `mokomoking2501/fieldbus_core/profinet_load_profile` | 协议场景配置与认证语义由 fieldbus/provider 层拥有 |
| Root API | 只重导出 core/clock/scenario/trace/fault/resource/observe 稳定主接口 | `mokomoking2501/lockwire` | concrete backend、HAL、driver、sim fixture 通过显式子包可见 |
| Continuous guard | workspace source facts + required generated-interface facts + MoonBit `LockwireProductionVocabularyReport` | `scripts/check-package-boundaries.ps1` → `moon info` → `oracle-check --oracle package-boundaries` | `.mbt`/`.mbti` production 禁词、根 facade allowlist、interface 缺失和 test/evidence 例外可单测、可持续执行 |

## 风险与未决问题

- 根 facade 是明确的 breaking change；实验阶段不保留 alias 或兼容 re-export。
- 历史 research、TASKS archive 和 `lockwire/test/**` evidence tooling 会合法保留协议名；guard 只豁免测试文件和 `lockwire/test/**`，不豁免普通 production package。
- package-boundary wrapper 必须先执行 `moon info`，并把 tracked + relevant untracked `moon.pkg`、Lockwire `.mbt` 和每个非 executable/virtual/implementation package 的 required `pkg.generated.mbti` 作为事实交给 MoonBit；缺 root interface、缺 required interface、根 facade 导出 fixture/manual/concrete runtime 或出现 allowlist 外 import 都 fail closed。
- `fieldbus_core/provider_handoff_evidence` 只允许当前两个 provider harness、`lockwire/driver`、`lockwire/hal` 与已用 core library 的精确 import allowlist；不以宽 denylist 放行其他 Lockwire runtime。
- PROFINET interface listing 必须以 Windows/Npcap 和 Linux/raw-socket 两条 binding 分别引用两个 generic driver id，不能让单一 Npcap id 代表双 backend。
- Generic driver id 替换改变了 multitarget evidence canonical lines，暴露 `stable_lines_digest` 使用 `Int` 乘法时会在测试进程中先溢出、再取模并产生负 digest；B4 将中间计算改为 `Int64`，保持既有正 digest/policy contract 和跨 target 稳定性，不改变 evidence 内容或 live 状态。
- 本任务只证明静态 owner/vocabulary 和离线 fixture 迁移，不证明新 Link Session seam、真实 backend 或设备互操作。

## Implementation Targets

- `lockwire/driver/driver.mbt`、`driver_test.mbt`：中立 catalog、readiness id 和测试。
- `lockwire/driver/native/live_capability.mbt`、`native_test.mbt`：通用 requirement id。
- `lockwire/os/os.mbt`：移除 provider source path。
- `lockwire/sim/load_profile.mbt`、`load_profile_test.mbt`：通用 load mechanism。
- `fieldbus_core/profinet_load_profile/*`：provider-owned PROFINET fixture 与测试。
- `fieldbus_core/*_master_harness/*`：绑定到 Lockwire generic driver id。
- `lockwire/Lockwire.mbt`、`moon.pkg`、root tests、`lockwire/cmd/main`：收缩 facade 并迁移显式子包调用。
- `lockwire/test/package_boundary/*`、`lockwire/test/cmd/main/main.mbt`、`scripts/check-package-boundaries.ps1`：production vocabulary oracle。
- `lockwire/README.mbt.md`、`fieldbus_core/README.mbt.md`、`TASKS.md`：能力边界和任务证据回填。

## Audit And Validation

- 独立 fresh-eyes audit 最终 `PASS`，无剩余阻塞；首轮 `FAIL` 的 root fixture、generated-interface fail-open、provider evidence 过宽例外、双 backend listing 映射和 untracked discovery 均已修复并复审。
- B4 scope tests 在 wasm、wasm-gc、js、native 各 133/133；本地主验证包含 package-boundary 25/25、PROFINET harness 9/9、provider evidence 99/99 all-target。
- `moon test --target wasm-gc` 3486/3486；`moon check --target all` 通过，仅保留任务外既有 warnings。
- `scripts/check-package-boundaries.ps1` 在 B4 新文件暂存后通过：109 packages、207 source/interface facts、54 required interfaces、root imports 7/7，所有 dependency/vocabulary/structure/import violation 为 0。
- `moon fmt --check` B4 scope、6 个 untracked 文件 no-index whitespace、`git diff --check`、root CLI wasm-gc smoke 均通过；`moon info` 生成接口已审查但保持 ignored。
- 未执行 live I/O、NIC、设备、ThreadX、pcap/tshark 或互操作验证，不新增 live evidence claim。

## Sources

- `TASKS.md`, accessed 2026-07-28：B4 scope、acceptance 和 live blocker。
- `docs/research/lockwire-whole-workspace-capability-boundary.md`, accessed 2026-07-28：反向知识债务与 owner 判定。
- `docs/research/lockwire-link-session-design-decisions.md`, accessed 2026-07-28：D01、D27 breaking boundary。
- `lockwire/driver/driver.mbt`, accessed 2026-07-28：provider catalog、readiness matrix 和 descriptor mechanism。
- `lockwire/sim/load_profile.mbt`, accessed 2026-07-28：generic mechanism 与 PROFINET fixture 混合现状。
- `scripts/check-package-boundaries.ps1`、`lockwire/test/package_boundary`, accessed 2026-07-28：thin fact collector + MoonBit policy precedent。
