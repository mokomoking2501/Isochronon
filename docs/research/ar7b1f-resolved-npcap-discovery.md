# AR7B1F 显式 Npcap loader 身份发现研究

## Existing Implementation Survey

- `AR7B1` 已把 Windows loader 加固为 exact absolute `wpcap.dll`/`Packet.dll` path、lowercase SHA-256、pre/post-load digest 与 restricted `LoadLibraryExW`；fresh process 未配置 identity 时，`lockwire_native_npcap_ensure()` 按设计返回 `-36`。
- `native_npcap_runtime_probe()` 只有无参入口，先调用 `ffi_npcap_runtime_available()`，只有 runtime available 才枚举。因此 `npcap-list-ifaces` 无法把运行配置中的 exact loader identity 传给 secure loader，fresh process 必然得到 `count=0 runtime_available=false listing_supported=false`。
- 本机 `dumpcap -D` 已能看到 `\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`，而相同进程模型下 `moon run --target native lockwire\\cmd\\main -- npcap-list-ifaces` 连续三次均为空；这把问题限定在 Lockwire 的 resolved loader 接线，而不是 Npcap 安装、管理员权限或网卡离线。
- `stub_npcap_windows_listing.c` 使用 SDK `GetIfTable2` 生成 bounded Ethernet inventory，不调用 `pcap_open_live`；将 loader 配置接到 listing 前置步骤只加载并验证固定 DLL，不打开 NIC、不 capture/send。
- `NativeNpcapLiveAdapter::open_resolved()` 已携带同一四元 loader identity，但它还要求完整 interface facts 并执行 live open，不能被 discovery 复用，否则会越过 preflight 的 no-live 边界。

## Abstraction And Interface Proposal

- 新增 immutable `NativeNpcapLoaderIdentity`，constructor 复用 AR7B1 的绝对路径、固定 basename、same-directory 与 lowercase 64-hex 校验；外部不能绕过 constructor 直接修改字段。
- 新增 `native_npcap_resolved_interface_list_report(identity)`：先经窄 FFI 配置并验证 exact loader，再调用既有 runtime probe/listing；配置失败返回/抛出明确错误，绝不 fallback 到 PATH、System32 猜测或 bare DLL name。
- C ABI 只增加 `lockwire_native_npcap_configure_resolved_loader` wrapper，内部复用 AR7B1 loader；Windows 与 unsupported mirror、FFI binding roster、source function/phase policy 同步更新。
- `npcap-list-ifaces` 只有在同时给出四个显式 option：`--wpcap-path`、`--wpcap-sha256`、`--packet-path`、`--packet-sha256`，且实际 path/digest verification 成功时，才可输出 `loader_identity_accepted=true` 并声明 runtime available；无 identity 的兼容入口只枚举 SDK Ethernet inventory，保持 `runtime_available=false`，缺一部分 option 必须 fail closed。命令始终标记 `live_capture_evidence=false`，且不接受 interface/allow 参数。
- 验证分两层：all-target pure tests 固定 identity validation/fallback/no-live 与 source ownership；Windows native live regression 用已观测文件 path/digest 验证 exact interface 出现在 inventory。该回归只证明 loader/listing，不证明 adapter open、EtherCAT frame、pcap 或设备身份。

## Audit Notes

- fresh-eyes 审查确认新 wrapper 只复用 exact loader，不调用 `pcap_create`/`pcap_open_live`，invalid/partial identity 不进入 C；Windows/unsupported public symbol roster 与 FFI ownership 一一对应。
- 审查同时发现 `AR7B2` 已把 protocol-neutral `capture/pcapng` 加入 root facade，但 package-boundary allowed import 尚未同步；本任务在重新生成 `.mbti` 后暴露并补齐该既有 structural oracle 漂移，未扩大 facade surface。

## Validation Evidence

- Windows native driver tests：`86/86`；wasm/wasm-gc/JS driver tests：各 `65/65`；package-boundary 四目标：各 `22/22`。
- exact wpcap/Packet path+SHA-256 运行输出 `count=27 runtime_available=true listing_supported=true loader_identity_accepted=true`，其中 index 6 为 `\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}` / `Intel(R) Ethernet Controller I226-V #2`。
- 将 wpcap declared digest 最后一位改错后，fresh process 输出 `count=0 runtime_available=false listing_supported=false loader_identity_accepted=false`，没有 fallback。
- native stub catalog 为 31 modules/49 C files，package boundary 为 80 packages/204 sources，均 `PASS`；workspace `moon check --target all`、`moon info`、format 与 `git diff --check` 通过。
- 本任务只加载并验证固定 DLL、读取 SDK inventory；没有 `pcap_create`、adapter open、capture/send、pcap、EtherCAT 交互或 device claim。
