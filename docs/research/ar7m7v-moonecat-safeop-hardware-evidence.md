# AR7M7V MoonECAT SafeOp 实机证据

## Scope

- Task：在 fixed “以太网 2”/Npcap/VT EX CA20 target 上执行 AR7M7 的 exact
  `VerificationRun`，为 link I/O、SafeOp read-only PDO 和 WKC 三个 atomic scope
  分别产生 assessment，并只为 Passed scope 签发 claim。
- Runtime stage：fresh permit、cooperative lease、dumpcap、environment re-observation、
  already-open Lockwire session、MoonECAT identity→PreOp→SafeOp→1000-cycle LRD→PreOp、
  bundle freeze、independent verifier/tshark、claim append。
- Boundary：允许打开指定 NIC、capture 和连接指定从站；不进入 OP、不写 RxPDO/output、
  不启用 DC、不做 reconnect、CiA 402 控制、timing/zero-copy/multi-slave/认证结论。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt / Gate |
| --- | --- | --- | --- |
| AR7M7 composition | `workbench_server/cmd/ar7m7`、`workbench_server/ar7v` | fresh request/permit 和唯一 `VerificationRunApplicationEntry`，fixed host/capture/CAS/verifier/issuer。 | Adopt；最终 run 使用已审计 root commit `e08c555`，包含 AR7M7~AR7M15。 |
| Stack operation | `MoonECAT/isochronon_provider` | exact ESI/profile/binding，identity gate、PreOp/SafeOp 配置、1000 个只读 LRD cycle、PreOp cleanup。 | Adopt；最终 run 使用 nested commit `bc974b6`，协议字段不进入 root。 |
| External join | `MoonECAT/isochronon_provider/verification` | result `.v2` 内嵌 identity artifact，关联 native trace/SII raw、pcapng/tshark、PDO payload 与 WKC。 | Adopt；初始 join 为 `500cf85`，最终 nested `bc974b6` 已包含 ECAT-P1-008~012 修复。 |
| Fixed target | AR7V historical evidence | GUID `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`、LUID `1689399716741120`、MAC `c8:ff:bf:03:53:af`、100 Mbps。 | Fresh re-observe；历史 identity claim 不能替代本次 cyclic evidence。 |
| Tool trust | `workbench_server/ar7v_deployment` | fixed dumpcap/tshark/DLL identity、verifier absolute path + SHA-256、accepted public key。 | 文件 hash、运行前后 process identity 和 environment artifact 必须一致。 |

## Abstraction And Interface Proposal

本任务不新增第二个 live API。唯一执行入口是：

```text
moon run workbench_server/cmd/ar7m7 --target native
```

CLI 只输出 bounded run summary；权威事实来自 file CAS 中按 bundle direct reference
重开的 environment/result/trace/pcap、assessment 和 claim graph。现场回填至少记录：

- session、terminal、runnable、bundle；
- 四份 evidence 的 owner/schema/digest/octet count；
- packet/trace/mapping、cycle count、observed WKC/mismatch facts；
- link/PDO/WKC assessment status/digest 和对应 claim digest；
- verifier/tool/NIC identity，以及失败时的 exact lifecycle stage/detail。

## Risks And Open Questions

- 设备 ESI 与实际 mailbox/PDO mapping 若不一致，operation 必须在 SafeOp cycle 前失败并
  清理回 PreOp；不能用本地 projection 覆盖 online readback。
- Npcap 可能观测 local TX echo；MoonECAT/Lockwire join 必须 exact 消费 echo 和 response，
  不能把 echo 当从站返回。
- 1000 个 4 ms cycle 加配置过程必须落在 30 s provider deadline/capture、12288 provider
  evidence、32768 trace、8192 frame/packet、16384 pcapng block 和 16 MiB capture 的
  AR7M11 固定界限内。
- 单次 WKC mismatch 使 WKC scope Failed 但允许继续观测；连续 3 次提前中止时不得伪造
  完整 cyclic claim。无论成功失败，消费 permit 后都必须保存 terminal/incomplete graph。

## Implementation Targets

- 先验证 target interface、DLL/tool/verifier exact identity，确认无遗留 capture/runtime
  process。
- 执行一次 fresh `ar7m7`，保留 stdout/stderr 和 CAS graph。
- 只在证据可独立重开、审计 PASS、验证命令通过后回填 README/current capability、
  architecture/migration/TASKS，并以一个 root commit 收口。

## Live Diagnostic Record

