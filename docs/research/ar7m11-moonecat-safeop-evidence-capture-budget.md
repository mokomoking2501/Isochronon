# AR7M11 MoonECAT SafeOp Evidence / Capture Budget

## 现场触发证据

AR7M10 消除 trace O(n²) 热路径后，fresh session `ar7m7-116998328000000` 在约
15.5 s 内完成 1088 次 setup TX 和 983 个 WKC=1 cyclic response，随后因 MoonECAT
provider evidence sink 达到 8192 events 而 fail closed。此时 committed trace 已约
20712 events，包含 2071 个 `TxAcceptedByBackend`、4142 个 `RxWithFrame`；现有
16384 trace events、4096 frames/packets 与 8192 pcapng blocks 也不足以容纳完整 1000-cycle
run。

setup transaction 固定产生 submitted/own-echo/accepted 三项 provider evidence；cyclic
transaction 固定产生 phase-start/submitted/own-echo/accepted/cycle-observed 五项。按当前
1088 setup 加 1000 cycle，完整 provider evidence 约为 8264 项，因此选择 12288 保留仍有界
余量。当前 trace 比例说明 32768 events 足够；Npcap 同时观察 own TX 与 slave response，选择
8192 packets，并给 SHB/IDB/ISB 与未来合法 metadata 保留 16384 blocks。

## 边界裁决

- root exact SafeOp composition 通过 MoonECAT stack-owned
  `SafeOpPdoPolicy::verification_with_evidence_events(12288)` 选择资源容量；root 不复制或解释
  PDO、SDO、WKC、状态机、mapping 字段。
- exact SafeOp `RunBudget` 固定为 32768 trace events、8192 frames、2048 frame octets、30 s；
  cycle=1000、period=4 ms、transaction timeout=2 ms 均不改变。
- Lockwire `PcapngCapturePolicy::verification_target` 固定为 8192 packets、16384 blocks、
  16 MiB、30 s、full snaplen 与 zero-drop/full-consumption；packet/block 上限属于 transport
  evidence 容量，不携带 EtherCAT 语义。
- CLI 和独立 verifier 在任何 NIC/capture/provider side effect 前对 exact SafeOp budget 与
  capture policy 双重校验。全部选择只允许在运行前发生；MoonECAT policy 与 RunProfilePlan
  进入各自 canonical digest，capture caps 则由 fixed dumpcap argv 和被环境证据钉住的
  independent verifier executable digest 共同固定。
- 本任务只修改并验证静态 composition/capture/verifier deployment，不打开 NIC；fresh
  hardware evidence 继续由 AR7M7V 验收。

## 实现

- `ar7v_contract` 集中公开 exact SafeOp 的 32768 trace、8192 frame、12288 provider
  evidence 三个容量；composition、CLI 和 verifier 不再各自散落魔数。
- exact VT EX CA20 asset 通过 MoonECAT typed factory 选择 12288 evidence events；policy
  digest 随之改变，但 cycles/timing/WKC/mapping/logical base 保持 stack-owned fixed。
- `RunBudget` 固定选择 32768/8192，CLI 在 capture plan、persistence 和 NIC side effect 前
  exact 校验 trace/frame/evidence/capture/deadline/permit；independent verifier 在 assessment
  前再次执行同一组 exact 校验。
- Lockwire pcapng policy 固定为 8192 packets/16384 blocks；dumpcap argv 自动生成
  `packets:8192`，parser error 从 policy 动态生成，不再硬编码 4096。30 s、16 MiB、full
  snaplen、zero-drop 和 full-consumption 语义均保持。
- asset bundle/provider manifest/composition digest 分别更新为
  `09be4881f4fe685fbcf0a7a3f02d17fbd79fa37b7bdd2c48428cf44353c2815a`、
  `0f7aa498337a62a48cd242dffc417221311fb95c869d2b8c500f0c89a645877f`、
  `5cb616e0a07137385690b9d277342e0ef332fc6bcedfc2f78d7c0124c19d31e8`。
  independent verifier 已重建并部署到 fixed path，SHA-256 为
  `606f5f6e616ac48fd89b242bff2bce1a884fdf2f8fd237f69b3f9ffdd0f5cffd`。

## Audit / Review

fresh-eyes audit `PASS`，Critical/High/Medium/Low 均为 0。确认 root 只选择 MoonECAT
factory 的 resource capacity，没有获得 PDO/SDO/WKC/state machine 构造权；Lockwire 变更
只涉及协议无关的 packet/block transport evidence bounds；所有上限运行前冻结且仍 fail
closed；duration/bytes/frame octets/cycle/transaction/WKC/mapping、capture zero-drop、
truncation 和 full-consumption gate 均未弱化。public constants 是 exact AR7M7 composition
contract，不是通用 project 或 Lockwire 协议字段。未打开 NIC、启动 dumpcap、连接设备或
生成 live assessment/claim。

## Validation

- `moon check --target all`：59 个既有 warnings，0 errors。
- `moon test --target all`：wasm/wasm-gc `3131/3131`、JS `3132/3132`、native
  `3294/3294`。
- pcapng/contract/composition/deployment/ar7v 四目标分别 `25/25`、`6/6`、`17/17`、
  `3/3`、`3/3`；package boundary 四目标 `23/23`。
- native-only `cmd/ar7m7`、`cmd/ar7v_verifier` build/test entry 均 PASS（各 0 test）；fixed
  verifier 文件 SHA-256 与 deployment pin exact 一致。
- targeted `moon fmt`、`moon info`/public `.mbti`、`git diff --check` PASS。
- Hurl/lifecycle 不适用：未改变 HTTP/server/frontend route。
