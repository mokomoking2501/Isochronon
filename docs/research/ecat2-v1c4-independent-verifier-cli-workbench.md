# ECAT2-V1C4 独立 Verifier、CLI 与 Workbench 入口研究

## 范围

- 任务：把 V1C3 的 guarded Native VerificationRun 接到固定独立 verifier/issuer，按九项 owner scope 产生 assessment，并提供默认 dry-run、显式 execute-once 与 server-owned Workbench 启动前注册入口。
- 运行阶段：软件闭环默认不打开 Npcap、不启动 dumpcap、不发送 EtherCAT frame；真实 execute-once 仍要求 fresh Ready preflight、机械安全 manifest、one-time guard 和 physical-effect-eligible oracle deployment。
- 证据类别：当前 root/MoonECAT public interface、AR7V 独立进程模式、V1C1-V1C3 CAS owner graph、固定 Wireshark 4.6.3 字段目录。

## 现有实现综述

| 来源 | 位置 | 当前能力 | V1C4 处理 |
| --- | --- | --- | --- |
| AR7V 独立进程 | `workbench_server/ar7v/independent_ports.mbt`、`cmd/ar7v_verifier` | fixed `HostToolIdentity`、pre/post SHA-256、bounded stdin/stdout、独立 assessment/signing、file CAS reopen | 复用同一进程隔离与签名协议；扩展 executable 支持 full-run operation，历史 identity graph 保持可读 |
| V1C3 Native entry | `workbench_server/moonecat_full_run_native/native_entry.mbt` | fresh permit/capture/preflight/reobserve/real LinkSession/guard/oracle/file CAS；verifier 固定九项 `Incomplete` | verifier/issuer 改为 caller-supplied typed ports，并把 deployment descriptor 放入 frozen bundle |
| provider-owned decoder | `MoonECAT/isochronon_provider/full_run_evidence.mbt` | `ProviderMainDeviceEvidenceArtifact::from_canonical_bytes` 严格校验 canonical JSON、terminal/cycle/datagram/CoE facts，所有 self-verification flag 固定 false | 直接消费；不在 root 复制 provider JSON schema，不修改 nested MoonECAT |
| Lockwire external truth | `lockwire/trace`、`lockwire/capture/pcapng` | trace strict reopen、pcapng bounded parse、byte-exact trace/capture mapping、zero-loss/full-consumption gate | link scope 必须通过同一 capture 的 trace mapping 与 tshark projection |
| profile oracle | `profile_cia402/effect_oracle*` | identity/expectation/request/observation/evidence strict reopen；只有 eligible external evidence 可判 physical effect | profile scope 只由完整 owner graph判定；provider/PDO/pcap 单独不能 Passed |
| Workbench | `composition/moonecat_workbench_verification.mbt`、`cmd/main` | server listen 前持有 launch closure；browser 只提交 request id | live handoff 继续由 server-owned closure 持有，client 不传 manifest/digest/grant |

## 固定 owner graph

独立 verifier 必须从 file CAS 重开 terminal bundle 及完整 evidence set（12 项固定 owner evidence，加上 confirmed/contradicted observation 所需的 1 项 external evidence）：

1. fixed Npcap preflight；
2. verifier deployment descriptor；
3. profile oracle identity 与 expectation；
4. safety manifest 与 consumed execute receipt；
5. post-capture target re-observation；
6. MoonECAT provider MainDevice evidence；
7. Lockwire terminal trace；
8. dumpcap pcapng；
9. profile oracle request、observation 与唯一 external evidence。

任何 fixed evidence missing/duplicate/extra、observation/external-evidence shape 不一致、digest/schema/owner 不一致、未完成 terminal、wrong runnable/operation/target/verifier、tool/trust drift 都使 verifier unavailable，VerificationRun 只能生成九项 `Incomplete`，不能部分猜测。合法 `not-observed` 可没有 external evidence，并仍允许其他 owner scope 独立评估。

## 九项评估策略

