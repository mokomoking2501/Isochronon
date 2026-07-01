# D54S Native Common C Stub 拆分研究

## 范围

- 任务：`D54S-NATIVE-COMMON-C-STUB-SPLIT`
- 运行阶段：Lockwire native driver root helper substrate
- 证据类别：本地

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 当前 common stub | `lockwire/driver/native/stub_common.c` | 单文件同时持有 last error 状态、`stub_version` / `last_error_*` public ABI、handle allocator helper 与 u16 network byte-order helper。 | 拒绝原状 | 根级 helper 继续混合 public ABI 与 helper-only 职责，后续 adapter 扩展时难以审计 common 依赖是否被滥用。 |
| 当前 common header | `lockwire/driver/native/stub_common.h` | 声明 `LOCKWIRE_NATIVE_OK`、`lockwire_native_set_error`、handle helper 与 u16 byte-order helper，不声明 `MOONBIT_FFI_EXPORT` public ABI。 | 采纳 | header 已经接近 shared helper contract，应继续保持无 public ABI roster。 |
| 当前 clock stub | `lockwire/driver/native/stub_clock.c` | 单文件独占 `lockwire_native_highres_micros`，内部按 Windows `QueryPerformanceCounter` 与 POSIX `clock_gettime` 分支实现。 | 采纳并补约束 | clock 本身无需拆成多个文件，但需要被 checker 固定为只输出 highres clock ABI，且不承载 common helper。 |
| D51/D53 拆分模式 | `stub_pcap_*`、`stub_frame_pool_*`、`scripts/check-native-stub-catalog.ps1`、`native_test.mbt` | header 只声明 helper contract，common/helper-only 文件不得导出 `MOONBIT_FFI_EXPORT`，public ABI owner 由 catalog/script/test exact-set 固定。 | 采纳 | D54S 应把同样规则下沉到 root common/clock，避免根级文件成为新的单体。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| error/status owner | `stub_common_status.c` | `lockwire_native_set_error` helper 与 `lockwire_native_stub_version` / `lockwire_native_last_error_*` public ABI | last error 状态必须和 public error query ABI 放在同一 owner，避免跨文件状态漂移。 |
| handle helper owner | `stub_common_handle.c` | `lockwire_native_handle_alloc`、`lockwire_native_handle_is_valid` | handle helper 被 pcap、UDP、Npcap、raw socket、FramePool 复用，应保持 helper-only。 |
| byte-order helper owner | `stub_common_bytes.c` | `lockwire_native_u16_to_network`、`lockwire_native_u16_from_network` | byte-order helper 是协议/adapter 共用低层工具，不应和 error status public ABI 混在一起。 |
| clock owner | `stub_clock.c` | `lockwire_native_highres_micros` | 保持单一 public ABI owner，并由 checker 固定平台分支和无 live I/O。 |

## 风险与开放问题

- 本轮只拆根级 C stub 文件，不改变 MoonBit wrapper 名称或 public API。
- `stub_common.h` 会继续声明 helper contract；若未来需要更多 shared helper，应同步 catalog、MoonBit tests 与 checker。
- 本轮不新增真实 NIC、pcap/tshark、DMA/AF_XDP/live zero-copy 或设备互操作 evidence。

## 实现目标

- `lockwire/driver/native/stub_common_status.c`：迁移 last error 状态、`lockwire_native_set_error` 与 common public ABI。
- `lockwire/driver/native/stub_common_handle.c`：迁移 handle helper。
- `lockwire/driver/native/stub_common_bytes.c`：迁移 u16 network byte-order helper。
- `lockwire/driver/native/moon.pkg`、`stub_catalog.mbt`、`native_test.mbt`：同步 C 文件清单、catalog、capability ledger 和 responsibility matrix。
- `scripts/check-native-stub-catalog.ps1`：新增 common/clock include lattice、public ABI exact-set、helper-only exact-set 与 clock platform gate 检查。
- `TASKS.md`：完成后归档 D54S 并保持 `D1V` locked。

## 来源

- `TASKS.md`，访问日期 2026-07-02：`D54S-NATIVE-COMMON-C-STUB-SPLIT` 验收边界。
- `lockwire/driver/native/stub_common.c`，访问日期 2026-07-02：当前 root common 混合职责。
- `lockwire/driver/native/stub_clock.c`，访问日期 2026-07-02：当前 highres clock public ABI owner。
- `lockwire/driver/native/stub_catalog.mbt`，访问日期 2026-07-02：native stub catalog 与 capability ledger。
- `lockwire/driver/native/native_test.mbt`，访问日期 2026-07-02：现有 split responsibility matrix 测试模式。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-02：C stub 源码级 checker。
