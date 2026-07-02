# D60S 剩余 Native C Stub 边界拆分研究

## 范围
- 任务：`D60S-NATIVE-C-STUB-REMAINING-BOUNDARY-SPLIT`
- 运行阶段：Lockwire native C stub / platform owner boundary / offline structure audit
- 证据类别：本地代码、既有研究记录、本地 checker 与 MoonBit tests

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D51S pcap 拆分 | `docs/research/d51s-native-c-stub-engine-boundary-split.md`、`stub_pcap_common.c`、`stub_pcap_writer.c` | pcap artifact writer 已拆成 helper-only common 与 public ABI owner。 | 采纳模式 | D60S 继续使用 header/helper/public owner 分层，而不是新增 runtime API。 |
| D53S FramePool 拆分 | `docs/research/d53s-native-frame-pool-c-stub-split.md`、`stub_frame_pool_*` | FramePool 已按 common/lifecycle/state/io 拆分，并由 catalog/script/test 固定。 | 拒绝继续拆本轮 | 已有细粒度职责矩阵，继续拆会变成机械改名。 |
| D54S common 拆分 | `docs/research/d54s-native-common-c-stub-split.md`、`stub_common_status.c`、`stub_common_handle.c`、`stub_common_bytes.c` | root common 已拆成 status public ABI 与 handle/bytes helper-only owner，但当时保留 `stub_clock.c` 为单文件 highres clock owner。 | 采纳并修正 | 进入 Windows/Linux/STM32 多目标路径后，clock 单文件仍同时承载 Windows、POSIX 与 unsupported 分支，不利于 platform owner 审计。 |
| 当前 clock stub | `lockwire/driver/native/stub_clock.c` | 一个 C 文件内同时包含 Windows `QueryPerformanceCounter`、POSIX `clock_gettime` 与 unsupported fallback。 | 拆分 | 它是当前剩余最明显的 platform 多职责文件；拆分能让 Windows/POSIX/unsupported owner 与 UDP/raw/Npcap 风格一致。 |
| catalog checker | `scripts/check-native-stub-catalog.ps1` | 已校验 C file set、public ABI owner、include lattice、platform gate、fallback mirror。 | 扩展 | D60S 应让 checker 固定 `stub_clock_windows.c`、`stub_clock_posix.c`、`stub_clock_unsupported.c` 的互斥 gate 与 clock source token。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| clock platform owner | `stub_clock_windows.c`、`stub_clock_posix.c`、`stub_clock_unsupported.c` | `moon.pkg` `native-stub`、`native_stub_capability_ledger()` | 保持同一 `lockwire_native_highres_micros` ABI，按预处理 gate 保证单平台只导出一个 owner。 |
| unsupported clock fallback | `fallback_mirror_exports=true` 的 ledger entry | `NativeStubCapabilityLedgerEntry` | 与 Npcap/raw/UDP unsupported 文件一样可审计；不依赖 MoonBit fallback 才知道 unsupported native path。 |
| checker policy | clock exact export set + platform token check | `scripts/check-native-stub-catalog.ps1` | 能发现文件遗漏、平台 gate 反向、Windows/POSIX clock source 被误删或重新合并。 |
| MoonBit tests | `clock_split_responsibilities()` | `native_test.mbt` | 用白盒 responsibility matrix 固定三文件职责，不改变 public wrapper API。 |

## 风险与开放问题
- 同一个 `lockwire_native_highres_micros` 符号会出现在三个 C 文件中；必须依靠互斥预处理 gate 保证单个平台只导出一个定义。
- 这轮只拆 platform owner，不新增 STM32/ThreadX clock C stub；嵌入式 BSP/ThreadX clock hook 仍由 D59/L2D 后续承接。
- 本轮仍不打开 NIC、不运行 pcap/tshark、不证明真实设备互操作。

## 实现目标
- `lockwire/driver/native/stub_clock_windows.c`：Windows highres clock owner。
- `lockwire/driver/native/stub_clock_posix.c`：POSIX highres clock owner。
- `lockwire/driver/native/stub_clock_unsupported.c`：非 Windows/POSIX native unsupported mirror。
- `lockwire/driver/native/moon.pkg`：同步 native-stub C file list。
- `lockwire/driver/native/stub_catalog.mbt`：同步 declared files、module catalog 与 capability ledger。
- `lockwire/driver/native/native_test.mbt`：新增 clock split responsibility matrix。
- `scripts/check-native-stub-catalog.ps1`：校验 clock 三文件 export set、include lattice 与平台 gate。
- `lockwire/README.mbt.md`、`TASKS.md`：回填边界和验证证据。

## 来源
- `TASKS.md`，访问日期 2026-07-02：`D60S-NATIVE-C-STUB-REMAINING-BOUNDARY-SPLIT` 验收边界。
- `lockwire/driver/native/stub_clock.c`，访问日期 2026-07-02：拆分前 highres clock 单文件实现。
- `lockwire/driver/native/stub_catalog.mbt`，访问日期 2026-07-02：C stub catalog 与 capability ledger 现状。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-02：native C stub 源码级审计脚本。
- `docs/research/d51s-native-c-stub-engine-boundary-split.md`，访问日期 2026-07-02：pcap helper/public owner 拆分模式。
- `docs/research/d53s-native-frame-pool-c-stub-split.md`，访问日期 2026-07-02：FramePool 多 owner 拆分模式。
- `docs/research/d54s-native-common-c-stub-split.md`，访问日期 2026-07-02：common/status/helper 与旧 clock owner 边界。
