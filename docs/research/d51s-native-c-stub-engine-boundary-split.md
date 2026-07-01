# D51S Native C Stub Engine Boundary Split

## 背景

用户要求继续按 async-style 设计拆分 C stub，把底层能力补齐到可随时接网卡验证的状态。本轮选择一个可本地闭合的切片：把 classic pcap artifact writer 从单体 `stub_pcap.c` 拆成 header/common/writer 三层，并把 catalog、脚本与测试固定为可审计边界。

## 现有实现审计

| 来源 | 观察 | 结论 |
| --- | --- | --- |
| `lockwire/driver/native/stub_pcap.c` | 单文件同时持有 handle table、parent-dir 创建、timestamp、little-endian serialization 和四个 `lockwire_native_pcap_*` public ABI。 | 文件职责过宽，后续继续增加 artifact/report 能力时容易把 helper 和 ABI owner 混在一起。 |
| `lockwire/driver/native/stub_catalog.mbt` | D43S 已有 per-C-file capability ledger，但 pcap 仍只有一个 `pcap` entry。 | ledger 能承载拆分结果，需要新增 helper-only `pcap-common` entry。 |
| `scripts/check-native-stub-catalog.ps1` | 已能检查 raw socket、Npcap、UDP 的 header exact-set、include lattice、platform gate 和 public symbol owner。 | pcap 可复用同一审计方式，补 header helper exact-set 和 writer ABI exact-set。 |
| `lockwire/driver/native/native_test.mbt` | 已有 Npcap/raw socket/UDP responsibility matrix 和 ledger subsumes test。 | pcap 应加入同一测试矩阵，避免只靠文件名清单。 |
| `moonbit-c-binding` 技能约束 | C ABI 应保持 wrapper 层清晰，header 不声明 `MOONBIT_FFI_EXPORT`，C helper 与 public FFI symbol owner 分离。 | 本轮 header/common 只声明/定义 helper，writer 文件独占 FFI export。 |

## 拆分决策

- `stub_pcap.h`：只作为 pcap shared helper contract，包含 `stub_common.h`、`LOCKWIRE_MAX_PCAP_HANDLES` 和七个 helper declaration；不声明 public FFI ABI。
- `stub_pcap_common.c`：只定义 handle table、little-endian writer、parent directory helper 和 timestamp helper；不出现 `MOONBIT_FFI_EXPORT`。
- `stub_pcap_writer.c`：只定义 `lockwire_native_pcap_open`、`lockwire_native_pcap_write_packet`、`lockwire_native_pcap_write_packet_at`、`lockwire_native_pcap_close` 四个 public ABI。
- `native_stub_capability_ledger()`：新增 `stub_pcap_common.c` 的 helper-only `pcap-common` entry，`stub_pcap_writer.c` 保持 `pcap` public ABI owner。

## 验收边界

本轮只证明本地 classic pcap artifact writer 的 C stub boundary 可审计，不证明：

- 真实 NIC 打开或 raw frame send/capture；
- pcap/TShark/Wireshark 外部 oracle；
- Linux raw socket 权限实跑；
- 设备互操作、PROFINET/EtherCAT 对端响应或认证 evidence；
- DMA/AF_XDP/live zero-copy。

## 验证记录

- `powershell -ExecutionPolicy Bypass -File scripts\check-native-stub-catalog.ps1`
- `moon check lockwire\driver\native --target wasm-gc`
- `moon test lockwire\driver\native --target wasm-gc`
- `moon check lockwire\driver\native --target all`
- `cmd.exe /d /s /c "call ""C:\Program Files\Microsoft Visual Studio\18\Enterprise\VC\Auxiliary\Build\vcvars64.bat"" && moon test lockwire\driver\native --target native"`
- `moon info lockwire\driver\native`
- `moon fmt --check lockwire\driver\native lockwire\os lockwire\README.mbt.md docs\research\d51s-native-c-stub-engine-boundary-split.md TASKS.md`
- `git diff --check`

后续仍应由 `D1V` 承接真实 NIC、pcap/TShark、权限实跑和设备互操作 evidence。
