# D43S Native C Stub 能力账本研究

## 范围
- 任务：`D43S-NATIVE-C-STUB-CAPABILITY-LEDGER`
- 运行阶段：Lockwire native stub offline/static 审计
- 证据类别：本地代码、MoonBit package catalog、PowerShell checker、MoonBit tests

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| `moon.pkg` | `lockwire/driver/native/moon.pkg` | `native-stub` 已列出 common、clock、pcap、Npcap、raw socket、FramePool、UDP 的 C 文件，`targets` 已分 native/fallback FFI shim。 | 采纳 | 这是编译入口和文件全集。 |
| module catalog | `lockwire/driver/native/stub_catalog.mbt` | `native_stub_module_catalog()` 按模块记录 C 文件、FFI 文件、target gate、fallback 行为和 live boundary。 | 部分采纳 | 模块粒度可证明文件属于哪个能力族，但 raw socket 聚合为一个模块，无法表达每个 C 文件的 owner/phase。 |
| MoonBit tests | `lockwire/driver/native/native_test.mbt` | Npcap/raw socket/UDP 已各自维护 split responsibility matrix、symbol roster、wrapper 映射和 fallback mirror 断言。 | 采纳并收敛 | 这些矩阵已经证明边界可测试，但分散在测试私有 helper 中，后续新增 C stub 容易单边更新。 |
| PowerShell checker | `scripts/check-native-stub-catalog.ps1` | 已校验 `moon.pkg` 与 catalog 文件集合、Npcap/raw socket/UDP owner、include lattice、platform gate、fallback lockdown 和 helper-only header。 | 采纳并收敛 | checker 是源码级 fail-fast 入口；D43S 应让它消费同一份 ledger，而不是再手写一份完整 owner registry。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| C 文件级 owner | 新增 `NativeStubCapabilityLedgerEntry`，每个 C stub 文件一条记录。 | `native_stub_capability_ledger()` | 直接补上 D43S 要求的 common/loader/listing/adapter/session/send/recv/capture/filter/pcap/fallback 文件粒度。 |
| ABI 与 wrapper 映射 | ledger 记录 `public_symbols`、`ffi_wrappers`、native/fallback shim 文件。 | MoonBit tests、`scripts/check-native-stub-catalog.ps1` | 同时检查 C export 和 MoonBit shim wrapper，避免只更新 C 或只更新 shim。 |
| helper-only 与 fallback mirror | ledger 记录 `helper_only`、`fallback_mirror_exports`。 | MoonBit tests、PowerShell checker | 能 fail-fast 检出 helper 文件导出 public ABI、fallback 文件未镜像 roster 或 owner drift。 |
| live 边界 | 复用 `NativeStubTargetGate` 和 `NativeStubLiveBoundary`。 | ledger entry 字段 | 明确这是 offline/static 审计，不新增 live NIC、pcap/tshark 或设备互操作 evidence。 |

## 风险与开放问题
- `scripts/check-native-stub-catalog.ps1` 仍需文本解析 MoonBit 源；需要固定 ledger 字段顺序，避免解析规则过宽。
- D43S 只收束 C 文件职责和 FFI wrapper 映射，不证明 Npcap/raw socket/UDP 在真实网卡上的收发闭环。
- `stub_catalog.mbt` public API 会增加 `pub(all)` 类型/函数；需要用 `moon info` 审计 `.mbti` 影响，但生成文件因 `.gitignore` 不入提交。

## 实现目标
- `lockwire/driver/native/stub_catalog.mbt`：新增 file-level capability ledger、统计和 helper。
- `lockwire/driver/native/native_test.mbt`：新增 ledger 覆盖、symbol/wrapper/fallback/helper-only 断言。
- `scripts/check-native-stub-catalog.ps1`：解析同一 ledger，校验 C exports 与 native/fallback FFI wrapper。
- `TASKS.md`：D43S 完成后移入归档并记录 audit/validation。

## 来源
- `TASKS.md`，访问日期 2026-07-02：D43S backlog 与验收条件。
- `lockwire/driver/native/moon.pkg`，访问日期 2026-07-02：native-stub 与 FFI target 文件全集。
- `lockwire/driver/native/stub_catalog.mbt`，访问日期 2026-07-02：现有 module catalog。
- `lockwire/driver/native/native_test.mbt`，访问日期 2026-07-02：现有 Npcap/raw socket/UDP split responsibility matrix。
- `scripts/check-native-stub-catalog.ps1`，访问日期 2026-07-02：现有源码级 catalog checker。
