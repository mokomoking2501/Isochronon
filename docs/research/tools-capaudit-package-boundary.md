# TOOLS-CAPAUDIT-PACKAGE-BOUNDARY 包边界静态审计研究

## 范围
- 任务：为 Lockwire / Fieldbus / 工程包增加包边界与能力源静态审计，避免 sim/wasm profile 混入 OS、HAL、FFI 或 live runtime 依赖。
- 运行阶段：offline/static audit。
- 证据类别：本地源码、本地计划文档、本地任务清单。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire 计划 | `docs/lockwire-plan.md` §2.3、§4.2、§11.1 | `sim-wasm` 不应依赖 C FFI、raw NIC、zenoh-pico；协议包、设备模型包、profile 包不得 import OS 能力源；由 `tools/capaudit` 检查。 | 采纳 | 这是本任务的直接边界纪律。 |
| 当前 tracked package manifests | `git ls-files *moon.pkg` | 父仓库 tracked `moon.pkg` 包含 `lockwire`、`isocontract`、`concord`、`fieldbus_core`；`MoonECAT/` 与 `profinet_master/` 是本地参考/资产目录，不应被本工具误收进父仓库交付扫描。 | 采纳 | 静态审计以 tracked manifests 为输入，避免未跟踪参考仓库影响父仓库提交。 |
| Lockwire wasm 包 | `lockwire/wasm/moon.pkg` | 仅 import `mokomoking2501/lockwire/core`、`mokomoking2501/lockwire/sim`、`mokomoking2501/lockwire/trace`。 | 采纳 | 可作为 `sim-wasm` profile 不混入 real-only runtime 的当前正例。 |
| Native driver 包 | `lockwire/driver/native/moon.pkg` | 唯一声明 `"native-stub"` 与 native-gated `ffi_*_native.mbt` 的 tracked manifest。 | 采纳 | native C/FFI 能力源应集中在该包；其他包只能经描述符或 provider descriptor 间接声明能力。 |
| Provider harness 包 | `fieldbus_core/moonecat_master_harness/moon.pkg`、`fieldbus_core/profinet_master_harness/moon.pkg` | 只 import `mokomoking2501/lockwire/driver`，不 import `lockwire/driver/native`、OS/HAL 或具体外部协议控制库。 | 采纳 | 符合“Lockwire 定义验收形状，provider 交付 descriptor”的边界裁决。 |
| 协议资产适配包 | `fieldbus_core/moonecat_medium_evidence_adapter/moon.pkg`、`fieldbus_core/profinet_trace_bridge/moon.pkg` | 允许 import 本地协议资产包以做 adapter/bridge，但不应 import `mokomoking2501/lockwire/os`、`mokomoking2501/lockwire/hal`、`mokomoking2501/lockwire/driver/native` 或 `mokomoking2501/lockwire/reactor`。 | 部分采纳 | 本任务不把“引用协议资产”误判成 OS/hal/FFI 污染，只审计其是否越界使用 Lockwire 能力源。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 扫描输入 | tracked `moon.pkg` manifests | `scripts/check-package-boundaries.ps1` | 与父仓库提交边界一致，避免本地参考仓库和未跟踪资产产生假阳性。 |
| real-only 能力源 | `mokomoking2501/lockwire/driver/native`、`mokomoking2501/lockwire/os`、`mokomoking2501/lockwire/hal`、`mokomoking2501/lockwire/reactor` | 静态 import prefix rule | 对应 OS/HAL/native/live event-loop 能力源，不需要执行代码即可审计。 |
| deterministic profile | `lockwire/sim`、`lockwire/scenario`、`lockwire/trace`、`lockwire/fault`、`lockwire/resource`、`lockwire/observe`、`lockwire/wasm` | PASS/FAIL report | 这些包必须保持可裁剪、可 wasm 或离线复放，不应直接依赖 live runtime。 |
| wasm zenoh guard | import id 中包含 `zenoh` 的 runtime/package | pattern rule | 避免只按前缀匹配而漏掉 `zenoh-pico` 或带组织名前缀的 zenoh runtime 包。 |
| provider harness | `fieldbus_core/*_harness/moon.pkg` | descriptor-only rule | 允许 import `mokomoking2501/lockwire/driver` 的中立 descriptor，但禁止 import native driver、OS/HAL/reactor 或具体 provider implementation。 |
| Lockwire 反向污染 | `lockwire/**/moon.pkg` | reverse dependency rule | Lockwire 是底座，不应 import `fieldbus_core`、`concord`、`isocontract`、`MoonECAT` 或 `profinet_master`。 |

## 风险与开放问题
- 当前工具只解析 `moon.pkg` import block 与少量 native target placement，不解析 `.mbt` 源码中的符号使用；这是有意的第一层包边界审计。
- `lockwire/moon.pkg` 是 facade，当前允许 re-export `driver/native`、`os`、`hal`、`reactor`；profile 裁剪是否应改成多 facade 包，留给后续工程 profile 任务。
- 协议资产 adapter 可以 import 本地 `MoonECAT` / `profinet_master` 资产包；这不等于 live validation，不能替代 blocked live evidence。

## 实现目标
- `scripts/check-package-boundaries.ps1`：扫描 tracked `moon.pkg`，输出 PASS/FAIL，覆盖 wasm、deterministic Lockwire、fieldbus protocol、provider harness、Lockwire reverse dependency、native-stub placement。
- `README.mbt.md`、`lockwire/README.mbt.md`：记录静态审计命令。
- `TASKS.md`：归档 `TOOLS-CAPAUDIT-PACKAGE-BOUNDARY` 并记录验证命令与 live 边界。

## 来源
- `TASKS.md`，访问日期 2026-07-01：`TOOLS-CAPAUDIT-PACKAGE-BOUNDARY` 验收要求。
- `docs/lockwire-plan.md`，访问日期 2026-07-01：§2.3 native/wasm 分工、§4.2 依赖法则、§11.1 backend profile。
- `lockwire/wasm/moon.pkg`，访问日期 2026-07-01：当前 wasm profile import 正例。
- `lockwire/driver/native/moon.pkg`，访问日期 2026-07-01：当前 native-stub 与 FFI target 集中位置。
- `fieldbus_core/moonecat_master_harness/moon.pkg`、`fieldbus_core/profinet_master_harness/moon.pkg`，访问日期 2026-07-01：provider harness descriptor-only 正例。
