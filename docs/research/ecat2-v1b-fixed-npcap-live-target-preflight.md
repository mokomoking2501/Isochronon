# ECAT2-V1B：Fixed Npcap Live Target Preflight

## Scope

- Task：从AR7V identity composition抽取protocol-neutral fixed Windows/Npcap host target，供
  identity与后续full-run guarded entry复用；增加canonical bounded no-open preflight artifact与
  closed CLI。
- Runtime stage：运行前host observation/hash/resolve；不调用`pcap_create`、不启动dumpcap/tshark、
  不发送frame、不连接device。
- Evidence class：tracked code、注入式unit facts、Windows SDK/Npcap loader与fixed executable只读验证。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| AR7V private host target | `workbench_server/ar7v/target.mbt::Ar7vFixedHostTarget` | 同时持有Npcap config/facts/binding/catalog/run configuration、dumpcap/tshark和identity verifier；factory立即要求link Up/100 Mbps | Extract | host truth与identity composition/verifier混在同一package，full-run不能复用 |
| AR7V identity target | `Ar7vTarget` | 再叠加identity composition、runnable、effect和两个scope | Preserve consumer / replace host internals | identity semantics继续由AR7V拥有，只改为消费shared host target |
| Npcap raw observation | `lockwire/driver/native/stub_npcap_windows_local_mac.c` | `GetIfEntry2`无论link Up/Down都编码GUID/LUID/index/MAC/type/medium/link/speed canonical JSON | Adopt | 已有权威no-open OS row，不需要第二套Windows FFI |
| Npcap binding decode | `lockwire/driver/native/resolved_binding.mbt` | decode后立即调用`validate_npcap_facts`，Down/0 bps被压成通用`InvalidIdentity` | Split observation/binding | preflight需要保存真实offline facts并给typed `link-offline`，live binding仍必须拒绝 |
| resolved loader inventory | `native_npcap_resolved_interface_list_report` | 固定DLL path/digest，加载并验证Npcap后只列interface；`live_capture_evidence=false` | Adopt | 可证明loader/listing且不打开adapter |
| host tool identity | `lockwire/capture/pcapng::HostToolIdentity` | 固定absolute path/version/SHA-256；真正hash/version复核目前只在spawn前发生 | Deepen no-spawn verify | preflight必须重读文件identity，但不得为验证而启动dumpcap/tshark |
| native process C | `lockwire/capture/native_process/native_process.c::lockwire_verify_tool` | 已实现固定文件SHA-256和Windows version比较，当前仅由spawn路径调用 | Reuse through verify-only ABI | 同一校验逻辑可公开为只读、不spawn的typed function |
| current AR7V CLI | `workbench_server/cmd/ar7v` | zero args直接进入live identity operation；inspection flags只读CAS | Do not extend | preflight必须是独立closed CLI，不能让dry-run参数误入历史live执行 |

## Fresh Read-Only Host Facts

2026-08-26 本任务开始时重新观察，未打开Npcap：

- “以太网 2”仍为Intel I226-V #2，GUID
  `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`、ifIndex `10`、MAC
  `C8-FF-BF-03-53-AF`、driver `e2fn.sys` 2.1.5.7；
- current `Status=Disconnected`、`LinkSpeed=0 bps`；因此V1B live-no-open CLI必须产生
  `link-offline` rejection，V1V blocker不得解除；
- `wpcap.dll` 1.10.6/SHA-256
  `cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678`，
  `Packet.dll` 1.87/SHA-256
  `6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb`；
