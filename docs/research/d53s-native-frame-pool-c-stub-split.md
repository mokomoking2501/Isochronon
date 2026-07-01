# D53S Native FramePool C Stub 拆分研究

## 范围

- 任务：`D53S-NATIVE-FRAME-POOL-C-STUB-SPLIT`
- 运行阶段：Lockwire native driver 本地 buffer/slot substrate
- 证据类别：本地

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 当前 FramePool stub | `lockwire/driver/native/stub_frame_pool.c` | 单文件同时持有 pool table、slot helper、create/destroy/acquire/release、mark/query 状态机和 write/read/copy public ABI。 | 拒绝原状 | 文件职责过宽，后续 native capture、copy/borrow lifecycle 或 zero-copy 形状扩展时难以审计 public ABI owner。 |
| D51 pcap 拆分 | `docs/research/d51s-native-c-stub-engine-boundary-split.md`、`stub_pcap.h`、`stub_pcap_common.c`、`stub_pcap_writer.c` | header 只声明 shared helper contract，common 不导出 `MOONBIT_FFI_EXPORT`，writer 独占 public ABI owner，并由 catalog/script/test 固定。 | 采纳 | FramePool 可沿用 header/helper-only/public-owner 分层，但需要比 pcap 多拆一层状态机与 I/O。 |
| D43 capability ledger | `lockwire/driver/native/stub_catalog.mbt`、`scripts/check-native-stub-catalog.ps1` | 已按 C 文件记录 capability family、phase、target gate、live boundary、public symbols、wrapper names、helper-only 和 fallback mirror。 | 采纳 | D53S 应把 FramePool 从单个 `frame-pool` entry 扩展成 common/lifecycle/state/io entries。 |
| MoonBit FFI shim | `ffi_frame_pool_native.mbt`、`ffi_frame_pool_fallback.mbt` | MoonBit wrapper 名称已覆盖 15 个 FramePool ABI，native target 走 C extern，non-native target 走 MoonBit fallback。 | 采纳 | 拆分 C owner 不改变 MoonBit 调用面，保持 native/wasm fallback 行为不变。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| shared helper contract | `stub_frame_pool.h` | 只声明 `LockwireNativeFramePool`、capacity/state 常量和 helper 函数 | header 不声明 public FFI ABI，避免 helper 与 MoonBit extern owner 混在一起。 |
| pool table/helper | `stub_frame_pool_common.c` | `handle_alloc/release/get/slot_is_valid/slot_ptr/bounds_ok` | helper-only 文件不得出现 `MOONBIT_FFI_EXPORT`，由 checker fail-fast。 |
| lifecycle owner | `stub_frame_pool_lifecycle.c` | `create/destroy/acquire/acquire_rx/release` | pool 生命周期和 slot 分配属于本地 buffer lifecycle，不和 copy/read/write 混放。 |
| state owner | `stub_frame_pool_state.c` | `mark_filled/mark_sending/mark_sent/mark_received/free_count/slot_state/slot_length` | 状态转换是独立的 acceptance surface，后续能单独审计 capture-to-FramePool 状态流。 |
| I/O owner | `stub_frame_pool_io.c` | `write/read_into/copy` | copy/borrow 数据面独立，便于后续验证 local buffer 与 live adapter 的边界。 |

## 风险与开放问题

- 本轮只拆本地 FramePool C 文件，不引入 DMA/AF_XDP/live zero-copy。
- `LockwireNativeFramePool` 结构放入 header 后会成为 C stub 内部共享 contract，但仍不是 MoonBit public API。
- public ABI owner 变更必须同步 `moon.pkg`、`native_stub_module_catalog()`、`native_stub_capability_ledger()`、`native_test.mbt` 和 `check-native-stub-catalog.ps1`。

## 实现目标

- `lockwire/driver/native/stub_frame_pool.h`：新增 shared helper contract。
- `lockwire/driver/native/stub_frame_pool_common.c`：新增 helper-only pool table 与 bounds helper。
- `lockwire/driver/native/stub_frame_pool_lifecycle.c`：迁移 lifecycle public ABI。
- `lockwire/driver/native/stub_frame_pool_state.c`：迁移 state public ABI。
- `lockwire/driver/native/stub_frame_pool_io.c`：迁移 write/read/copy public ABI。
- `lockwire/driver/native/moon.pkg`、`stub_catalog.mbt`、`native_test.mbt`、`scripts/check-native-stub-catalog.ps1`：同步清单、ledger、责任矩阵和源码检查。
- `TASKS.md`：完成后归档 D53S 并保持 `D1V` locked。

## 来源

- `TASKS.md`，访问日期 2026-07-02：`D53S-NATIVE-FRAME-POOL-C-STUB-SPLIT` 验收边界。
- `lockwire/driver/native/stub_frame_pool.c`，访问日期 2026-07-02：当前单体 FramePool C stub。
- `docs/research/d51s-native-c-stub-engine-boundary-split.md`，访问日期 2026-07-02：pcap header/common/writer 拆分模式。
- `lockwire/driver/native/stub_catalog.mbt`，访问日期 2026-07-02：D43 capability ledger 现有结构。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-02：native C stub 源码级审计脚本。
