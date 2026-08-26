# E5VB Workbench 实机重验证与浏览器门禁

## 目标与边界

本任务对固定 `windows-npcap.i226v-2` 目标重新执行一次 fresh-permit
MoonECAT `inspect-bus-identity` VerificationRun，将新 bundle、assessment、claim
和 historical AR7C grant 投影到 Workbench，并尝试通过受支持的浏览器控制后端做
现场页面检查。

这是 native live I/O 与真实硬件验证任务：允许打开“以太网 2”、启动
`dumpcap`/`tshark`/独立 verifier、发送 EtherCAT identity 帧并连接已在线从站。
它不扩大为 cyclic PDO、稳定 WKC/DC、timing、multi-slave、reconnect、Linux、
embedded、PROFINET、认证或发布级 key custody 结论。浏览器实例不可用时必须记录
为 browser gate 未闭合，Hurl 或 HTTP smoke 不能替代 visual browser evidence。

## Existing Implementation Survey

- `workbench_server/ar7v/target.mbt` 固定 NPF GUID、LUID、MAC、100 Mbps、
  Npcap DLL、Wireshark 工具和 verifier identity，并把 `NativeNpcapBindingFacts`
  写入 resolved backend binding。
- `lockwire/driver/native/resolved_binding.mbt` 的
  `native_npcap_reobserve_binding` 在 live open 前通过 `GetIfEntry2` 逐项比较
  GUID、LUID、ifIndex、MAC、link 和 speed；任何变化都 fail closed。
- `workbench_server/ar7v_contract/contract.mbt` 与既有 AR7V artifact 同样把
  ifIndex `14` 当成 fixed constant。2026-08-04 本次现场预检确认同一 GUID
  `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`、同一 MAC
  `C8-FF-BF-03-53-AF`、同一 100 Mbps 在线链路现在由 Windows 报告为
  ifIndex `11`。因此现有 runner 会在 backend open/发送帧前因旧 ifIndex fail
  closed。
- `workbench_server/e5v_evidence` 已能从固定 file CAS strict 重开一个
  deployment-owned immutable snapshot；`workbench_server/cmd/main` 只允许启动前
  选择 `none|ar7vf-fixed`，HTTP route 不提供 rerun/sign/admit/override。
- `workbench_server/cmd/ar7c` 已要求 caller 显式提供 exact claim digests，不读取
  latest registry；它可以在同一当前 target binding 上派生 ProductionRun
  admission/grant。
- 受支持的 in-app Browser runtime 已成功加载，但
  `agent.browsers.getDefault()` 返回无可用 browser，按 bootstrap 文档执行一次
  `agent.browsers.list()` 后仍为 `[]`。本任务不改用未受支持的浏览器自动化路径。

## 问题判断

固定目标的稳定身份是 NPF GUID、Windows LUID 和 permanent MAC；ifIndex 是 Windows
运行时枚举值，必须作为每次运行的 fresh environment fact 记录并继续参与本次
resolved binding、permit 和 re-observation，但不能跨重启写死为目标身份。旧 artifact
仍应按其中记录的 `14` 完整重开，新 artifact 则应保留现场观察到的 `11`。

仅把源码常量从 `14` 改成 `11` 会把同一缺陷推迟到下一次 Windows 枚举变化，也会
破坏旧 snapshot 的可读性，因此不接受。

## Abstraction And Interface Proposal

1. 在 `lockwire/driver/native` 增加窄的
   `native_npcap_observe_binding_facts(config, loader)`：Windows C adapter 仅调用
   `GetIfEntry2` 返回 bounded canonical observation，MoonBit 负责解析、校验并附加
   caller-pinned DLL identity。非 Windows/非 native 明确 unavailable。
2. AR7V composition 在构造 resolved binding 前调用该 observation，并继续 exact
   拒绝错误 GUID、LUID、current/permanent MAC、interface type、physical medium、
   connected/up 状态与非 100 Mbps speed。fresh ifIndex 必须为 canonical positive
   integer，但不与历史值比较。
3. 保留现有 `native_npcap_reobserve_binding`：它在环境采样阶段再次逐项比较刚才
   观察的 exact facts，关闭 observation 到 live open 之间的 TOCTOU 窗口。
