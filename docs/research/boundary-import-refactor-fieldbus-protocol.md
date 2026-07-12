# fieldbus-protocol 边界 import 重构研究

## 范围
- 任务：消除 `check-package-boundaries.ps1` / `lockwire/test/package_boundary` oracle 报告的 5 个 `fieldbus-protocol-no-os-capability-source` 边界违例，方式是重构 fieldbus_core 包使其不直接 import lockwire runtime（而非放宽规则）。
- 用户裁决（2026-07-08）：方向选"重构这些包不直接 import lockwire runtime"；`fieldbus_core/cmd/main` 的 live-scan 命令挪到 isoproject 入口；2 个 live adapter 的 `for "test"` import 由 checker 不计入生产边界。
- 证据类别：本地（包边界静态审计 + wasm-gc/native 构建契约）。

## 现有实现综述

### 5 个违例（git HEAD 原始 ps1 与 thinned checker 逐条一致）

| # | 包 | import | 性质 | 解决工作流 |
| --- | --- | --- | --- | --- |
| 1 | `fieldbus_core/cmd/main` | `mokomoking2501/lockwire/driver/native` | 生产（入口构造 `@native.NpcapKind`/`RawSocketKind`） | WS2 挪到 isoproject |
| 2 | `fieldbus_core/moonecat_live_adapter` | `mokomoking2501/lockwire/driver/native` | `for "test"`（测试构造 kind 变体） | WS3 checker 排除 |
| 3 | `fieldbus_core/profinet_live_adapter` | `mokomoking2501/lockwire/driver/native` | `for "test"`（测试构造 kind 变体） | WS3 checker 排除 |
| 4 | `fieldbus_core/provider_handoff_evidence` | `mokomoking2501/lockwire/driver` | 生产（库级，取 readiness matrix/targets） | WS1 facade 切换 |
| 5 | `fieldbus_core/provider_handoff_evidence` | `mokomoking2501/lockwire/hal` | 生产（库级，取 threadx evidence plan） | WS1 facade 切换 |

### 规则与豁免现状
- `fieldbus-protocol-no-os-capability-source` 规则（`package_boundary.mbt::count_fieldbus_protocol_runtime_deps`）：`fieldbus_core/` 前缀且**非** `*_harness` 的包禁止 import `real_only_lockwire_prefixes`（driver/native、os、hal、reactor）+ `mokomoking2501/lockwire/driver`。
- `*_harness` 包（moonecat/profinet_master_harness）已豁免（`is_fieldbus_harness_package` 过滤），其 `mokomoking2501/lockwire/driver` import 不计。
- `mokomoking2501/lockwire/live_transport`（adapter 用的 `@live`）**不在**禁止列表，是合法 prod import。
- root `mokomoking2501/lockwire`（Lockwire.mbt facade）**不在**禁止列表（它比所有 forbidden 前缀短，`starts_with_any` 不命中），且在 wasm-gc 可构建。

### 关键约束（影响可行性）
1. **extenum kind 构造器在 `driver/native`**：`NpcapKind`/`RawSocketKind` 变体由 `driver/native/live_transport_plugin.mbt` 的 `extenum @live.LiveTransportKind += {...}` 扩展。base `live_transport` 无法构造这些变体；构造它们必须引用 `driver/native`。
2. **handler 注册依赖 `driver/native` 链接**：`live_transport_kind_label`、`register_live_transport_open` 等 handler 在 `driver/native` 的 `init` 里注册。未链接 `driver/native` 时 handler 不注册，`from_label`/live I/O 都不工作。
3. **入口跑 native live scan 必须链接 `driver/native`**：链接靠 import 触发。故入口点无法做到"零 runtime import"——只能把命令挪到不受 fieldbus-protocol 规则约束的层（isoproject），或给规则加入口豁免。用户选前者。
4. **`for "test"` 是测试依赖，非生产架构**：测试链接被测 runtime 是预期行为。包内重构无法移除（handler 仍需 driver/native 链接）；干净解法是让 checker 区分 prod/test import。

### 现有入口与 facade
- `fieldbus_core/cmd/main`：`is-main`，已有 harness-handoffs/coverage/run-plan/exec +（上轮新增）oracle-check dispatch。仅 2 个 live-scan 命令用 `@native`/`@live`/`@mcat`。
- `lockwire/Lockwire.mbt`：`pub using @driver` re-export `link_readiness_matrix_report`/`link_readiness_targets`/`LinkReadinessTarget`/`LinkReadinessTargetKind`；`pub using @hal` re-export `threadx_evidence_plan_report`。facade 拉入 `driver/native` 的 C stub，但 wasm-gc fallback stub 能编译（`moon check lockwire --target wasm-gc` 通过）。
- `isoproject`：顶层编排层，不受 fieldbus-protocol 规则约束（规则只 filter `fieldbus_core/`）。已有 `bottom_layer_operator_acceptance` import `provider_handoff_evidence`；无 `is-main` 入口。

