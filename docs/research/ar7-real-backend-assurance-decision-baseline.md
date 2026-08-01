# AR7 真实 Backend 与 Assurance 裁决基线调研

## 范围

- 任务：记录已接受的 AR7 架构裁决，拆分实现 backlog，并在实现前删除过时的全局 evidence/live-backend 描述。
- 运行阶段：Windows/Npcap/MoonECAT verification 的 architecture/no-live intake，以及 ProductionRun、embedded、PROFINET 和 IEEE 802.1AS 后续边界。
- 证据类别：本地源码、Git 历史、Windows SDK/tool 只读检查、用户提供的 NIC/ESI 事实和逐项架构裁决。
- 非目标：本任务不实现 `isoassurance`，不改 MoonBit API，不导入 ESI，不启动 dumpcap/tshark，不打开 NIC，不连接从站，不产生 live/device evidence。

## 现有实现调研

| 来源 | 位置 | 已有行为 | 采用/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Lockwire Npcap C/FFI/session | `lockwire/driver/native/{native,link_session,backend_registration}.mbt`、`stub_npcap_windows_*.c` | 真实 `pcap_open_live`/send/capture/close 实现保留在 Lockwire，由 `NativeNpcapLinkSession` 和 `native.npcap` registration 包装；registration 直接捕获 target config，并声明 `Copied`。 | 采用并深化 | AR7B 加固现有 backend，不建立重复 `windows_npcap`；static implementation identity 与 per-run binding 必须分离。 |
| MoonECAT native 迁移历史 | nested `MoonECAT` commits `db8aec2`、`0a47cf8`；root commit `43c74ba` | MoonECAT 删除 `hal/native`；Lockwire 采用接口形状但重写 C stub、handle/error/report 语义。 | 采用边界，拒绝恢复 | raw link I/O 属于 Lockwire；EtherCAT/device/assurance 属于 MoonECAT stack。 |
| 当前 Npcap receive/open | `stub_npcap_windows_live_capture.c`、`live_capability.mbt`、`stub_npcap_windows_loader.c` | RX copy 为 `Bytes`、丢失 original length、使用 process-global timestamp；open 使用 `pcap_open_live`，loader 调用 `SetDllDirectoryA`；没有 datalink gate。 | 拒绝作为终态 | 需要 per-handle `RxObservation`、显式 activation/config、Ethernet link-type proof、fixed DLL identity、absolute deadline 和 exception-safe lifecycle。 |
| Windows adapter identity | `stub_npcap_windows_local_mac.c`；Windows SDK `IPTypes.h` | handwritten `IP_ADAPTER_INFO` layout 把 `Address` 放在错误 offset，只给出含糊的 current MAC。 | 拒绝 | 改用官方 `MIB_IF_ROW2/GetIfEntry2`，按 GUID/LUID 观察 current/permanent address、link state 和 TX/RX speed。 |
| MoonECAT frame/live adapter | `MoonECAT/protocol/{frame,pipeline,transact}.mbt`、`provider_moonecat/provider.mbt` | production frame 默认 source MAC `02:00:00:00:00:01`；`LinkSessionNic` 忽略 caller timeout，未保留 local-TX echo filter；commissioning 输出 string facts 和 `count_slaves`。 | 拒绝作为 live 终态 | 需要 explicit Ethernet context、absolute deadline、bounded echo classification、typed `inspect-bus-identity`、provider-owned result/policy/capture verifier。具体设计见 [首个验证目标](ar7-windows-npcap-moonecat-verification-target.md)。 |
| Provider route model | `provider_contracts`、`provider_moonecat/provider.mbt`、`provider_profinet` | 每个 provider 复制 concrete project/Lockwire backend route。 | 拒绝 | provider 只声明 `ExecutionRequirements`；Project/composition exact 选择 `ResolvedBackendBinding` 并 pin 到 `RunnableRevision`。 |
| 全局 evidence ladder | `lockwire/runtime`、`isoproject/model`、ADR-0006、architecture docs | `Compiled/ContractTested/LoopbackVerified/DeviceVerified` 被当作 backend/project 全局 rank。 | 拒绝 | capability、test provenance、scoped claim、policy/grant 和 one-time authorization 相互独立；不存在全局 verified badge。 |
| AR6 artifact/storage truth | `workbench_server/application`、`isoproject/storage`、`docs/architecture/artifacts-and-evidence.md` | 已有唯一 terminal/incomplete `RunArtifactBundle`、durable journal 和三个 persistent domain ports；当前 adapter 是 in-memory。 | 采用并深化 | file-backed `ProjectRevisionRecord`、framed journal、CAS、staging/commit/recovery 深化三个端口，不增加第四个 storage truth。 |
| 历史 pcap authority | `docs/research/lockwire-link-session-design-decisions.md` D39 | 旧裁决把 pcapng Custom Block + packet block 当成唯一 replay authority。 | 拒绝并取代 | AR6 已固定 `RunTraceArtifact`/`RunArtifactBundle` 为 run truth；pcapng 是独立 CAS capture blob，不能单独 replay。 |
| 当前 AR7 backlog | `TASKS.md` 历史 `AR7-REAL-BACKEND-AND-ASSURANCE` | 单一 Blocked umbrella 仍称 exact NIC/device 未知，并以 `DeviceVerified bundle` 为目标。 | 拒绝作为当前 intake | exact Windows interface 和首个 ESI profile 已知；no-live task 可 Open，hardware evidence 独立 Blocked，仍需要 physical device 和 fresh one-time permit。 |

## 可复用抽象与接口方案

