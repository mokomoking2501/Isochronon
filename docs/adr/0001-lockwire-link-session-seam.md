---
status: accepted
---

# 以 Frame-first Link Session 作为 Lockwire 的协议侧运行接缝

详细裁决与未决问题见 [`lockwire-link-session-design-decisions.md`](../research/lockwire-link-session-design-decisions.md)。

Lockwire 不把协议核心直接绑定到 `Medium`、`Bytes` live transport 或具体 OS backend。统一替换 simulation、live、replay 和 fault 组合的接缝由独立的 `lockwire/link_session` 深模块拥有；Link Session 表示单 endpoint 对链路的视图，使用 Frame Lease、typed deadline、命名 truth point、显式装饰器顺序和不可变 Run Epoch。Medium 继续拥有多 endpoint 传播、交换、仲裁与拓扑行为，不被压平为通用字节队列。

协议栈保持独立，不直接 import Lockwire interface 或 concrete backend；`fieldbus_core` provider Adapter 在 Link Session 之上实现协议 HAL interface，provider harness 执行可复用协议纵切，IsoProject 只负责工程配置、授权、生命周期和 evidence 编排。实验阶段允许 breaking refactor：旧 `lockwire/live_transport` 只作为迁移来源，调用者迁移后删除；最终不保留 `LiveTransport` open-extenum/global-handler dispatch、`Bytes`-first 公共兼容层、旧 trace migration、provider catalog 或协议 fixture 的根 facade 导出。

## Consequences

- Frame ownership、copy path、fault copy-on-write、Recording policy 和 strict duplex Replay 成为统一运行契约。
- backend 能力集合在编译期裁剪，实例和装饰器在运行期选择；不满足 capability requirement 时 fail closed。
- concrete Link Session Adapter 由 composition root 显式构造和注入；Link Session core 不维护全局 backend registry，provider Adapter 不选择具体 OS/backend。
- 同 backend 用 ExecutionDigest 检查确定性，strict Replay 用 TranscriptDigest，跨 backend 用 ConformanceReport；descriptor、offline、manual live 和真实 evidence 不得互相替代。
- 首条组合纵切计划直接采用 MoonECAT `protocol.count_slaves`，不扩展到完整 `runtime.scan`；其完成状态分别按 Architecture Closed 和 Evidence Closed 两级验收，当前尚未达成。
