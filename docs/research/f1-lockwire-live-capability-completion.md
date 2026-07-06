# F1 Lockwire 实机底层能力补齐研究

## 范围
- 任务：`F1-LOCKWIRE-LIVE-CAPABILITY-COMPLETION`
- 运行阶段：底层 native 能力补齐，使 Profinet/EtherCAT 协议栈的非协议语义全部由 lockwire 承接
- 证据类别：本地（`moonbit test`，wasm-gc fallback）；native C 编译与实机 NIC 证据仍由既有 Blocked 任务承接

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `fieldbus_core/profinet_master_harness/harness.mbt` | `profinet_lockwire_io_bindings` | 3 条绑定 `delete_blocked_by_gap=true`：rawnet.windows_npcap、rawnet.linux_af_packet、rawnet.clock.highres，gap_note 明确缺少 local_mac、last_rx timestamp、nonblock wrapper、monotonic_millis、sleep_until_micros、Windows realtime affinity。 | 采纳 | 这正是「除协议栈相关功能均被 lockwire 替代」的剩余缺口。 |
| `lockwire/driver/native/ffi_clock_native.mbt` | 时钟 FFI | 仅暴露 `lockwire_native_highres_micros`，无 `monotonic_millis`、无 `sleep_until_micros`。 | 采纳 | 补齐 clock 能力族。 |
| `lockwire/driver/native/stub_clock_*.c` | 时钟 C stub | Windows 用 `QueryPerformanceCounter`，POSIX 用 `clock_gettime(CLOCK_MONOTONIC_RAW)`，unsupported 返回 -2。 | 采纳 | 沿用同一 platform-gate 模式补齐 millis/sleep/rt-affinity。 |
| `lockwire/driver/native/ffi_npcap_native.mbt` | Npcap FFI | open/send/set_filter/capture_one/close，但 capture 只返回 `Bytes`，无接收时间戳；无 local_mac；无 set_nonblock。 | 采纳 | 补齐 `last_capture_micros` 侧信道、`local_mac`、`set_nonblock`。 |
| `lockwire/driver/native/ffi_raw_socket_native.mbt` | Raw socket FFI | open/send/capture/close，同样缺 local_mac、last_rx、nonblock。 | 采纳 | 与 Npcap 对称补齐。 |
| `lockwire/driver/native/stub_npcap_windows_live_capture.c` | capture C stub | `pcap_next_ex` 已得到 `header->ts`（tv_sec/tv_usec），但未暴露给 MoonBit。 | 采纳 | 新增 `lockwire_native_npcap_last_capture_micros` 侧信道返回上次 capture 的时间戳。 |
| `fieldbus_core/moonecat_master_harness/harness.mbt` | `moonecat_lockwire_session_bindings` | 4 条绑定（npcap/raw-socket/frame-pool/clock）引用同一 lockwire session，无 gap_note，license_boundary 描述。 | 采纳 | MoonECAT 自动复用补齐后的能力；补一条 capability-completion 断言。 |
| `lockwire/hal/threadx_evidence_plan.mbt` | STM32/ThreadX | HAL hook skeleton（clock/irq/dma/mac/can-fd/uart/frame-pool），board evidence Blocked。 | 采纳 | 嵌入式侧保持 skeleton；新增 native 能力不改变 board evidence 边界。 |

## 抽象与接口提案

### 缺失能力清单（6 项，跨 Windows/Linux/unsupported）
1. `lockwire_native_monotonic_millis() -> Int64`：单调毫秒时钟。Windows `GetTickCount64`，POSIX `clock_gettime(CLOCK_MONOTONIC)/1000`。
2. `lockwire_native_sleep_until_micros(Int64) -> Int`：睡到微秒 deadline。Windows `QueryPerformanceCounter` 忙等 + `Sleep`，POSIX `clock_nanosleep(TIMER_ABSTIME)`。返回 0=ok / 负=unsupported。
3. `lockwire_native_win_rt_set_affinity(UInt, Int) -> Int`：Windows 实时线程亲和性与优先级（`SetThreadAffinityMask` + `SetThreadPriority`）。非 Windows 返回 -3 unsupported。
4. `lockwire_native_npcap_local_mac(Int) -> Bytes`：返回 fd 对应接口的 6 字节 MAC 或空。Windows `GetAdaptersAddresses`。
5. `lockwire_native_npcap_last_capture_micros() -> Int64`：返回上一次 `capture_one` 的 `header->ts` 微秒值。fallback/unsupported 返回 0。
6. `lockwire_native_npcap_set_nonblock(Int, Int) -> Int`：`pcap_setnonblock` 等价；raw socket 对称：`lockwire_native_raw_socket_local_mac` / `last_capture_micros` / `set_nonblock`。

### C stub 文件拆分（沿用既有细粒度 platform-gate 模式）
- 时钟：`stub_clock_millis_windows.c` / `_posix.c` / `_unsupported.c`
- 睡眠：`stub_sleep_windows.c` / `_posix.c` / `_unsupported.c`
- RT 亲和：`stub_rt_affinity_windows.c` / `_unsupported.c`
- Npcap：`stub_npcap_windows_local_mac.c` / `stub_npcap_windows_capture_timestamp.c` / `stub_npcap_windows_nonblock.c` / `stub_npcap_unsupported_live_ext.c`
- Raw socket：`stub_raw_socket_linux_local_mac.c` / `stub_raw_socket_linux_capture_timestamp.c` / `stub_raw_socket_linux_nonblock.c` / `stub_raw_socket_unsupported_live_ext.c`

### MoonBit FFI 与 wrapper
- 扩展 `ffi_clock_native.mbt` + `ffi_clock_fallback.mbt`：`monotonic_millis`、`sleep_until_micros`。
- 新增 `ffi_rt_affinity_native.mbt` + `ffi_rt_affinity_fallback.mbt`。
- 扩展 `ffi_npcap_native.mbt` + `ffi_npcap_fallback.mbt`：`local_mac`、`last_capture_micros`、`set_nonblock`。
- 扩展 `ffi_raw_socket_native.mbt` + `ffi_raw_socket_fallback.mbt`：对称三项。
- 新增 `NativeLiveCapabilityReport`：枚举 6 项能力的 implemented/capability_family/owner，证明底层完整。
- 在 `native_stub_capability_ledger` 与 `native_link_session_catalog` 中登记新 stub 与能力族。

### gap 清除
- `profinet_lockwire_io_bindings`：3 条 gap_note 清空，`delete_blocked_by_gap=false`。
- `profinet_lockwire_io_binding_report` 的 `deletion_blocked_gap_count` 降为 0。
- 新增 `moonecat_lockwire_session_capability_report`：断言 4 条 MoonECAT 绑定引用的 lockwire 能力已齐备。

## 非目标
- 不实现 PROFINET AR 会话（已由上位机分支托管）。
- 不声称实机 NIC 收发、Linux raw 权限实跑、STM32/ThreadX 烧录、pcap/tshark 或设备互操作 evidence；这些仍由 D57V/MC1F/L2D 等 Blocked 任务承接。
- 不删除既有 ps1 wrapper；D77 脚本→mbt 迁移是独立任务。

## 验证
- `moon check`、`moon test`（wasm-gc，fallback FFI 证明能力族/catalog/policy/gap-clearance）、`moon fmt`、`moon info`、`git diff --check`。
- native C 编译在本机缺 `errno.h`/`stddef.h`，沿用既有任务约定：C stub 按 platform-gate 模式编写，native-live 证据归 Blocked。