4. `Ar7vEnvironmentEvidence::parse` 从 artifact 解析 canonical positive ifIndex，
   其余 fixed identity/tool/digest 规则不放宽，因此旧 `14` 与新 `11` artifact 均可
   strict 重开。
5. fresh AR7V 成功后，以输出中的两个 exact claims 运行 AR7C；只有 AR7C 返回
   accepted typed response 才把新的 bundle/assessments/claims/grant 固定为下一份
   Workbench deployment snapshot。
6. 浏览器 gate 与设备 gate 分开回填：设备、CAS graph、HTTP lifecycle 可独立 PASS；
   当前无 browser instance 时 visual browser evidence 保持未证明。

## 验收证据

- Windows 现场 observation 返回同一 GUID/LUID/MAC 与 fresh ifIndex `11`，随后一次
  fresh AR7V run 完成、两个 assessment 均 Passed、两个 atomic signed claims 可从
  CAS 重开。
- AR7C 只消费上述 exact claims，返回 accepted admission 和新的 historical grant。
- Workbench fixed snapshot strict 重开新 graph，typed API/Hurl lifecycle 显示 fresh
  interface fact、capture、trace correlation、assessments、claims 和 grant。
- observation decoder 覆盖 canonical positive index、malformed/non-canonical/identity
  mismatch；AR7V contract 覆盖旧 `14` 与新 `11`，拒绝零值和非 canonical index。
- targeted/all-target test、`moon check`、`moon fmt`、`moon info`、native stub catalog、
  package boundary、Hurl/lifecycle、Markdown link 与 `git diff --check` 完成；审计为
  `PASS` 后才回填 `TASKS.md` 并单独提交。

## 现场执行结果

### Fresh observation 与 fail-closed 迭代

2026-08-04 现场预检确认“以太网 2”当前为 ifIndex `11`、GUID
`{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`、MAC
`C8-FF-BF-03-53-AF`、link Up/100 Mbps。`wpcap.dll`、`Packet.dll`、
`dumpcap.exe`、`tshark.exe` 与部署 verifier 的 SHA-256 均与运行前 pin 一致；
signing seed 只检查存在且恰好 32 bytes，没有读取或输出 seed 内容。

第一次修复后 run `ar7v-12881765000000` 已完成真实 I/O 和 bundle
`b55597ac251528fd069d54082ce62f52a4dd8bfe7d7b3b4da1640a7b9aafb5b0`，
但旧 verifier image 仍按 ifIndex `14` 解析 environment，两个 assessment 都是
`Incomplete` 且没有 claim。该 run 证明 application 对 verifier 合同漂移正确
fail closed；它不进入 Workbench accepted snapshot。

随后独立重建 verifier，部署 image SHA-256 更新为
`88593fee972dff8b890c0e1190511b106544bfe674b2e27ea94f1a2ebdd5503d`。
runner 继续只接受该 exact image，public key 与既有 signing key 不变。

### Accepted VerificationRun 与 ProductionRun gate

第二次 fresh run 结果为：

| 字段 | 现场值 |
|---|---|
| session | `ar7v-12978000000000` |
| bundle | `25924f480b886c319b9136a542d918a5a8a695041ec9959b46af7b0a791d0b61` |
| environment | `e1aeae6399b2d2f5f10b81f5b8ccaf0319d1ce6eae565e7bcfe4bf0247be8d4c`，ifIndex `11` |
| provider result | `dad16054ec83abc061c9d3e220192fe874f6a393a3c0856b5739b76acdf34b47` |
| trace | `26d08265eb23d1a17421038ee07fa431b4886d48a9f7b3005930cd799881adbd`，125 events |
| pcapng | `b5228e8d80185d24a9fae9a483f993a09a7b058700460b69465afc2fbb8b5967`，24 packets |
| mapping | `c3bca6aed6f45db4b405b7bdb7fb552920f87c530bd6d2d2951e5497f3fb4c4f`，36 mapped I/O events、zero loss、all packets consumed |
| link assessment / claim | `58d2677188aa99d6a8eb8c309f753fa978d4e7cea7a5edd2e5f4435e1fe3256b` / `b93a8a9f195fa0c5cbd532ac92916f260605835cf2f643ec93f835a4a82deaaa` |
| identity assessment / claim | `d3949231505127b9afdaa90c03ae2e9e85ee06fb1141c38cf937bc34a216dd42` / `a306058a889c60f1d908de9098a0f69140d319cd058279bf50b36fb132350a3d` |

