# AR7 Windows/Npcap/MoonECAT 验证目标设计

## 范围

- 任务：固定首个真实验证目标的 stack-owned profile、identity operation、capture policy、环境 identity 和证据边界。
- Owner：EtherCAT/ESI/SII/device identity 只由 `MoonECAT` 及其 `isochronon_provider`/assurance package 拥有；本文是具体 integration 研究，不是 Isochronon/Lockwire 通用领域模型。
- 非目标：本记录的设计阶段不授权打开 NIC，不连接从站，不启动 dumpcap/tshark，
  不读取 live SII，也不产生 claim；实际执行与证据由后续独立
  [AR7V 实机记录](ar7v-windows-moonecat-device-evidence.md) 承担。

## 目标环境

首个 AR7V target 固定为 Windows + Npcap + MoonECAT，一张专用 NIC 直连一个已知、固定顺序的 EtherCAT topology。以下只是 2026-08-01 read-only intake，不替代运行前重新观察：

| Fact | Intake value |
| --- | --- |
| display name | `以太网 2`，仅展示用途 |
| adapter | Intel I226-V #2 |
| NPF/adapter GUID | `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}` |
| permanent MAC | `C8-FF-BF-03-53-AF` |
| ifIndex | `9`（intake 快照；运行前重观察值为 `14`，因此 index 不能作为单独 identity） |
| driver | `e2fn.sys` 2.1.5.7，2025-09-03 |
| observed status/speed | up / 100 Mbps |
| Npcap intake version | 1.10.6 |
| dumpcap/tshark intake version | 4.6.3 |

2026-08-01 只读计算的 composition tool candidates：

| Tool | Fixed candidate path | Version | SHA-256 |
| --- | --- | --- | --- |
| wpcap | `C:\Windows\System32\Npcap\wpcap.dll` | 1.10.6 | `CC843F391BDA19188E900F66AAA409E3A1A89F50070D0DA58D81C571E1CB3678` |
| Packet | `C:\Windows\System32\Npcap\Packet.dll` | 1.87 | `6A4B87288BF5BC35DE2C0831F1833686D4A6A1DE9B6E71B3D22E1F856870EBCB` |
| dumpcap | `C:\Program Files\Wireshark\dumpcap.exe` | 4.6.3 | `1E5ADDF93478D0009D15C30C0603CF25CEC507D07211F69907E00B54B202ECC5` |
| tshark | `C:\Program Files\Wireshark\tshark.exe` | 4.6.3 | `C578828B63B0C37D9BF56D59351FFF86B00AA61D8D54170CA881138F25AC8703` |

composition 必须固定实际使用的 Npcap DLL、dumpcap、tshark absolute path 和完整 SHA-256。版本字符串或本表不能代替运行时 loaded-module/tool digest；loader/verifier 必须重读实际路径和内容。live run 还必须重新采样 GUID/LUID、current/permanent MAC、link state、speed、duplex 和 tool identity。首次 claim pin 100 Mbps environment，但不产生 timing claim。

## 首个 DeviceProfile

用户提供的 ESI：

`C:\Users\afate\Downloads\蓝海华腾EtherCAT上位机监控软件\ESI\VT_EX_CA20_20250705.xml`

| Fact | Declared value |
| --- | --- |
| SHA-256 | `B43DB4729C60F4DE54B4C769D4D0E308B0884FAE66D85BF45ECCAE4A3A417FC2` |
| vendor ID | `0x00556666` |
| product code | `0x00009D08` |
| revision | `0x78B41FA4` |
| type/name | `EX_CA20` |

ESI 是 declared profile，不是 live identity、unit serial 或 vendor-authenticated evidence。文件不能由 ProjectDocument 以任意路径执行/加载；AR7M1 必须先导入 closed-world asset closure。

## Profile 与工程绑定

MoonECAT 建立 `DeviceProfileCatalog`，支持多个 slave model/revision。ESI converter 提升为 reusable typed library；CLI 只是薄适配器。导入固定为 candidate -> preview -> activate，runtime 只消费 activated canonical JSON/typed profile：

- 不扫描目录；
- 不读取 project 任意路径；
- 不按名称 fallback；
- 不自动选择 highest revision；
- `EsiJsonDevice.serial` 使用 `UInt?`。

两个模型必须分离：

- `DeviceProfile`：可复用 vendor/product/revision 声明；
- `ProviderDeviceInstanceBinding`：provider-neutral `DeviceNode`/`ProtocolRoleBinding` 加 exact profile pin、physical placement 和 typed MoonECAT config。

