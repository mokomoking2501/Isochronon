# D6S Native FFI Shim Split 研究

## 范围

- 来源文档：`TASKS.md`、`docs/research/d5s-native-stub-module-catalog.md`
- 阶段：Lockwire native driver 本地能力拆分
- 所需证据：`lockwire/driver/native/moon.pkg` 的 target gate、`ffi_native.mbt` / `ffi_fallback.mbt` 的 symbol family、`stub_catalog.mbt` 的 C 文件族清单、native 与 non-native fallback 编译结果

## 开放问题

- MoonBit package target gate 是否适合按能力族拆分多个 `ffi_*_native.mbt` 与 `ffi_*_fallback.mbt` 文件，还是应保留少量聚合 shim。
- D5S catalog 是否需要新增 MoonBit shim 文件族字段，以校验 C stub 与 FFI shim 的一一对应。
- fallback shim 的 unsupported 行为应按 symbol family 拆分，还是保持统一错误语义以减少漂移。
- 真实 raw packet send/recv、Npcap live capture、DMA/AF_XDP 等能力仍属于 locked validation，不能在本任务中用本地 smoke 代替。
