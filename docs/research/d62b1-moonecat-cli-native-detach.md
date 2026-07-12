# D62B1 MoonECAT CLI 脱 native 研究

## 范围
- 任务：先完成 D62B 的第一片，让 MoonECAT `cmd/main` 不再 import `hal/native`，并把 `native` / `native-windows-npcap` / `native-linux-raw` CLI backend 显式转为 provider harness pending。
- 运行阶段：offline/static + native CLI/mock/runtime 回归；不打开 NIC。
- 证据类别：本地源码审查、本地 MoonBit 验证。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D62A binding descriptor | `fieldbus_core/moonecat_master_harness/harness.mbt` | 已登记 MoonECAT HAL trait 到 Lockwire native session/frame-pool/clock substrate 的 provider-owned binding。 | 采纳 | MoonECAT CLI 可以只输出 provider harness pending，而不 import Lockwire。 |
| MoonECAT CLI package | `MoonECAT/cmd/main/moon.pkg` | 旧实现直接 import `mokomoking2501/MoonECAT/hal/native`。 | 拒绝继续保留 | 这是 D62B 要移除的协议栈到 native FFI 耦合点。 |
| MoonECAT native command dispatch | `MoonECAT/cmd/main/cli_dispatch.mbt`、`native_config.mbt`、`run_commands.mbt` | 旧实现通过 `@native.NativeNic::open_with_config` 与 `NativeZeroCopyNic` 执行 live scan/run/read-sii。 | 拒绝继续直接打开 NIC | live NIC 已归 Lockwire/provider harness；MoonECAT 只能保留泛型 `@hal.Nic` runner。 |
| MoonECAT mock/runtime tests | `MoonECAT/hal/mock`、`MoonECAT/runtime`、`MoonECAT/cmd/main` | mock/replay/virtual 路径不需要 `hal/native`。 | 采纳 | 可作为本轮不回归验证范围。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| CLI native backend | `ExternalHarnessConfig` | `cmd/main/native_config.mbt` | 保存 backend、interface、driver id、session id、harness package，供错误和 list-if pending 输出使用。 |
| provider 可复用 runner | `pub fn[N : @hal.Nic] run_*_command` | `cmd/main/*_commands.mbt` | 保留 read-sii/diagnosis/state 等泛型 `@hal.Nic` 命令块，后续 provider harness 可以用自己的 Nic wrapper 调用。 |
| native list-if | pending JSON/text | `print_interfaces` | 不再枚举本机接口，改为声明 `fieldbus_core/moonecat_master_harness` 是交付入口。 |
| 后续删除 | D62B2 | `MoonECAT/hal/native/` | 本轮只断开 `cmd/main` compile-time import；真正删除 C stub/FFI 包仍需单独提交。 |

## 架构裁决
- 迁移面很窄：MoonECAT 的 `protocol` / `runtime` 只依赖公开 `@hal.Nic` / `@hal.ZeroCopyNic` trait，`profinet_master` 的 `dcp` / `rpc` / `frame` 等协议包也已经是 sans-I/O；两边真正碰自有 FFI 的位置集中在 `cmd/main` 和 profinet 根 facade。
- 因此协议栈保持零 `mokomoking2501/lockwire` 依赖几乎不增加成本，反而保住了 D1 已固化的 `protocol_import_free` 对称边界：Lockwire 不认识协议栈，协议栈也不认识 Lockwire，组合只发生在 `fieldbus_core` 的 provider harness seam。
- MoonECAT 作为 LGPL 且有独立 `mokomoking2501/` 模块身份的协议资产，不依赖 Lockwire 更便于独立发布、复用和许可证边界审计。
- 代价是 live CLI 命令必须迁出协议栈 CLI：MoonECAT 的 `list-if` / `scan` / `read-sii` / `run-zc`，以及 profinet 的 `rpc-b4*` / `pcap-baseline` 等 live 入口，后续应由 `fieldbus_core` 侧 harness 或 companion wrapper 交付。

## 风险与开放问题
- `MoonECAT/hal/native/` 仍存在，因此 D62B 总目标尚未完成。
- `cmd/main --target all` 仍会因 `supported_targets = "+native"` 拒绝 wasm，这是既有 CLI 包策略，不是本轮回归。
- 父 workspace 的宽 `moon check --target all` 仍被 `profinet_master` 既有 live FFI 缺口阻塞，不能作为本轮 MoonECAT 子仓库验收命令。
- `moon info cmd/main` 生成 `_build/.../main.mbti` 成功，但 Windows 拒绝复制到 `cmd/main/pkg.generated.mbti`；本轮已用 `fc.exe` 比对后手动同步生成接口文件。

## 实现目标
- `MoonECAT/cmd/main/moon.pkg`：移除 `hal/native` import。
- `MoonECAT/cmd/main/native_config.mbt`：新增 `ExternalHarnessConfig` 与 provider harness pending 错误。
- `MoonECAT/cmd/main/cli_dispatch.mbt`、`discovery_commands.mbt`、`run_commands.mbt`：native backend 不再打开 `NativeNic` / `NativeZeroCopyNic`。
- `MoonECAT/cmd/main/*_commands.mbt`：把泛型 `@hal.Nic` runner 暴露给 provider harness 复用。
- `MoonECAT/cmd/main/pkg.generated.mbti`：同步 public API 变化。
- `MoonECAT/README.mbt.md`、`MoonECAT/CLAUDE.md`：记录 native backend 迁出边界。

## 来源
- `MoonECAT/cmd/main/moon.pkg`，访问日期 2026-07-02：旧 CLI native import 边界。
- `MoonECAT/cmd/main/cli_dispatch.mbt`、`native_config.mbt`、`run_commands.mbt`，访问日期 2026-07-02：旧 live NIC 打开路径。
- `MoonECAT/hal/mock`、`MoonECAT/runtime`，访问日期 2026-07-02：mock/replay/virtual 回归验证范围。
- `fieldbus_core/moonecat_master_harness/harness.mbt`，访问日期 2026-07-02：provider-owned Lockwire session binding 交付形状。