`ProjectDocument` 不保存 EtherCAT 字段。`ProjectRevisionRecord` 只固定本 revision 实际选择的 typed asset closure/digest。额外未选的合法 profile 不影响 activation、resolution 或 digest。

## inspect-bus-identity

首个 operation 命名为 `inspect-bus-identity`，替代历史 `count_slaves`。它是一次 bounded commissioning/verification action，不是 `RunProfilePlan` runner，也不是 cyclic exchange。

operation 只执行有界 identity metadata 读取：

- 同时只允许一个 outstanding transaction；
- 使用调用者传入的 single absolute deadline；
- retry/poll/backoff policy 显式进入 operation policy 和 trace；
- 禁止隐藏 whole-action retry 或重置 deadline；
- 不读取完整 EEPROM、PDO、mailbox 或 DC 配置。

typed result 保存 ordered physical position、observed vendor/product/revision/serial、selected profile match、raw identity digest 和完整 topology verdict。expected topology 必须完整有序匹配；extra、missing 或 reordered device 都失败。

profile serial 为 `None` 时可以接受任意 observed serial，但 artifact 必须保留实际 serial。claim identity strength 区分：

- `UnitIdentity`：profile 和 observed unit serial 精确固定；
- `ModelAndTopology`：profile 未声明 unit serial，只证明 exact model/revision/ordered topology。

generic receipt 只携带 status、provider result schema pin、result artifact ref、trace/effect refs，不把 EtherCAT identity 写成 string facts。

## Ethernet frame context 与 local TX echo

MoonECAT production frame construction 必须从 `ResolvedBackendBinding` 注入重新观察到的 current MAC；删除 fixed source MAC `02:00:00:00:00:01`，首个 target 也不允许 source-MAC override。

`LinkSessionNic` 必须保持 caller absolute deadline。MoonECAT integration 在同一 deadline 内识别 exact own-TX local echo，并记录 `ignored-local-tx-echo` relation；Lockwire 仍记录所有 frame，不含 EtherCAT-specific filtering。

## Operation capture policy

首个 capture policy 由 MoonECAT provider asset 拥有，并经 digest 固定；BPF 文本不进入 ProjectDocument 或通用 Lockwire config。固定边界：

- one interface；
- EtherCAT BPF；
- full snaplen；
- 最长 10 seconds；
- 最多 4096 packets；
- 最多 16 MiB；
- 第一版拒绝 VLAN EtherCAT。

runtime 与 dumpcap child 使用同一个 Windows named-mutex cooperative interface lease；这不是物理 NIC 独占。任何外部 EtherCAT traffic contamination 都使 assessment Failed/Incomplete。

MoonECAT raw decoder 是 provider normative decoder；fixed-field bounded tshark 是独立交叉 oracle。二者不一致时拒绝 claim。一个 capture packet 可以同时支持 TxAccepted 的外部关联和 `ignored-local-tx-echo` relation，但所有 packet/I/O event 必须被唯一、无歧义地消费。

## Claim scope 与 blocker

首批 atomic scope：

- `lockwire.windows-npcap.link-io`；
- `moonecat.inspect-bus-identity`。

这两个 scope 必须由同一次 live operation 的同一 frozen bundle 分别 assessment/claim；run request 在 permit 消费和打开 NIC 前固定 exact scope set。不得拆成两个会重复触碰链路的 live run，也不得合成一个跨 owner 的 global scope。

identity claim 不能授权 cyclic exchange。ESI/profile、provider self-report、Npcap registration、offline simulation/replay/fault/native-contract 都不能单独产生 accepted claim。

AR7V 的执行前 blocker 为同时具备：

- 从站实际物理连接；
- exact ordered topology；
- runtime 重新观察的 interface/environment；
- fixed dumpcap/tshark/verifier identities；
- independent verifier signing environment；
- fresh exact one-time `RunPermit`；
- 明确现场 run window。

本记录本身没有授予上述任何条件。2026-08-03/04 的 concrete run 已逐项满足并
产生 exact artifact graph、两个 Passed assessment 和两个 atomic signed claims；详见
[AR7V 实机证据](ar7v-windows-moonecat-device-evidence.md)。该结果只解除此 fixed
Windows/Npcap/单从站 identity target 的 blocker，不外推到多从站、cyclic、timing、
zero-copy、embedded、PROFINET 或认证 evidence。
