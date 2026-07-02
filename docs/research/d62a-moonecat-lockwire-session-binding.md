# D62A MoonECAT Lockwire session 绑定研究

## 范围
- 任务：把 D62 的父仓库可验证部分拆出，先在 `fieldbus_core/moonecat_master_harness` 固化 MoonECAT HAL trait 到 Lockwire native session/frame-pool/clock substrate 的绑定目录。
- 运行阶段：offline/static evidence；不打开 NIC，不修改 `MoonECAT/` 子仓库。
- 证据类别：本地源码审查。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D61 session facade | `lockwire/driver/native/link_session.mbt` | 已登记 `native.link-session.npcap`、`native.link-session.raw-socket`、`native.link-session.udp`，并提供 FramePool staging smoke。 | 采纳 | 这是 Lockwire-owned native substrate，适合作为 provider adapter 的下层入口。 |
| Lockwire driver catalog | `lockwire/driver/driver.mbt` | `moonecat.windows_npcap.raw_frame`、`moonecat.linux_raw_socket.raw_frame`、`moonecat.native.zero_copy_frame_pool` 已在 driver catalog 中作为协议无关能力登记。 | 采纳 | `fieldbus_core` 可以引用这些 driver id 验证 harness，不需要让 Lockwire import MoonECAT。 |
| MoonECAT HAL traits | `MoonECAT/hal/hal.mbt`、`MoonECAT/hal/zero_copy.mbt` | 协议/runtime 依赖 `@hal.Nic`、`@hal.ZeroCopyNic`、`@hal.Clock` trait，而不是直接依赖 native C stub。 | 采纳 | 说明迁移点应是 provider-owned adapter wrapper，而不是改 Lockwire 的协议语义。 |
| MoonECAT native backend | `MoonECAT/hal/native/`、`MoonECAT/cmd/main/moon.pkg` | `cmd/main` import `mokomoking2501/MoonECAT/hal/native`，live `list-if`、`scan`、`read-sii`、`run-zc` 等路径直接打开 `@native.NativeNic` / `NativeZeroCopyNic`。 | 拒绝直接迁入本轮 | `MoonECAT/` 是父仓库未跟踪的独立 git 仓库；本轮只提交父仓库 adapter descriptor，实际删除 native FFI 拆为 D62B。 |
| 许可证边界 | `fieldbus_core/moon.mod`、`MoonECAT/` | `fieldbus_core` 是 Apache-2.0，本地 MoonECAT 参考资产为独立 provider 交付件。 | 采纳 | 本轮只记录 descriptor 和 wrapper symbol，不复制 MoonECAT C stub 或协议实现。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| HAL 到 native session | `MoonEcatLockwireSessionBinding` | `fieldbus_core/moonecat_master_harness` | 由 provider harness 声明 `@hal.Nic` 如何绑定 `NativeNpcapLinkSession` / `NativeRawSocketLinkSession`，Lockwire 只验证 session id 和 driver id。 |
| ZeroCopy 路径 | `@hal.ZeroCopyNic` binding | `NativeFramePool::stage_link_session_frame` | 先证明 frame-pool route 存在，不声称 DMA/AF_XDP/true zero-copy live evidence。 |
| Clock 路径 | `@hal.Clock` binding | `lockwire native highres clock ABI` | Clock wrapper 属于 provider adapter，不能把协议 clock 语义塞进 Lockwire。 |
| 子仓库迁移 | D62B | `MoonECAT/cmd/main`、`MoonECAT/hal/native` | 需要在 MoonECAT 独立 git 仓库中完成 deprecate/delete 和 mock/replay 回归。 |

## 风险与开放问题
- 本轮没有修改 `MoonECAT/`，因此不能声明 “MoonECAT 模块内不再有 C stub/native FFI” 已完成。
- `@hal.Clock` 目前只能登记 wrapper 目标和 native clock ABI，不直接对应 `NativeLinkSessionKind`。
- live `list-if`、`scan`、`read-sii` 迁往 harness 侧入口需要 D62B 在 MoonECAT 子仓库或 provider companion 包中落地。

## 实现目标
- `fieldbus_core/moonecat_master_harness/harness.mbt`：新增 `MoonEcatLockwireSessionBinding` 与验收报告。
- `fieldbus_core/moonecat_master_harness/harness_test.mbt`：覆盖 HAL trait、driver/session 引用、无直接 MoonECAT import、无 live evidence claim。
- `fieldbus_core/README.mbt.md`：说明 provider-owned adapter 边界。
- `TASKS.md`：把 D62 拆成已完成的 D62A 与后续 D62B。

## 来源
- `lockwire/driver/native/link_session.mbt`，访问日期 2026-07-02：D61 native link session catalog 与 FramePool route。
- `lockwire/driver/driver.mbt`，访问日期 2026-07-02：MoonECAT driver id 与 provider harness validation。
- `MoonECAT/hal/hal.mbt`、`MoonECAT/hal/zero_copy.mbt`，访问日期 2026-07-02：MoonECAT HAL trait 调用面。
- `MoonECAT/hal/native/`、`MoonECAT/cmd/main/moon.pkg`，访问日期 2026-07-02：当前 native FFI 与 CLI live 耦合点。