| 关注点 | 建议抽象 | 调用边界 | 适配原因 |
| --- | --- | --- | --- |
| Assurance core | 窄 `isoassurance`：`AssurancePolicy`、`AssuranceAssessment`、scoped `VerificationClaim`、signed revocation/supersession、deterministic `AssuranceGrant`、canonical Ed25519 bytes/trust verification | IsoProject application 与独立 verifier | 不拥有 protocol、capture、filesystem、project、NIC、tool process 或 private-key implementation。 |
| Live purpose/authorization | application-level `VerificationRun`/`ProductionRun` + exact one-time `RunPermit` + closed effect set | IsoProject application | Verification 可 bootstrap；Production 同时要求 grant 和 permit；authorization 不变成 capability/evidence。 |
| Backend composition | static `BackendRegistration` + pre-run immutable `ResolvedBackendBinding` | composition -> `RunnableRevision` -> LinkSession | implementation identity 稳定；interface/config/DLL/filter identity 是 exact per-run input，不能热切换。 |
| Npcap RX/TX | lease length/tailroom、explicit Ethernet padding、absolute deadline、`RxObservation`、named truth-point events | Lockwire LinkSession | 保持 protocol-neutral bytes/lifecycle；Npcap 诚实保留 `Copied`，未来 pool/DMA backend 可单独演进。 |
| Capture | 纯 `lockwire/capture/pcapng` parser + host dumpcap process adapter | `VerificationRunApplication` | Lockwire 拥有 frame container；composition 拥有 executable/process/fs；stack owner 解释 protocol。 |
| 独立验证 | fixed CAS root、canonical stdin request、typed stdout assessment、bounded stderr、无 NIC 权限的 verifier executable | artifact commit 后的 application step | runtime/provider 无 signing key，不能自签 claim。 |
| Device/profile binding | stack-owned `DeviceProfile` + `ProviderDeviceInstanceBinding` + closed-world per-revision asset closure | Project resolution 与 provider integration | `DeviceNode` 保持 provider-neutral；ESI/GSDML 等只在对应 stack owner。 |
| Provider execution | `ExecutionRequirements`、operation policy/effect witnesses、typed provider result artifact | provider catalog selection | 删除 concrete backend route duplication，并把 protocol payload 留在 owner。 |
| Persistent closure | `ProjectRevisionRecord`、framed journal、CAS graph、staging/flush/commit、recovery/retention | 现有三个 storage ports | 支持 Windows/embedded 基础文件系统，不强制 SQLite/第四端口。 |
| Evidence scope | atomic link-I/O 与 provider-operation claims，由显式 policy 匹配 | `isoassurance` | identity action 不授权 cyclic exchange；下游只复用 exact compatible claim。 |

## 风险与待实证项

- EX_CA20 的 actual unit identity 只能在获准的 live SII identity operation 中观察；ESI 只是 declared profile。
- `以太网 2` display name 不具权威性；accepted endpoint identity 是 NPF GUID `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}` + permanent MAC `C8-FF-BF-03-53-AF`，实现必须用修正后的 Windows API 重新观察。
- Npcap/dumpcap direction 可能为 Unknown；correlation 必须使用 canonical bytes/digest、global ordinal 和 trace relation，歧义得到 Incomplete。
- absence claim 要求 capture drops 被正面观察为 zero；unknown/non-zero counter 得到 Incomplete。
- embedded internal trace 不是 independent wire evidence；AR7EV 仍需要 external TAP/capture 或等价 hardware truth point。
- nested repository 的 dirty files 属于用户，不能被本任务覆盖或提交。

## 实现目标

- `docs/architecture/real-backend-and-assurance.md`：provider-neutral AR7 规范。
- `docs/research/ar7-windows-npcap-moonecat-verification-target.md`：首个 stack-specific 目标设计。
- `docs/adr/0009-scoped-assurance-and-live-authorization.md`：取代 global evidence ladder 的 hard-to-reverse decision。
- `CONTEXT.md`、`docs/architecture/*.md`：canonical language/owner boundary。
- `docs/migration/architecture-reset.md`、`TASKS.md`：一任务一提交的 AR7 拆分；no-live Open，hardware evidence 独立 Blocked。
- `docs/status/current-capabilities.md`：现有 Npcap implementation 与 unverified live boundary。
- 后续：`isoassurance`、file store、Lockwire Npcap/pcapng、MoonECAT ESI/provider/assurance、VerificationRun application、capture/verifier、Workbench projection、hardware evidence、Production gate、embedded/PROFINET/802.1AS。

## 来源

- `TASKS.md`，2026-08-01：历史 AR7 umbrella 与 live-evidence blockers。
- `docs/architecture/*.md`、ADR-0004–0008、`docs/migration/architecture-reset.md`，2026-08-01：当前目标语言及 evidence/replay 冲突。
- `lockwire/driver/native/`，2026-08-01：Npcap C/FFI/session/backend registration、copied RX、loader 和 interface observation。
- `lockwire/runtime/runtime.mbt`，2026-08-01：Bytes-only poll、copied lease transition、旧 evidence enum 和 lifecycle。
- `MoonECAT/protocol/`、`provider_moonecat/provider.mbt`，2026-08-01：fixed source MAC、ignored timeout、TX echo/filter、route duplication 和 string receipt。
- Windows SDK `10.0.26100.0/um/IPTypes.h`，2026-08-01：authoritative `IP_ADAPTER_INFO` layout。
- Git history `43c74ba`、`75681b3`、`7a2f39a`；nested MoonECAT `db8aec2`、`0a47cf8`，2026-08-01：Npcap extraction/runtime registration。
- 本地 Npcap/Wireshark 只读检查，2026-08-01：Npcap 1.10.6、dumpcap/tshark 4.6.3；未打开 NIC。