2026-08-05 在 fresh preflight 后连续执行两次唯一入口。两次都在约 4 s 内以
`ProviderOperationStage` 的 `ActivePdoMappingRejected` fail closed，未进入 SafeOp
cyclic loop、未产生 claim；expected/observed mapping digest 在两次运行间完全稳定：

```text
moon run workbench_server\cmd\ar7m7 --target native

expected=39e8bb72f3919543140bc1b51d74b0688cd79d00c30c64b6f4a3bddb8d599312
observed=5c847378a49c0e97418bcbb345df4e2d3063948c9b3cb4850be654acb6b1d89b
```

第一次运行是 session `ar7m7-89360515000000`、incomplete bundle
`e995644bec43487fb3c1fa34449a021689bdb7992ee3cd7e8a315af2c2f2530b`；第二次是
session `ar7m7-89534984000000`、incomplete bundle
`d7acacb17ed0a30b05d3ff5ac30028af516dfa3bbbc02a46fe2a4a697e0db51c`。第二次
bundle 可从固定 CAS 重开，直接引用 environment
`e790b552d7b2f7c1d18e7898fc7befdf6f69e3795ec6639edb85a206fbc44c29`、lossless
trace `d280be9278bbc899b0cee333329b3429b1ccdc0925847d03e48c4c3bb99fb781`
和 partial capture
`df1e456cefc7661d4018d5d3fc9ab20f2942a3502442df0aba0e971467bfc974`；三个 scope
assessment 均为 `Incomplete`，claim 集为空。运行前 residual process count 为 0。

从第二次 committed trace 的 mailbox response 逐条解码得到：

| Direction | Assignment | Active PDO | Ordered entries |
| --- | --- | --- | --- |
| Rx | `0x1C12 -> [0x1602]` | `0x1602` | `0x6040:00/16`, `0x60FF:00/32` |
| Tx | `0x1C13 -> [0x1A02]` | `0x1A02` | `0x6041:00/16`, `0x6064:00/32` |

原始 ESI 的 `<RxPdo Sm="2">` 和 `<TxPdo Sm="3">` 只声明 `0x1600/0x1A00`，
各含 8 个 entry；embedded projection 与原文一致。因此在线 direction/entry decode
错误和 ESI projection 丢失可排除，失败根因是设备当前活动 assignment 与已激活 ESI
过程 PDO 声明不同。MoonECAT 通用 runtime 已有 PreOp PDO mapping/assignment command
应用能力，但本 SafeOp 纵切的既有 D04 明确“首轮不自动 remap”。用户随后裁决采用
TwinCAT-like optional feature：nested `ECAT-P1-008`/commit `0e8ae81` 已把 PDO Assignment
与 PDO Configuration 做成 provider-owned、默认关闭、运行前冻结的独立选择，并保留 exact
online readback。root `AR7M8` 只为当前 VT EX CA20 SafeOp composition 显式选择两项都开；
不得放宽 exact gate、从对象字典猜测 `0x1602/0x1A02` profile，或让 root 解释 EtherCAT PDO。

启用下载后的 fresh session `ar7m7-113492468000000` 首次暴露 startup mailbox drain 的
零时限 outstanding transaction，incomplete bundle 为
`c619dfb25151277cd963253174a838524e2788995a555947400220cfc72d3a6a`；nested
ECAT-P1-009/commit `e1276b4` 以 deterministic red/green 修复。随后 session
`ar7m7-114279078000000` 不再出现 frame-context 错误，committed trace 已走完 PDO 下载和
online entry readback，在约 2250 events 后开始 process mapping 时触达原 15 s deadline；
incomplete bundle `4f0adec05695f3caf1f531b4716b698c3edbaf258593abb9cdbe2a32eef62dad`，三个
scope 仍均为 Incomplete、无 claim。该证据触发 AR7M9：capture/run budget 必须同时扩展为
仍有界的 30 s，不能只延长某一处 timeout。

AR7M9 后的 fresh session `ar7m7-115526328000000`、bundle
`4c63002a1b614d58b2560b50f5ff3a217700382a3bbaa0e6910fb6e8c8212a76` 已越过上述全部
配置、readback、process mapping 与 SafeOp，产生 115 个 WKC=1 的 cyclic response；三个
scope 仍为 Incomplete、无 claim。trace
`93de1cff0eab12af127fcfc3292344b8c76295e9146bd6090655e3167a2f5e9f` 共 3584 events，
cyclic TX 从 event 2436 开始，间隔由约 114 ms 增长到后段约 159 ms，30 s deadline 最终
耗尽并导致 cleanup 无法发送。源码审查确认设备/Npcap 已及时响应，增长来自 Lockwire
`RunTrace` event/blob 每次 append 对全历史线性扫描的 O(n²) 开销；该阻塞转入 AR7M10，
不得通过减少 1000 cycles 或把实际间隔声称为 4 ms 来绕过。