| scope | owner | V1C4 判定 |
| --- | --- | --- |
| `lockwire.windows-npcap.link-io` | Lockwire | fresh Ready preflight/reobserve、committed zero-loss trace、完整 pcap、exact mapping、tshark 每包消费与 EtherCAT frame decoder 一致后 Passed |
| `moonecat.esm-op` | MoonECAT | completed/clean terminal、明确 `enter-operational` owner event 后 Passed，否则 Failed |
| `moonecat.cyclic-rxpdo` | MoonECAT | 按SubDevice视角固定controller-to-device方向；每周期output image与manifest safe-image digest一致、copy generation/计划及逐PDU LWR join完整后Passed，否则Failed |
| `moonecat.cyclic-txpdo` | MoonECAT | 按SubDevice视角固定device-to-controller方向；每周期input image与逐PDU LRD response join完整后Passed，否则Failed |
| `moonecat.cyclic-wkc` | MoonECAT | 每个周期 datagram `actual_wkc == expected_wkc > 0` 且外部 link join 完整后 Passed，否则 Failed |
| `moonecat.base-coe` | MoonECAT | owner history 与 mailbox-service evidence 非空且无 terminal CoE failure后 Passed，否则 Failed |
| `cia402.safe-output-effect` | profile | 完整 oracle graph `physical_effect_pass_eligible` 才 Passed；contradicted 为 Failed；not-observed/transport-only 为 Incomplete |
| 两个 DC scope | MoonECAT V2 | 固定 `Incomplete`；V1C4 不把 register activity升级为 configuration/lock claim |

Passed scope 才进入 independent issuer；因此最多签发七项 V1 claim，两个 V2 DC scope不签 claim。transport/provider/pcap 不能替代 profile effect evidence。

## 实现计划

- `workbench_server/composition`：新增 immutable verifier deployment descriptor/reopen/evidence，并纳入 guarded operation static authority graph。
- `fixed_npcap_target`、`moonecat_full_run_native`：增加 owner-owned preflight target 与 re-observation strict reopen；Native execution注入 verifier/issuer。
- `cmd/ar7v_verifier`：在保持 identity operation 的同时增加 full-run CAS reopen、tshark/protocol join、nine-scope assessment与full-run signer allowlist。
- `cmd/moonecat_full_run_native`：closed argument parser；默认 dry-run，只有显式 `--execute-once` 才可进入 effectful factory。
- `cmd/main`：新增启动前 full-run native registration seam；浏览器请求不携带运行授权内容。
- tests/Hurl/lifecycle/browser：覆盖 graph tamper、scope policy、default dry-run、single-use launch、pre-listen registration与现有 no-live route回归。

## 非目标与硬件边界

- 本任务不伪造 external physical sensor；没有 eligible oracle response时 profile scope必须 `Incomplete`。
- 本任务关闭 software entry/verifier handoff，不以编译、fixture、localhost 或 transport packet 声称 fresh OP/PDO/SDO hardware evidence。
- V1V 仍需本次运行的机械安全 confirmation、fresh online preflight、真实 external oracle producer、pcap/tshark artifacts及设备现场窗口。

## 实现结果

- composition增加`MoonEcatFullRunVerifierDeployment`，冻结verifier executable、tshark、AR7 key、九项assurance plan与21个tshark字段，并作为第12项固定authority evidence进入bundle；合法`not-observed` graph为12项，带external evidence时为13项。
- native execution改为注入`[O, V, I]`三个port；strict re-observation decoder拆到独立artifact package，要求reobserve不早于guard receipt consume。dry-run把exact preflight持久化为`preflight.current`；execute只接受同一artifact上的15分钟内`safety.ready`，并仍在open前fresh reobserve。
- production directory handoff明确降为`TransportEvidenceOnly`。它可以保存diagnostic observation，但即使`confirmed`也不能得到profile Pass；真实`IndependentPhysicalSensor`或hardwired adapter继续由V1V部署并注入，不能由CLI参数或本地文件自称。
- full-run verifier从file CAS严格重开exact policy、九项无重复scope、12/13项owner graph、Ready target、manifest/receipt、provider evidence、zero-loss trace、pcap和oracle graph。capture先由MoonECAT `EcFrame` decoder与tshark逐包互验，再按ENI frame/command ordinal、datagram index、WKC及LRD/LWR payload逐PDU对齐provider cycle facts；Base CoE同时要求外部CoE projection且全部application result为成功类。
- issuer不再只按`Passed + verifier_id`签名。full-run sign会用固定binary hash重新运行完整graph，并只接受byte-exact重算出的assessment；因此unknown/V2/forged Passed assessment不能单独签名。signer seed导出的公钥、deployment公钥和shared public trust pin必须一致。
- CLI默认`--dry-run`，`--execute-once`只接operator/safety/oracle binding intent，不接permit、grant、manifest或path；输出以stage record区分`not-started`、`capture-started`、`backend-opened`、`provider-attempted`与`provider-executed`，effectful调用抛错或post-permit failure只能报告`unknown`，不得回退成false。Workbench selector在listen前安装同一server-owned launch，单进程只消费一次；unit test用无I/O injected launch验证首次handoff及第二次拒绝。

