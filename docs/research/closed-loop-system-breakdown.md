# 闭环系统任务拆分研究

## 范围
- 来源文档：`docs/Isochronon-architecture.md`、`docs/lockwire-plan.md`、`docs/clock-layer.md`、`docs/research/w-1-contract-kernel.md`、`docs/research/w0-cia402-profile.md`。
- 阶段：task-breakdown / backlog intake；不实现代码，不声称实机或发布完成。
- 所需证据：本地 W-1/W0 包已完成，`MoonECAT/` 与 `profinet_master/` 为本地协议资产，M7 发布明确后置。

## 源项映射
- W-1 开放问题：YAML/JSON ingest、真实 payload schema/range、`Choice` / `Rec` / `Timeout` / `Fault` AST、ObserverBackend，拆为 `CL1-CONTRACT-INGEST`、`CL2-BINDING-PRIMITIVES`、`CL3-OBSERVER-BACKEND`。
- W0 开放问题：不直接依赖 MoonECAT、`ObjectBinding` 缺 index/subindex、后续协议适配包，拆为 `CL4-MOONECAT-CIA402-ADAPTER`。
- 闭环验收：同一 trace 同时过 ObjectMonitor 与 ProtocolMonitor，且要进入 scenario/replay/fault/native-wasm 运行底座，拆为 `CL5-CIA402-SCENARIO-LOOP` 与 `CL6-PCAPNG-CONFORMANCE-ARTIFACT`。
- 架构路线：W1 CANopen、K1/W4′ zenoh、W2 Modbus、W5 PROFINET，拆为协议扩展 backlog；其中本地纯 MoonBit 可开始的标为 `Open`，需要外部 oracle、设备、认证或发布凭据的标为 `Blocked` / `Deferred`。

## 开放问题
- 第一套闭环先以本地包和 synthetic/local trace 完成，不把 `MoonECAT/` 或 `profinet_master/` 作为父仓库普通目录提交。
- W1 的外部 oracle 验证依赖 SocketCAN/vcan、CANopenNode 或等价环境；本地 profile/binding MVP 可以先行。
- zenoh、Modbus、PROFINET 不应抢在本地 CiA 402 闭环之前实现；否则对象契约、Protocol AST、ObserverBackend 的接缝还没有被完整压测。