AR7M10 后的 session `ar7m7-116998328000000` 在约 15.5 s 内完成 1088 次 setup TX 与
983 个 WKC=1 cycle，随后 provider evidence sink 在 8192 events 处 fail closed；trace 已约
20712 events、4142 个 `RxWithFrame`。nested ECAT-P1-010/commit `0ebb48b` 只开放 typed
evidence capacity，root AR7M11/commit `10ea60e` 固定选择 12288 evidence、32768 trace、
8192 frame/packet 与 16384 pcapng block，没有改变 EtherCAT 语义。

AR7M11 后的 fresh session `ar7m7-118884203000000`、incomplete bundle
`1386917e4cccf597e6ee2d56c20f398320c41e577f3cbe3d7be48ad7f45e1443` 已提交完整
MoonECAT result `7a4bdea887e878a613f8652b428d40605bd023192f517e19def84d0bacb6abf1`
（128201 bytes）与 trace
`6f647c045f6bbadf577e7a8dfb9ac85f7b0243a9472d55128cd6515488381093`
（7414898 bytes），证明前述容量缺口已越过；最终在 `CaptureFinalizeStage` 以
`dumpcap did not exit with complete bounded stdout/stderr: no-stderr` fail closed，三个
scope 均为 Incomplete、无 claim。根因是 dumpcap `duration:30` autostop 与 native process
强制 deadline/pipe drain 共用同一瞬时边界：首次 wait 可先返回 timed-out，随后 pipe 闭合后
exit facts 不一致。AR7M12 分离 30 s capture deadline 与 fixed 5 s process/EOF finalize
grace；不接受 timed-out exit，也不跳过 stderr EOF、ISB 或 zero-drop gate。

AR7M12 后的 fresh session `ar7m7-119502812000000` 已以 `terminal=completed` 完整提交
bundle `2392a7d2313ca012e96cbd96be8bdf77757202d41083f99a8777073224d42fd0`：
environment `d17d8b322d57a963e53bf5a087050aac69341a15e47aee133ec59ed2cca86c6c`
（1347 bytes）、MoonECAT result
`53052f2751a6c9c1ea7ab491a879879b45da70d0c6b4bbb0fbc12fa1fd836c15`
（129533 bytes）、trace
`e89aba75a86eb7b773bfa9a1f68c387c901b9372454b61dac94af9993360f33f`
（7377584 bytes）和 pcap
`b4bbe92fae5af98a992bae039006f6152f6fff199a3052ac21ebad220e12921f`
（404440 bytes）。capture lifecycle 已闭合，但三 scope 均因 zero-based packet 74 的
FPWR register projection mismatch 为 Incomplete、无 claim。raw PDU 的 128-byte data
前 19 bytes 被 Wireshark register-specific dissector 消费，generic `ecat.data` 仅保留
109-byte exact suffix。nested ECAT-P1-011 commit `1bb5d58` 固定了 register residual suffix，
root AR7M13 commit `6434609` 重建部署 verifier。

随后 fresh session `ar7m7-120693031000000` 同样以 `terminal=completed` 提交 bundle
`6edd4d3cafb8896e234b81514c944e1a0ca155fa7aef7b9a3165b1ae2965a740`：environment
`4248576012da6cc54b7fe4c7fb4429580117c72ed424a64cc31603ddc192592a`
（1347 bytes）、MoonECAT result
`39e4c3de68d465bb1aeac0db88333183690bdc374b031bd9697946a63b729788`
（128199 bytes）、trace
`b80c022327caa985a9882e98bcd6f2c7f85e1f890ed3354a9079b325aab1fb28`
（7377353 bytes）和 pcap
`954adbeedd8f8480c8181bf1036dea9b050d0de501d6cbb585e17096255b1b04`
（404440 bytes）。三 scope assessment 分别为
`e5369480b69ed520b0251ce8e991deb75cdb6f4c93848ab36c35f7f428b957a1`、
`a8cd74375db3fee979d3099a07b4717be98aaf25c2b4a4a4c14adb6bfbf313f8`、
`d2aa9d1727e110210885a535d581c54305bcee39fe5b5f060b6cc5963110b5a3`，均为
Incomplete、无 claim。拒绝点已后移至 zero-based packet 2178，即 pcap frame 2179 LRD：
21-byte generic data 完整，但 Wireshark 4.6.3 不为 logical-address datagram 输出
`ecat.adp/ecat.ado`，且本机 field registry 没有 logical-address 替代字段。nested
ECAT-P1-012 commit `bc974b6` 固定 LRD/LWR/LRW 完整 data + empty ADP/ADO，root AR7M14
commit `71eb3a1` 已部署 verifier SHA-256
`9f85a8b11a26ddeaddf7436b60a888cbffd2b963e71189ddcf99894a34fd2afd`。