## 验证结果

- independent verifier release二次构建均为SHA-256 `d1a5356e02e6db8e2815d03abbf33fcfe275688e5e502084a09c89246719e03f`，证明deployment pin不再进入verifier自身依赖闭环；`init-key`返回固定公钥`3b2e84640e95ff4937fc2c525bd41756da07cea02cb81549bd1609b66d9f3580`。
- targeted native tests：verifier`9/9`（含12/13 identity closure、tool/key drift、Base CoE gate及真实Simulation provider多周期/多PDU join/index tamper）、native`6/6`、native CLI`3/3`、Workbench main`5/5`、package-boundary`25/25`；public `moon info`已更新并审查`MoonEcatFullRunNativeExecution[O,V,I]`、launch、artifact、Ready target与shared key pin。
- native Workbench lifecycle在9095通过6-request Hurl、typed client、frontend deterministic gzip与server stop gate；browser extension只读确认native selector、`StartRun` blocked、`EtherCatVerifyRun` server-owned enabled，未点击live action。
- workspace `moon check --target all`为149个既有warning/0 error；`moon test --target all`为wasm`1619/1619`、wasm-gc`1619/1619`、JS`1620/1620`、native`1670/1670`；99-package/222-source/54-interface boundary oracle、targeted fmt/info与`git diff --check`均PASS。
- fresh dry-run仍为`ready=false`、3 issues；fixed preflight digest `6f29f2a20bd8f93b956802986fcc17334e25bcbe2d827eac135b9af37a486bc4`，exact interface ifIndex 10仍为`link-offline`、0 bps。未创建Ready target、safety manifest、permit、capture、frame、assessment或claim。

## 审计结论与后继依赖

- fresh-eyes审计先以FAIL发现并推动关闭signer任意Passed签名、file oracle冒充physical sensor、PDO方向反置、WKC/CoE gate错位、逐PDU缺失、sorted artifact bundle定位、monotonic/UTC混用、stage false report、provider evidence schema误用和verifier self-hash等问题；最终源码审计PASS，无剩余Critical/High/Medium/Low。
- V1C4只闭合独立验证、issuer与入口。当前R3B1 deterministic full-run program仍未enqueue application-owned Base CoE probe，因此它不能为`moonecat.base-coe`产生positive application result；后继`ECAT2-V1D-FULL-RUN-BASE-COE-PROBE`必须在V1V前由MoonECAT provider-owned typed seam补齐，root/Workbench不得直接构造CoE payload。

## 来源

- `TASKS.md` V1C4/V1V，访问日期 2026-08-26。
- `docs/research/ecat2-v1c1-profile-effect-oracle-contract.md`、`ecat2-v1c2-safety-manifest-one-time-guard.md`、`ecat2-v1c3-native-verification-run-capture-cas.md`，访问日期 2026-08-26。
- `workbench_server/ar7v/independent_ports.mbt`、`cmd/ar7v_verifier/main.mbt`，访问日期 2026-08-26。
- `MoonECAT/isochronon_provider/full_run_evidence.mbt`，访问日期 2026-08-26。
- `lockwire/capture/pcapng/correlation.mbt`、`MoonECAT/isochronon_provider/verification/identity_evidence.mbt`，访问日期 2026-08-26。
- `C:\Program Files\Wireshark\tshark.exe -G fields`，Wireshark 4.6.3，本机读取日期 2026-08-26。
