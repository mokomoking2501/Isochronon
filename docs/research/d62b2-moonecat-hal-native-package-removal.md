# D62B2 MoonECAT hal/native 包删除研究

## 范围
- 任务：在 MoonECAT 独立子仓库中删除旧 `hal/native` C stub/native FFI 包，保留 MoonECAT 作为纯协议栈、runtime、mock/replay 与 HAL trait provider。
- 运行阶段：offline/static + MoonECAT native/mock/runtime/cmd 回归；不打开 NIC。
- 证据类别：本地源码审查、本地 MoonBit 验证、父仓库 D62A/D62B1 研究记录。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D62A binding descriptor | `fieldbus_core/moonecat_master_harness/harness.mbt` | 已把 MoonECAT HAL trait 到 Lockwire native session/frame-pool/clock substrate 的 binding descriptor 放在 provider-owned harness seam。 | 采纳 | 证明 live NIC owner 不需要在 MoonECAT 内部。 |
| D62B1 CLI detach | `MoonECAT/cmd/main/` | `cmd/main` 已移除 `hal/native` import，`native*` backend 只输出 provider harness pending，并公开泛型 `@hal.Nic` runner。 | 采纳 | 删除 `hal/native` 前的主要编译依赖已经断开。 |
| 旧 native package | `MoonECAT/hal/native/` | 包含 `moon.pkg`、MoonBit native/fallback FFI、`NativeNic`、`NativeZeroCopyNic`、Npcap/raw socket C stubs 与 tests。 | 拒绝保留 | 与“Lockwire 拥有 NIC/session C ABI，协议栈零 Lockwire 依赖”边界冲突。 |
| MoonECAT protocol/runtime | `MoonECAT/protocol/`、`MoonECAT/runtime/`、`MoonECAT/mailbox/` | 只依赖 `@hal.Nic`、`@hal.ZeroCopyNic` 等公开 trait，不依赖 `hal/native`。 | 采纳 | 删除 native package 不应影响协议栈主体。 |
| 历史项目文档 | `MoonECAT/project_workflow/`、`MoonECAT/MoonECAT项目申报书.md` | 记录旧 native backend 里程碑、实机证据和历史链接。 | 保留为历史 | 不作为当前开发指导面；删除包后仍可通过 git history 审计旧实现。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| MoonECAT live 边界 | provider harness owns live NIC | `fieldbus_core/moonecat_master_harness` | 避免 MoonECAT import `mokomoking2501/lockwire`，也避免 MoonECAT 继续拥有 native C ABI。 |
| MoonECAT 可复用面 | 泛型 `@hal.Nic` / `@hal.ZeroCopyNic` runner | `MoonECAT/cmd/main/*_commands.mbt`、`runtime/` | harness 可以提供自己的 NIC wrapper 并调用 MoonECAT 协议逻辑。 |
| 文档指导面 | migration note | `README.mbt.md`、`CLAUDE.md`、`docs/ARCHITECTURE.md`、`docs/NATIVE_*` | 防止后续开发继续按旧 `hal/native/moon.pkg` 方式添加 C stubs。 |
| 历史证据 | git history / historical docs | `project_workflow/` | 保留旧实机记录语境，但不把它当当前 package surface。 |

## 风险与开放问题
- 本轮删除 MoonECAT 自有 live backend，不复现 live `list-if` / `scan` / `read-sii`；这些入口继续由 provider harness pending 承接。
- 历史文档仍包含旧 `hal/native` 路径，属于历史记录而非当前开发指导。
- `MoonECAT/cmd/main --target all` 仍因 CLI package 既有 `supported_targets = "+native"` 拒绝 wasm；这不是 native package 删除回归。
- `profinet_master` 仍有自有 FFI，后续由 D63 迁移。

## 实现目标
- `MoonECAT/hal/native/`：删除 `moon.pkg`、MoonBit native/fallback FFI、C stubs、tests 与 `pkg.generated.mbti`。
- `MoonECAT/README.mbt.md`、`MoonECAT/CLAUDE.md`：说明 MoonECAT 不再拥有 native FFI。
- `MoonECAT/docs/ARCHITECTURE.md`、`docs/NATIVE_FFI_SAFETY.md`、`docs/NATIVE_BACKEND_PLAN.md`、`docs/BACKEND_RELEASE_MATRIX.md`、`docs/ZERO_COPY_HAL_DESIGN.md`：更新当前指导面到 Lockwire/provider harness 边界。
- `MoonECAT/hal/mock/recording_nic_adapter.mbt`：移除当前注释中的旧 `NativeNic` 指代。

## 来源
- `docs/research/d62a-moonecat-lockwire-session-binding.md`，访问日期 2026-07-02：provider-owned binding descriptor 边界。
- `docs/research/d62b1-moonecat-cli-native-detach.md`，访问日期 2026-07-02：MoonECAT CLI 已脱离 `hal/native` import。
- `MoonECAT/hal/native/`，访问日期 2026-07-02：待删除的旧 C stub/native FFI 包。
- `MoonECAT/cmd/main/`，访问日期 2026-07-02：provider harness pending 与 public generic runner。
- `MoonECAT/protocol/`、`MoonECAT/runtime/`、`MoonECAT/mailbox/`，访问日期 2026-07-02：协议栈主体无 native package import。
