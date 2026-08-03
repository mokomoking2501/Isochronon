# AR7V Windows/Npcap/MoonECAT 实机证据

## 任务边界

本任务只验证一个固定的 Windows/Npcap/MoonECAT `VerificationRun` 纵切：

- 目标是“以太网 2”对应的 exact NPF interface；
- operation 是 stack-owned `moonecat.inspect-bus-identity`；
- 一次运行同时评估 `lockwire.windows-npcap.link-io` 与
  `moonecat.inspect-bus-identity` 两个 atomic scope；
- 证据必须包含 fresh environment、provider result、完整 Lockwire trace 和独立
  pcapng；独立 verifier 再调用固定 tshark 做交叉验证并分别签发 claim。

本任务不验证周期 PDO、WKC/DC 稳态、mailbox/SDO、CiA 402 状态机、断线重连、
hardware timestamp、802.1AS、zero-copy、ProductionRun 或多从站现场拓扑。
EtherCAT/SII/ESI 语义继续只存在于 MoonECAT owner；Lockwire 只提供链路运行、
deadline、trace、capture/process 和 backend lifecycle。

## 固定目标

| Fact | Exact value |
| --- | --- |
| target identity | `windows-npcap.i226v-2` |
| NPF interface | `\\Device\\NPF_{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}` |
| GUID | `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}` |
| LUID / ifIndex | `1689399716741120` / `14` |
| current / permanent MAC | `c8:ff:bf:03:53:af` / `c8:ff:bf:03:53:af` |
| interface type / physical medium | `6` / `14` |
| link | up，TX/RX 均为 `100000000` bit/s |
| Npcap | `wpcap.dll` SHA-256 `cc843f391bda19188e900f66aaa409e3a1a89f50070d0da58d81c571e1cb3678`；`Packet.dll` SHA-256 `6a4b87288bf5bc35de2c0831f1833686d4a6a1de9b6e71b3d22e1f856870ebcb` |
| dumpcap / tshark | Wireshark `4.6.3`；SHA-256 分别为 `1e5addf93478d0009d15c30c0603cf25cec507d07211f69907e00b54b202ecc5`、`c578828b63b0c37d9bf56d59351fff86b00aa61d8d54170ca881138f25ac8703` |
| verifier | key id `ar7v-device-verifier-2026`；public key `3b2e84640e95ff4937fc2c525bd41756da07cea02cb81549bd1609b66d9f3580`；最终 executable SHA-256 `dc6e52d72a6c58ed7883a21786dc767789ac5bf18117eaac0c4b78224c78ef08` |
| selected profile source | `VT_EX_CA20_20250705.xml` SHA-256 `B43DB4729C60F4DE54B4C769D4D0E308B0884FAE66D85BF45ECCAE4A3A417FC2` |

environment port 在 permit 消费后、backend open 前重新读取 SDK/Npcap interface
facts，并要求以上 identity、link、speed 与 DLL identity exact match；变化即 fail closed。
verifier executable、dumpcap 和 tshark 均使用固定绝对路径与运行前后 SHA-256 检查，
不执行 project/provider 提供的路径或 shell command。runner 不接受 verifier hash 或
public key 命令行参数；`ar7v_deployment` 固定 executable digest 与 trust key，而且该
package 只进入 runner。verifier 只依赖 `ar7v_contract` 与 AR7V-specific
`ar7v_host`，生成的 C 闭包不含
`native.npcap`、`LinkSession` 或 `Ar7vOperationPort` symbol。

## 实现纵切

`workbench_server/ar7v` 是 composition-owned concrete target，负责编排：

1. durable nonce preflight 和一次性 exact `RunPermit`；
2. Windows named mutex 排他 lease；
3. dumpcap 先启动并确认 exact interface IDB；
4. fresh interface/Npcap/tool environment evidence；
5. `native.npcap` backend open；
6. MoonECAT `inspect_bus_identity` 使用 current MAC、absolute deadline 和
   own-TX echo relation 执行；
7. backend terminal、dumpcap finalize、四份 evidence 原子冻结为 bundle；
8. 独立 verifier 从 CAS 严格重开全部 artifact，运行 tshark，逐 packet 关联
   provider result、trace、pcapng 和 projection；
9. 对两个 exact scope 各追加一份 Passed assessment 和 Ed25519 claim。

persisted assessment/claim 的 `assessed_at_ns`、`issued_at_ns`、`expires_at_ns` 使用
Windows precise wall clock 转换为 Unix UTC 纳秒；process deadline 和协议事件排序仍使用
`native-monotonic`，两种时间不得混用或相减。

## 现场诊断与 fail-closed 修正