AR7M14 后计划的下一次 fresh preflight 尚未访问 NIC 即被 Codex 执行环境拒绝：提权审批
使用额度已耗尽，系统明确禁止以其他命令绕过，并提示 2026-08-08 11:48 后再试。因此本
任务暂时 `Blocked`，而不是 Done；恢复后必须重新重验 NIC/tool/DLL/verifier identity 并生成
fresh one-time permit。旧 bundle 的 environment 固定旧 verifier identity，不能离线改写或
用新 verifier 重签，也不能据此声明 link/PDO/WKC Passed。

AR7M14 后的权限 blocker 已在本轮恢复。fresh preflight 重新确认 fixed NIC/tool/DLL/verifier
identity 后，session `ar7m7-135070578000000` 以 terminal completed 提交 bundle
`6b1fbaafb9e170303fc0c5ec05bada481cf8fdcfa9a9592b81f43d57ed3ea4c0`，四份 evidence 为
environment `94c8c9c922545b1a4ee6e06d756c255dfda2bbcb62349bdd4111f7c136c6e329`、result
`7cb6fb54e1815f83a7c47e8c99ee83d32b3085589191198ba3a3b21090504fa5`、trace
`000c7b1add7b4d65b84d4e50a9d7c50d27ca7eeed4defd4cad1f94562f0d812c` 和 pcapng
`ce7b9f5c31b354bab293da79942807cb94d84acd9814dc3211be9b6c777aad16`。independent verifier
证明 4146 packets、1000/1000 LRD PDO payload exact 和 1000/1000 WKC exact，link/PDO/WKC
assessment `92e4db089a5b79e0a1b5e687c0fba5f177c8e1e96cc7597ad9e02e4cc17b04fb`、
`187b22c619238f7bea815aa559025a46fefa3ad313bf8f47b21fd519fa8b8799`、
`e4157f18f90b3c60d6bf2b71e9b5d5f6966ec25702aa761fbcdea41bb1cf63c3` 均为 Passed。

本次 graph 仍不能验收，因为独立 signer 的历史单 identity gate 拒绝 SafeOp verifier ID，原子
claim set 未形成。AR7M15 已用 exact 双 identity allowlist 修复并部署 verifier SHA-256
`21c0cdc667f940bc4f74117c60764c73815a6096ce1a8bc60ca1972d48d45467`；旧 graph 不重签，
AR7M7V 当时恢复 Open 并等待该提交后的 fresh run。

## Final Fresh Evidence Graph

AR7M15 root commit `e08c555` 后重新执行 exact preflight。目标“以太网 2”为 Intel I226-V #2，
GUID `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`、ifIndex `11`、MAC
`C8-FF-BF-03-53-AF`、link up、100 Mbps；运行前 residual capture/runtime process 为 0。
environment artifact 固定 dumpcap、tshark、wpcap、Packet 和 verifier 的 absolute path/hash，
其中 verifier SHA-256 为
`21c0cdc667f940bc4f74117c60764c73815a6096ce1a8bc60ca1972d48d45467`。

唯一 live 入口随后返回 `status=passed`：

```text
session=ar7m7-136182921000000
terminal=completed
bundle=e3f9ab137770f8de97ea0522668a83a0b0c848e6506d8d1af314b1050876f680
failure=
```

从 bundle direct references 只读重开的四份 evidence 为：

| Owner / schema | Digest | Octets |
| --- | --- | ---: |
| `lockwire.native.npcap.environment` / `isochronon.ar7m7.windows-npcap-safeop-environment.v1` | `69595686c8ce7245a16a6b03fbd50cf38d5f6847f4fa348f20e7f0e6dde17412` | 1347 |
| `mokomoking2501/MoonECAT/isochronon_provider` / `moonecat.safeop-readonly-pdo-result.v2` | `f6489efc2140914cadf0b61ee4e6274bd3d4a62bfef73dfe51492ec5f4023120` | 128199 |
| `lockwire.trace` / `lockwire.run-trace-artifact.v2` | `35d7e8e0b2612e3d6403b8c7a3aee9aacc0401456c177f52f45e26054270870f` | 7377256 |
| `lockwire.capture.pcapng` / pcapng evidence | `052a0249727eef4929728468867139e13728707b7735b01b77719b52262452f1` | 404256 |