- `dumpcap.exe`与`tshark.exe`均为4.6.3，SHA-256分别为
  `1e5addf93478d0009d15c30c0603cf25cec507d07211f69907e00b54b202ecc5`和
  `c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703`。

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| observed vs bindable row | Lockwire `NativeNpcapInterfaceObservation`，结构校验允许offline；显式`binding_facts`才要求connected/non-zero speed | fixed target与现有binding factory | 保留原live fail-closed，同时让preflight能记录真实拒绝原因 |
| no-spawn tool check | `native_host_tool_identity_matches(HostToolIdentity)` | fixed target native probe | 复用spawn前同一hash/version实现，不执行project path或child process |
| shared host target | `workbench_server/fixed_npcap_target::FixedNpcapHostTarget` | AR7V identity、V1C full-run | 只拥有host/link/backend/tool truth，不依赖MoonECAT composition、runnable、verifier或profile |
| canonical preflight | immutable `FixedNpcapPreflightArtifact` + closed status/issue | public accessors、canonical bytes/digest、CLI JSON | Ready/Rejected都保留bounded facts；任何声明、观察或工具漂移改变digest |
| ready runtime seam | artifact为Ready时才产生`FixedNpcapHostTarget`，按fresh session构造exact `RunConfiguration` | identity/full-run guarded entry | preflight artifact本身不授权open，live仍需fresh permit与open前reobserve |
| closed CLI | `workbench_server/cmd/fixed_npcap_preflight`仅接受无参数或`--help` | operator/V1 intake | unknown/extra参数fail closed；Rejected返回non-zero且不退化为live入口 |

## Invariants And Negative Cases

- fixed target只接受exact NPF name/GUID/LUID/permanent+current MAC、Ethernet type、physical medium与
  100 Mbps link；ifIndex作为fresh fact进入artifact/binding，但不单独充当identity；
- loader/listing/tool verification、OS observation、binding/catalog construction顺序固定；artifact明确
  `adapter_opened=false`、`capture_started=false`、`frames_transmitted=false`、`live_evidence=false`；
- offline、wrong GUID/LUID/MAC/medium/speed、missing listing、loader rejection、dumpcap/tshark drift、
  duplicate/unknown issue或canonical trailing bytes全部fail closed；
- tool path全部是composition-owned constant，不读取ProjectDocument路径、不扫描目录；
- preflight Ready不产生permit、assessment、claim或hardware evidence，且open前仍需fresh reobserve。

## Risks And Open Questions

- 当前接口为Disconnected，最终live target validation只能验证typed rejection；Ready路径由注入式exact
  unit facts覆盖，待链路恢复后再由同一CLI fresh执行。
- `NativeNpcapInterfaceObservation`是Lockwire public API增加；本任务必须检查generated `.mbti`与
  workspace外consumer/boundary，但不把Windows target identity提升为Lockwire领域常量。
- fixed BPF/EtherType只是opaque link selection，包内不得出现ESM/PDO/SDO/WKC/CiA 402 semantics。

## Implementation Targets

- `lockwire/driver/native/resolved_binding.mbt`及tests：observation/binding两阶段。
- `lockwire/capture/native_process/{native,ffi_process_native,native_process.c}.mbt`及tests：verify-only tool gate。
- `workbench_server/fixed_npcap_target/`：shared target、artifact、injected/native preflight与tests。
- `workbench_server/ar7v/{target,ports}.mbt`：改为消费shared target，不改变identity evidence语义。
- `workbench_server/composition/moonecat_full_run_project.mbt`：引用shared target identity，证明full-run
  不再持有第二份字符串truth。
- `workbench_server/cmd/fixed_npcap_preflight/`：closed no-open CLI与parser tests。
- `README.mbt.md`、architecture/status、`TASKS.md`、package-boundary/public consumer：边界与证据回填。

## Implementation

- Lockwire新增`NativeNpcapInterfaceObservation`，把可记录Disconnected/0 bps的fresh OS row与
  只允许connected/non-zero speed的`NativeNpcapBindingFacts`分开；existing
  `native_npcap_observe_binding_facts`与`resolve_native_backend_binding`继续fail closed。
- `lockwire/capture/native_process`复用existing `lockwire_verify_tool`增加
  `native_host_tool_identity_matches`，只重读fixed executable的SHA-256与Windows file version，
  不创建process handle、不执行image。
- 新增`workbench_server/fixed_npcap_target`：固定target/config/loader/tool truth；Ready才生成
  immutable binding/catalog/target，并只允许调用者按fresh session构造`RunConfiguration`。
  `FixedNpcapPreflightArtifact`使用16 KiB/80 field/8 KiB per-field bound，可从canonical bytes
  完整重开并重新计算issue、binding、catalog与digest closure。
- AR7V删除私有host truth，改为消费shared target；full-run project的target identity也只引用同一
  常量。AR7V在backend open前仍重新核对exact SDK row、loader与resolved interface listing。
