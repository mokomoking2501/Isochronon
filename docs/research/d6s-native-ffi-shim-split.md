# D6S Native FFI Shim Split 研究

## 范围

- 任务：`D6S-NATIVE-FFI-SHIM-SPLIT`
- 运行阶段：Lockwire native driver 本地能力拆分
- 证据类别：本地代码、本地脚本、target gate、native/fallback 编译与 smoke tests
- 非目标：不新增 raw packet send/recv、Npcap live capture、DMA/AF_XDP、pcap/tshark 或真实 NIC evidence；真实 adapter 仍归 `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED`。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D5S C stub catalog | `lockwire/driver/native/stub_catalog.mbt` | 已把 C stub 拆为 common、clock、pcap、UDP Windows/Posix、Npcap loader/listing/unsupported、FramePool，并有 `native_stub_module_report()` 校验 C 文件清单。 | 采纳并扩展 | D6S 在同一 catalog 增加 MoonBit native/fallback FFI shim 文件族。 |
| Native package target gate | `lockwire/driver/native/moon.pkg` | 原先只有 `ffi_native.mbt` 进入 native target、`ffi_fallback.mbt` 进入 non-native target。 | 拆分 | 单体 shim 无法审计能力族边界，且和 D5S C 文件族不对齐。 |
| FFI implementation | `ffi_native.mbt` / `ffi_fallback.mbt` | 单文件同时承载 common error/version、highres clock、pcap writer、Npcap probe/listing、UDP socket、FramePool wrapper。 | 按能力族迁移 | 保留 `ffi_*` wrapper 名称，移动到能力族文件，避免修改 `native.mbt` 调用面。 |
| Static catalog script | `scripts/check-native-stub-catalog.ps1` | 只比较 `moon.pkg` `native-stub` C 文件和 catalog `c_files`。 | 扩展 | 需要同时审计 native/fallback shim target gate 与 catalog `native_ffi_files` / `fallback_ffi_files`。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| shim 文件族 | `native_ffi_files` / `fallback_ffi_files` | `NativeStubModuleDescriptor` | 每个 C stub module 可以声明对应 MoonBit shim；UDP/Npcap 多个 C 文件共享同一能力族 shim。 |
| package mirror | `native_stub_declared_native_ffi_files()` / `native_stub_declared_fallback_ffi_files()` | `lockwire/driver/native` | 用 MoonBit 常量镜像 `moon.pkg` target gate，便于 package tests 和 root facade 审计。 |
| catalog mirror | `native_stub_catalog_native_ffi_files()` / `native_stub_catalog_fallback_ffi_files()` | `lockwire/driver/native` | 从 descriptor 去重导出能力族 shim 文件集合，和 declared lists 比较。 |
| report gate | `NativeStubModuleReport` 新增 shim count/missing/extra 字段 | tests、root facade、TASKS evidence | 让 `report.passes()` 同时证明 C stub 和 MoonBit shim 文件族未漂移。 |
| script gate | `scripts/check-native-stub-catalog.ps1` | 本地验证命令 | 静态比较 `moon.pkg` 的 C stub/native shim/fallback shim 与 catalog，避免手动漏改。 |

## 风险与开放问题

- UDP 和 Npcap 的 C stub 是多个 platform/role 文件，但 MoonBit shim 是一个能力族文件；catalog 需要按 unique shim 文件集合审计，而不是强行一 C 文件对应一 shim 文件。
- `ffi_*` wrapper 仍是 package-private 名称；拆分不能改变 `native.mbt` public API，也不能改变 fallback 的 unsupported 语义。
- `stub_npcap_unsupported.c` 仍是 native target 中的 unsupported symbol provider，不代表 fallback backend；MoonBit fallback 仍由 `ffi_npcap_fallback.mbt` 承担。
- 真实 raw/live adapter 不在本轮范围内；任何新增字段都只能说明文件边界和 target gate，不能说明 live backend 已实现。

## 实现目标

- `lockwire/driver/native/ffi_*_native.mbt`：按 common、clock、pcap、Npcap、UDP、FramePool 拆分 native extern wrapper。
- `lockwire/driver/native/ffi_*_fallback.mbt`：按同一能力族拆分 non-native fallback wrapper。
- `lockwire/driver/native/moon.pkg`：用 target gate 显式声明 native/fallback shim 文件集合。
- `lockwire/driver/native/stub_catalog.mbt`：为 descriptor/report 增加 shim 文件族和 missing/extra 校验。
- `scripts/check-native-stub-catalog.ps1`：同时校验 C stub、native shim、fallback shim 与 catalog。
- `lockwire/driver/native/native_test.mbt`、`lockwire/Lockwire_test.mbt`：覆盖新 report 字段和 root facade re-export。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D6S 任务验收与 raw/live NIC blocker。
- `docs/research/d5s-native-stub-module-catalog.md`，访问日期 2026-07-01：前置 C stub catalog 拆分证据。
- `lockwire/driver/native/moon.pkg`，访问日期 2026-07-01：native-stub 列表与 target gate。
- `lockwire/driver/native/stub_catalog.mbt`，访问日期 2026-07-01：C stub descriptor/report 现有实现。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-01：静态 catalog mirror 校验入口。