independent verifier 使用 `moonecat.safeop.verifier.v1`，每个 assessment 都 direct reference
上述四份 evidence 加 bundle，共 5 个 artifact refs：

| Atomic scope | Assessment | Independent fact | Claim |
| --- | --- | --- | --- |
| `lockwire.windows-npcap.link-io` | `d6d7c21753e54ec61239b5c11fc4cad2e2336c820851ee5276fb10659dda8db9` Passed | 4188 packets；trace/capture/tshark mapping `89cc18e50889382148cb2eb408c31b8c3d61bb75153f91bc902ce333df2acea8` complete | `98614d193ea0f7f5a7c717f0e1cb5d40aec07e49ef78dbf6132cd2fd738c6050` |
| `moonecat.safeop-readonly-pdo` | `2b2dd0c943f488d81e795c3372eff50b2b55fbfcb7c7da2de34d1fddbee6e1d4` Passed | 1000/1000 LRD response payloads match canonical cycle digests | `f13954e167bb0a45c6e8fc31c8066a4f692a7bef3101931aa284d258d9e03ff5` |
| `moonecat.safeop-wkc` | `ba3774595ee1e71cd3b162097cb3a5b3d28b6c7dda5ab8859a8c9a1169be7c18` Passed | 1000/1000 LRD WKC match pinned target | `2b1a41d2aeba84925262fc9d2b55377642997e67c58f44dd706e34b0bae6632e` |

三份 claim 的 canonical body 分别精确绑定上述 scope、assessment、五个 artifact refs、subject、
target `windows-npcap.i226v-2`、policy、verifier 和 key
`ar7v-device-verifier-2026`，scheme 为 `isochronon.verification-claim.ed25519-v1`。claim issuer
先用 accepted public key 独立验证 Ed25519 signature，application 再检查 claim 与 frozen
bundle/assessment exact 匹配后才 append；没有重签旧 session。运行后 residual process 仍为 0。

该 graph 只闭合 fixed target、SafeOp、read-only TxPDO 和本次 WKC 三 scope。它没有进入 OP、
没有 RxPDO/output、DC、reconnect 或 CiA 402 control write，也没有验证 4 ms timing 精度、
object-level semantic bridge、multi-slave、zero-copy、互操作认证或 production readiness。

## Audit And Validation

fresh-eyes audit/review 最终 `PASS`，Critical/High/Medium/Low 均为 0。审计先发现 survey 仍把
初始 AR7M7/ECAT-P1-007 commit 写成最终执行 pin，已改为 root `e08c555` 与 nested
`bc974b6`；同时逐项核对 bundle direct refs、三个 assessment/claim digest、scope 边界、
ifIndex 作为 fresh fact 而非 stable identity、旧 graph 不重签，以及 root/Lockwire 不获得
PDO/SDO/WKC 解释权。未发现 public API、generated `.mbti`、HTTP/frontend route 或 lifecycle
变化，Hurl/lifecycle 不适用。

Validation：fresh live CLI `status=passed`；bundle 与三个 assessment 通过只读 CLI exact 重开；
运行前后 residual process 均为 0；AR7M15 code baseline 的 workspace tests 为 wasm/wasm-gc
`3134/3134`、JS `3135/3135`、native `3298/3298`；本 docs-only closure 再执行
`moon check --target all`（59 个既有 warnings、0 errors）、targeted `moon fmt --check`、
六个 changed Markdown 文件的 relative-link check、`git diff --check`，全部 `PASS`。

## Sources

- `docs/research/ar7m7-moonecat-safeop-verification-run-composition.md`, accessed
  2026-08-05：exact no-live application composition 与 verifier dispatch。
- `MoonECAT/docs/research/ecat-p1-007-safeop-identity-evidence-join.md`, accessed
  2026-08-05：embedded identity artifact 和同次 trace/SII raw join。
- `docs/research/ar7v-windows-moonecat-device-evidence.md`, accessed 2026-08-05：
  fixed host/tool identity、历史 identity live procedure 与 evidence graph 约束。