## 抽象与接口提案

### WS1 — evidence facade 切换（修 #4 #5，库级）
`fieldbus_core/provider_handoff_evidence` 把 `@driver`/`@hal` 换成 root `mokomoking2501/lockwire` @lockwire：
- moon.pkg：删 `mokomoking2501/lockwire/driver`/`mokomoking2501/lockwire/hal`，加 `mokomoking2501/lockwire` @lockwire。
- evidence.mbt：`@driver.{link_readiness_matrix_report,link_readiness_targets,LinkReadinessTarget(×2)}` → `@lockwire.*`；`@hal.threadx_evidence_plan_report` → `@lockwire.threadx_evidence_plan_report`。
- 代价：传递拉入 `driver/native` C stub；wasm-gc fallback 可构建，evidence 的 `replaces_*`/`live_io_evidence=false` 不变（仍不执行 live I/O）。

### WS2 — live-scan 挪到 isoproject 入口（修 #1，生产入口）
新建 `isoproject/cmd/main`（`is-main`）承载 2 个 live-scan 命令；`fieldbus_core/cmd/main` 删 2 分支 + 对应 import，零 `@native`。
- 新入口 moon.pkg：`mokomoking2501/lockwire/driver/native` @native、`mokomoking2501/fieldbus_core/profinet_live_adapter` @live、`mokomoking2501/fieldbus_core/moonecat_live_adapter` @mcat、`moonbitlang/core/encoding/utf8`、`moonbitlang/core/env`。不设 `supported_targets`（wasm-gc no-live fallback、native live，与现状一致）。
- 移植 `profinet-live-scan`/`moonecat-live-scan` 两分支 + arg helpers（parse_text_option/parse_int_option/has_flag/parse_positive_int_text）+ print_help。
- isoproject/moon.mod 无需新依赖（lockwire + fieldbus_core 已在）。
- fieldbus_core/cmd/main moon.pkg 删 `@native`/`@live`(live_adapter)/`@mcat`(live_adapter)；保留 @moonecat/@profinet(master_harness)/@evidence/utf8/env/fs/sys。

### WS3 — checker 区分 prod/test imports（修 #2 #3，test-only）
`PackageBoundaryDescriptor` 加 `test_imports : Array[String]`；所有 count 函数只迭代 `pkg.imports`（prod），test-only 天然不计入任何规则。
- `package_boundary.mbt`：struct +`test_imports`；report +`test_import_count`（可见性，**不**入 `passes()`）；`package_boundary_descriptor_from_json` 解析 `test_imports`（optional，缺省 `[]`）。
- ps1 `check-package-boundaries.ps1`：discovery 按块区分——`import { ... } for "test"` → test_imports；其余（无 `for` 或 `for "<target>"`）→ imports。descriptor JSON 带 `test_imports`。
- 测试：`valid_packages()`/内联构造补 `test_imports: []`；新增 fieldbus 包带 forbidden `test_imports` 但 prod 干净时仍 PASS 的正例。

### 路由规则（moon.pkg import 块）
- `import { ... }` → prod imports。
- `import { ... } for "test"` → test_imports（不计入边界规则）。
- `import { ... } for "<build-target>"`（如 wasm-gc/native/js）→ prod imports（构建条件，仍是生产架构）。

## 非目标与 live 验证边界
- 不放宽 fieldbus-protocol 规则、不给 fieldbus_core 包加生产豁免（is-main 除外不适用——WS2 直接挪走）。
- 不打开 NIC、不跑 Linux raw 权限实跑、不编译/烧录 STM32/ThreadX、不声明 pcap/tshark 或设备互操作 evidence（与 D77b 一致）。
- 不改 `driver/native` 的 extenum/handler 注册机制；不引入 `live_transport_kind_from_label` 工厂（用户未选该路径，且无法消除 test-only import）。
- master_harness 的合法 `mokomoking2501/lockwire/driver` import 保持豁免，不动。

## 预期结果
WS1+WS2+WS3 后 `fieldbus_protocol_runtime_dependency_count` 5→0；thinned checker `package_boundary_check=PASS`（workspace 84 个 tracked moon.pkg 全 prod 干净）。evidence `moon test`、package_boundary `moon test`、新入口 + fieldbus cmd/main `moon check --target native+wasm-gc` 通过；workspace wasm-gc 无回归。