首次真实链路暴露了 no-live fixture 未覆盖的边界，均先产生 Incomplete 或不签 claim，
修正并增加回归测试后才重跑：

- EtherCAT Slave Controller 会把响应源 MAC 的 locally administered bit 置位，因此
  请求 `c8:...` 对应响应 `ca:...`；MoonECAT response context 现在显式接受这一关系，
  但仍拒绝其他源地址漂移。
- broadcast read 响应的 position/ADP 会由经过的从站递增；单从站现场为 `0 -> 1`，
  matching 规则和 fixture 已同步。
- pcapng EPB 的 timestamp high/low 32-bit word 曾按相反顺序组合，导致约 21 ms 的
  capture 被误判超过 10 s；parser 和独立 fixture 已修正。
- Windows child process 的 pipe drain 不能把 process exit 等同 stdout/stderr EOF；
  dumpcap、tshark、verifier 均在有界 deadline 内 drain 到真实 EOF，stdin early broken
  pipe 也会 fail closed。
- tshark 字段分隔符固定为 `/t`，输出逐行只去除 CR，不再丢失合法的末尾空
  `ecat.data` 列；每个 capture packet 必须恰好一行、13 个字段，MAC、EtherType、
  command、ADP、ADO 和 datagram length 必须与 MoonECAT 对原始 frame 的独立 decode
  逐包一致。Wireshark 的 register-specific dissector 会消费 payload 并省略通用
  `ecat.data`；因此空列只表示该字段未投影，非空列仍必须逐 byte exact match。
- verifier error response 原先会被 runner 先报成泛化的 response-shape 错误；decoder
  现在先验证 action/status，再保留 bounded rejection detail。该修正不改变 fail-closed
  结果，只让现场失败可诊断。
- trace artifact v2、bundle v3、assessment 和 claim 都从 canonical bytes 严格重开；
  capture/trace mapping 支持同一 local-TX echo bytes 的 exact ordinal 消费，不接受
  missing、extra、duplicate 或顺序漂移。

Beckhoff ESC technology datasheet 说明源 MAC 的 locally administered bit 可由 ESC
置位，也说明 broadcast datagram 经过每个 slave 时 position 增量；这些行为不是
Lockwire 协议语义，而是 MoonECAT response matcher 的协议事实。

## 最终硬件结果

任务窗口为 2026-08-03，最终 artifact 的本地时间跨到 2026-08-04 02:56 CST：

```text
schema=isochronon.ar7v.run-result.v1
status=passed
session=ar7v-64961265000000
terminal=completed
bundle=00ec5c5bf94c03d93d7ecbd0627dd583ff5c92718b5b6d7dbcace77a54ef6e7b
```

| Artifact | Digest / result |
| --- | --- |
| environment | `b2e2538eb1f9b7b5a252e47ed3adc6198e3065124f80c05ab56948bf758e301d`，1071 octets |
| MoonECAT result | `2888b7ad496d806e88528e62d60109b3e1fa39467958a4bd592fa1e6ffef2d33`，7674 octets |
| Lockwire trace | `d69865905cbb3b058f2b661cb80af66c4fa5301beaf9385c85ce5700f5867d50`，46311 octets |
| pcapng | `d4346be4e4ca69758e1e89683c6a1e530cbf96705093d05fb5e0f0288ab3b3e4`，2736 octets |
| exact mapping | `c3bca6aed6f45db4b405b7bdb7fb552920f87c530bd6d2d2951e5497f3fb4c4f` |
| link assessment | `d50154ce588487b5cff1abc656034eb26a73c55291408f1d1ccf612ae4c39f90`，Passed |
| identity assessment | `7842a2e2c5338c5cec08f843450830249384b8437c74127fcf7b78278c410d40`，Passed |
| link claim | `8d9a6b19258ff31df8d66f4b6897f91b80a92e87b1f747dd8f47ed3ffc0ea064` |
| identity claim | `95ed19223f5d23affea6f9ef24ed8f5b703ac5d41d86fe825c5b495e35502bbf` |

capture 包含 24 个 packet；trace/capture/tshark 共同确认 12 个 transaction，每个 TX
在 Npcap capture 中先出现 local echo，再出现从站 response。最终 observed topology
只有一个 position `0`：vendor `5596774` (`0x00556666`)、product `40200`
(`0x00009d08`)、revision `2025070500` (`0x78b41fa4`)、serial `0`；由于 selected
profile 未钉 serial，identity strength 为 `model-and-topology`。BRD response WKC 为 `1`。

两份 claim 的签发/过期时间均以 canonical Unix UTC 纳秒存储，过期时间各增加一小时；
issuer 已用 fixed accepted public key 在 append 前完成验签。

## 能力结论与剩余边界