两个 assessment 均为 Passed。AR7C 只消费上述两个 exact claim，返回 admitted
receipt `20d450bed1354a5ee6ea8155873653cc577bf8fb07e17d56ad6bc3a1e2d397ce`
和 historical grant
`652184ff267fabef58ce49438b317561d2915c902afc9a89842a8575133824cc`；
Workbench projection 只展示 grant，不把该 historical receipt 恢复为 current
Production Admission。

### Workbench 与浏览器 gate

deployment snapshot 已替换为上述 exact graph。端口 `8988` 的 fixed lifecycle
通过 Hurl `4/4`、typed client、deterministic frontend bundle、host composition 与
server/port cleanup；frontend gzip 为 `71270` bytes，SHA-256
`bbdd24b234e321920cbc1b129acb4951fd6866abeab8b7ce52836c6a128aaf95`。

支持的 Browser runtime 加载成功，但没有可用 browser instance，支持流程的最终
inventory 为 `[]`，因此本轮不能提供 DOM、截图、console 或 viewport visual
evidence。该缺口单独保留为 browser-backend blocker；HTTP/Hurl 结果不冒充浏览器
验收。

## 审计与验证

fresh-eyes audit/review 最终为 `PASS`，Critical/High/Medium/Low 均为 0。审计确认：

- 新 observation 只读取 Windows interface row，不打开 Npcap；resolved binding 仍在
  live open 前 exact re-observe，动态 ifIndex 没有削弱 GUID/LUID/permanent MAC、link、
  speed 或 tool identity pin。
- `Ar7vEnvironmentEvidence` 只放宽为 canonical positive ifIndex，旧 `14` 与新 `11`
  都能 strict 重开；零值、负数、前导零和其余身份漂移继续 fail closed。
- deployment 只替换为本次 accepted bundle/assessment/claim/grant graph；historical grant
  不产生 current Production Admission，浏览器不可用也没有被 HTTP smoke 冒充。
- 审计发现 observation decoder 缺少 stable GUID mismatch 的直接负向测试，补齐后
  wasm-gc/native targeted 分别为 `66/66`、`87/87`。

最终 validation：`moon check --target all` PASS（workspace nested 既有 54 warnings、
0 errors）；workspace wasm、wasm-gc、JS、native 分别为 `3064/3064`、`3064/3064`、
`3065/3065`、`3214/3214`；native stub catalog 为 31 modules/49 C files PASS，package
boundary 为 91 packages/222 sources/54 required generated interfaces/0 violations PASS。
fixed lifecycle Hurl `4/4`、typed client、frontend bundle、host composition 与 port cleanup
PASS；`moon info`、format、verifier image digest、Markdown link 和 `git diff --check` 均
完成。

## 2026-08-26 E5VBV Visual Blocker Closure

用户连接受支持Edge extension后，独立E5VBV任务已用fresh default server与同一
`ar7vf-fixed` snapshot补齐desktop/mobile DOM、console、viewport与截图。实际页面strict投影本任务
accepted bundle、2个Passed assessment、2个claim与historical grant；Production Admission继续
`not-observed`，默认EtherCAT surface继续blocked且PDO/SDO/DC/capture均NotObserved。

首轮visual audit发现typed `EtherCatVerifyRun.enabled=false`但DOM button仍可点击；server没有被绕过，
但UI truth不一致。frontend现按typed action同步disabled/`aria-disabled`/blocked reason，并用special
composition正向证明enabled path仍可用。desktop`1232×1274`和mobile`390×844`均无横向溢出或重叠，
console warning/error为0；完整证据、截图hash、audit和validation见
`docs/research/e5vbv-workbench-browser-visual-evidence.md`。该closure只解除visual tooling blocker，不生成
新live evidence，也不扩大E5VB identity claim。
