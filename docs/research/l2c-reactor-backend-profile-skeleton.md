# L2C Reactor Backend Profile Skeleton 研究

## 范围

- 任务：`L2C-REACTOR-BACKEND-PROFILE-SKELETON`
- 运行阶段：Lockwire 本地 run/test substrate 的 reactor backend profile gate
- 证据类别：本地文档、本地代码、静态 descriptor、targeted tests
- 非目标：不实现 epoll/IOCP/ThreadX event loop，不接 `moonbitlang/async` timer/raw_fd，不实现 fd readiness、cancel、cleanup、jitter/latency、ThreadX event flag 或真机调度证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire plan | `docs/lockwire-plan.md` §4/§11 | 后端 profile 区分 `native + reactor_sim`、`native Linux + reactor_epoll`、`native ThreadX / bare-metal + reactor_threadx`、`wasm-gc + reactor_sim`；真实 I/O 只属于 real profile。 | 采纳 | L2C 需要把世界选择落成可被 E3 run profile 引用的静态 catalog。 |
| Isochronon architecture | `docs/Isochronon-architecture.md` reactor virtual package 段落 | 架构把 `reactor_sim`、`reactor_epoll`、`reactor_threadx` 作为 virtual package 世界选择；`reactor_sim` 不经过 async event loop，OS 能力只允许出现在真实后端包。 | 采纳 | 本轮实现 descriptor，不实现 virtual package override，以避免提前引入真实 OS 能力。 |
| Clock layer | `docs/clock-layer.md` §1.5/§3.7 | `moonbitlang/async` native 后端已有 epoll/kqueue/IOCP，但 timer 时间源不可注入；sim 构型必须禁用 async timer，Lockwire reactor 应自有。 | 采纳 | `reactor_sim` 必须保持 deterministic/wasm-safe；epoll/IOCP 只登记为 real-only。 |
| L2B OS/HAL capability skeleton | `docs/research/l2b-os-hal-capability-skeleton.md`、`lockwire/os/os.mbt` | 已有 `CapabilityProfile` 与 OS/HAL capability descriptors，能表达 `sim-native`、`sim-wasm`、`replay`、`native-real`、`real-linux`、`real-embedded`。 | 采纳 | L2C 直接复用 `@os.CapabilityProfile`，避免重复定义 profile vocabulary。 |
| 当前 Lockwire root facade | `lockwire/Lockwire.mbt`、`lockwire/README.mbt.md` | root package 通过 `pub using` 聚合子包 public API，README 记录 descriptor-only 边界。 | 采纳 | `reactor` 作为 public package，由 root facade re-export descriptor/report。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 后端身份 | `ReactorBackendKind` + `ReactorBackendDescriptor.id` | `lockwire/reactor` | kind 提供稳定分类，id 提供后续工程 plan 可持久引用的字符串。 |
| 世界边界 | `ReactorBoundary`、`deterministic`、`live_runtime` | `reactor_backend_catalog()` | 明确 sim 与 real backend 的边界，避免在 deterministic/wasm profile 中误引入真实 runtime。 |
| profile gate | `profiles : Array[@os.CapabilityProfile]` | descriptor method `supports_profile` | 复用 L2B 的 profile vocabulary，后续 E3 run plan 可同一套 profile 选择 OS/HAL/reactor 能力。 |
| wasm 审计 | `violates_wasm_boundary()`、`ReactorBackendReport.wasm_violation_count` | tests/root facade | 将 `sim-wasm` 禁止 native/C FFI/os fd/ThreadX/live runtime 的规则变成可测试报告。 |
| live 限界 | `requires_native`、`requires_c_ffi`、`requires_os_fd`、`requires_threadx` | README/research/TASKS evidence | 本轮只声明缺口，不实现真实 event loop，便于保持 `R1V-REACTOR-EPOLL-IOCP-THREADX-LIVE-BACKENDS` blocked。 |

## 风险与开放问题

- `reactor_iocp` 不在原架构 virtual package 三件套中显式列出，但 `clock-layer.md` 和 async 资料把 Windows IOCP 列为 native event loop 后端；本轮作为 `native-real` host backend descriptor 登记，不实现代码。
- `reactor_threadx` 可能最终通过 C stub、RTOS event flags 或板级 HAL 实现；本轮只用 `requires_threadx=true` 标记 embedded-only，不把它算入 C FFI 文件清单。
- `CapabilityProfile` 与 `core.BackendProfile` 仍存在重叠；本轮延续 L2B 决策，不改 trace digest 的 `BackendProfile`。
- 后续 E3 run profile 需要决定是否把 reactor descriptor 和 OS/HAL capability descriptor 合并成统一 plan report。

## 实现目标

- `lockwire/reactor/`：新增 `ReactorBackendKind`、`ReactorBoundary`、`ReactorBackendDescriptor`、`ReactorBackendReport`、`reactor_backend_catalog()`、`reactor_backend_report()`。
- `lockwire/reactor/reactor_test.mbt`：覆盖四个 backend、profile gate、wasm boundary 和 real-only 标记。
- `lockwire/Lockwire.mbt`、`lockwire/Lockwire_test.mbt`：root facade re-export reactor public API，并验证报告可通过 facade 调用。
- `lockwire/README.mbt.md`：记录 descriptor-only 边界和非目标。
- `TASKS.md`：L2C 完成后移动到归档，并保留 audit/validation 命令与 live backend blocker。

## 来源

- `docs/lockwire-plan.md`，访问日期 2026-07-01：backend profile、L2/L5 路线和 native/wasm/ThreadX 运行边界。
- `docs/Isochronon-architecture.md`，访问日期 2026-07-01：reactor virtual package、world selection、async/raw_fd 和 OS 能力允许范围。
- `docs/clock-layer.md`，访问日期 2026-07-01：async epoll/kqueue/IOCP 支持、timer 时间源不可注入、ThreadX clock/reactor 边界。
- `docs/research/l2b-os-hal-capability-skeleton.md`，访问日期 2026-07-01：OS/HAL capability profile gate 前置设计。
- `lockwire/os/os.mbt`，访问日期 2026-07-01：`CapabilityProfile` 与 OS capability descriptor/report 现有实现。