本任务证明：对上述 exact target、exact runnable、exact profile/topology、exact tool
identity 和本次一次性 permit，Lockwire Windows/Npcap link I/O 与 MoonECAT
`inspect-bus-identity` 的同一 `VerificationRun` 闭环成立，并有可重开 artifact graph、
独立 pcap/tshark 交叉验证和两个 atomic signed claims。

它不证明：

- 任意 Windows NIC、任意 EtherCAT 从站或多从站链；
- cyclic PDO、WKC/DC 稳态、mailbox/SDO、CiA 402 或 drive control；
- wire completion、无丢包的普遍结论、断线恢复或 production lifecycle；
- DMA/AF_XDP/end-to-end zero-copy、实时调度、hardware timestamp 或 802.1AS 精度；
- Linux raw、STM32/ThreadX、PROFINET、互操作认证或发布级 evidence。

当前 signing seed 位于本机 basic filesystem，API/依赖边界只允许独立 verifier 读取，
但尚未用独立 OS account、ACL、TPM/HSM 或 remote signer 做权限隔离；因此这是实验阶段
accepted verifier target，不是发布级密钥托管或认证证据。

下一阶段 `AR7C` 只能消费与其 operation/environment/policy exact compatible 的 claims
生成短期 grant；本次 identity claim 不得授权 cyclic exchange，grant 也不得代替新的
one-time `RunPermit`。

## AR7VF concrete policy 重验补充

AR7C intake 发现上述首次 claims 引用的是不可重建的
`policy.offline.default` / `aaaa...` placeholder，因此它们的签名仍是有效历史证据，
但不能派生 production grant。AR7VF 将 policy schema breaking 升至 v2，以
runnable-independent requirements 消除 policy/runnable digest 循环，并由 deployment
固定 concrete identity policy：
`policy.moonecat.windows-npcap.identity` revision `1`，digest
`7658529c90a8d2c295c70da0be36d07ec978639517b6a145840fd33a7faf34c4`。

重建 verifier（SHA-256
`82f02b4d9833912da7731ccd8f9bd96d5510824146c3ffb98f20fdf064fefe7d`）后，
2026-08-04 在相同“以太网 2”固定 target 上以 fresh permit 重验：

| Artifact | Digest / result |
| --- | --- |
| session | `ar7v-67621984000000`，Completed |
| runnable | `60058b150f509193285ae52084e544ddf377b769e9b0cca4e5dfef610488611a` |
| bundle | `cfc37e9864e9a6403004fcac65a389ec7cb9858f1defc6523c224164f639c43a` |
| environment | `e438265c1a25bf6e8ab2ca51de33444d02f774972e5a4173ece7e460cdb56068`，1071 octets |
| MoonECAT result | `bb2c319e9b0bacd6af425800fe650d19abafec97da811202db9f27c16c57a5cc`，7674 octets |
| Lockwire trace | `bb994d73a6a0a4a42eea2ac9716d5a16fa71ecac298161d7c87582164c8f1bc1`，46311 octets |
| pcapng | `284a1578ed14abe8b2910fb4e7b54566ca82866690f6034600686ea0e91185d0`，2736 octets |
| exact mapping | `c3bca6aed6f45db4b405b7bdb7fb552920f87c530bd6d2d2951e5497f3fb4c4f`，24 packets / 12 transactions |
| link assessment | `4c480a3c9dd6b056212047caa9e50bde770e80e9a30287ef52e3cdb082434166`，Passed |
| identity assessment | `ec4c280333187cdd623792858f885b8bb8ffd59b1676174c128995daec89891c`，Passed |
| link claim | `ad30865d7a90748f2faf09f1618185850186f1c06f3bb8b1e01017436a037b81` |
| identity claim | `cd9b7fd72b474965cfa272374428bd9b4ecfd11a5599adb73c08df90a9203987` |

CAS 重开确认两份 fresh claim 都 exact 绑定上述 runnable、concrete policy 与
`windows-npcap.i226v-2`，分别承担 link/identity atomic scope。AR7C 只允许消费这组
compatible claims；首次 placeholder-policy claims 不得回退使用。

## 参考资料

- [Beckhoff EtherCAT ESC Technology, Section I](https://download.beckhoff.com/download/document/io/ethercat-development-products/ethercat_esc_datasheet_sec1_technology_v2.5.pdf)
- [EtherCAT Technology Group: EtherCAT Technology](https://www.ethercat.org/en/technology.html)
- [首个 Windows/Npcap/MoonECAT 验证目标](ar7-windows-npcap-moonecat-verification-target.md)
- [真实 Backend、验证运行与 Assurance](../architecture/real-backend-and-assurance.md)