- 新增closed native CLI`workbench_server/cmd/fixed_npcap_preflight`；仅无参数与`--help`合法，
  不接受interface、path、upload或execute参数，也不fallback到AR7V live entry。
- `workbench_server`breaking版本提升到`0.3.0`，workspace外consumer同步固定新增public vocabulary；
  Lockwire release pin留给R5 packaging，不在本任务虚构未发布registry版本。

## Audit

fresh-eyes audit/review最终`PASS`，Critical/High/Medium/Low未解决项均为0。审计过程中发现并修复：

1. 抽取初版让AR7V open前只做exact row re-observation，遗漏原有resolved loader/listing复核；已恢复到
   `FixedNpcapHostTarget::reobserve`，避免target在preflight后从inventory消失仍继续open。
2. 初版artifact只能写不能重开，不能证明persisted bytes的closure；已增加bounded parser、全字段消费、
   static pin核对、issue/binding/catalog重算、byte-for-byte canonical核对以及trailing/status tamper负例。
3. canonical field length和inventory facts的边界不足；已在十进制累乘前做overflow检查，并把
   interface count固定为0..128、issue固定为0..11，非法inventory产生typed`inventory-rejected`。
4. 初版preflight实现单文件超过1000行；已按target/preflight/canonical/artifact拆为package-local小文件。
5. 本任务触及的AR7V source/test仍使用deprecated `StringBuilder::new()`；已改为`StringBuilder()`。

最终source scan确认shared target/CLI没有ESM/PDO/SDO/WKC/CiA 402/Object Contract等协议或应用语义，
也没有`pcap_create`、spawn、capture、send/open调用；`allow_live_open=true`只属于Ready target未来
runtime config，不是preflight动作。用户已有的两个root code drift与两个nested worktree均未修改、未纳入。

## Validation

- `moon fmt <task files>`、`moon info ...`、public `pkg.generated.mbti`检查与`git diff --check`：PASS；
  新public surface包含observation/binding split、verify-only tool gate及完整`FixedNpcapPreflight*` vocabulary。
- targeted all-target tests：wasm/wasm-gc/JS `130/130`，native `152/152`；workspace外consumer
  package四目标各`6/6`。
- `moon check --target all`：0 error（148个task外既有warning）；`moon test --target all`：
  wasm `1597/1597`、wasm-gc `1597/1597`、JS `1598/1598`、native `1635/1635`。
- native stub catalog：31 modules/49 C files，PASS；package boundary：95 packages、222 sources、
  54 required generated interfaces、全部violation count 0，PASS。
- fresh Windows CLI：exit `1`，唯一issue `link-offline`；ifIndex `10`、link `false`、TX/RX `0`，
  loader/dumpcap/tshark均verified，artifact digest
  `8f3ab1a76f9cd3c199d1366e7dc83401b3f4c08458c0838c76c53daa9953e141`；执行前后
  dumpcap/tshark process roster均为空。`--help` exit `0`，interface参数shape exit `2`。
- HTTP/Hurl/frontend lifecycle不适用：本任务未改变route或UI。已连接浏览器对既有Workbench执行一次
  Refresh，确认server `listener_bound=true`与既有terminal bundle仍可读；该观察不是V1B acceptance，
  也没有把九个Incomplete assessment、EtherCatBlocked或NotObserved状态提升为live证据。

本任务未调用`pcap_create`、未打开adapter、未启动capture或tool child process、未发送frame、未连接
device、未创建permit/assessment/claim，V1V hardware blocker保持。

## Sources

- `TASKS.md` V1B、`docs/research/ecat2-v1p-live-readiness-and-task-tree.md`，访问日期2026-08-26：
  accepted task/boundary与交付顺序。
- `workbench_server/ar7v/{target,ports}.mbt`、`workbench_server/cmd/ar7v/main.mbt`，访问日期
  2026-08-26：existing fixed host与identity/live耦合。
- `lockwire/driver/native/{resolved_binding.mbt,stub_npcap_windows_local_mac.c}`，访问日期
  2026-08-26：Windows row observation与binding validation。
- `lockwire/capture/native_process/{native.mbt,native_process.c}`，访问日期2026-08-26：fixed tool
  hash/version与no-shell process boundary。
- Windows `Get-NetAdapter`/`Get-FileHash`只读命令，执行日期2026-08-26：fresh host/tool facts。
