# AR7M15 SafeOp claim signer eligibility 研究

## 任务边界

本任务只修复 `workbench_server/cmd/ar7v_verifier` 内 independent signer 的 closed-world
verifier identity 判定，并重建 fixed verifier deployment。它不改变 MoonECAT EtherCAT/PDO/WKC
语义、Lockwire transport/capture、RunProfilePlan、permit、NIC binding、assessment status 或 claim
格式，也不打开网卡。AR7M7V 必须在修复提交后重新执行 fresh one-time run；不得把当前失败
graph 离线重签后充当 fresh hardware closure。

## Existing Implementations

- `workbench_server/cmd/ar7v_verifier/main.mbt::ar7v_verifier_assess` 根据
  `bundle.operation_id()` closed-world dispatch：历史 identity operation 使用
  `@contract.ar7v_verifier_id`，SafeOp operation 转入 `ar7m7_verifier_assess_safeop`。
- `ar7m7_verifier_assess_safeop` 在读取 evidence 前要求
  `bundle.verifier_id() == @contract.ar7m7_safeop_verifier_id`，并由同一值生成三份
  link/PDO/WKC assessment。
- `workbench_server/cmd/ar7m7/main.mbt` 从 exact composition 取得
  `verifier_id = composition.verifier_id()`，同一值构造 independent verifier port、claim issuer
  和 VerificationRun request；outer issuer 已要求 request/assessment verifier ID 一致且 status 为
  Passed。
- `ar7v_verifier_sign` 从固定 CAS 重开 `AssuranceAssessmentNode`，校验 canonical digest 和
  Passed status，但 identity 条件仍硬编码为 `@contract.ar7v_verifier_id`，没有包含该 executable
  自己已支持的 SafeOp assess identity。

## Fresh Evidence

2026-08-05 恢复 live 权限后，exact preflight 重新确认“以太网 2” Up/100 Mbps、MAC
`c8:ff:bf:03:53:af`、GUID `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`，fixed verifier
SHA-256 为 `9f85a8b11a26ddeaddf7436b60a888cbffd2b963e71189ddcf99894a34fd2afd`。
fresh session `ar7m7-135070578000000` 以 terminal completed 提交 bundle
`6b1fbaafb9e170303fc0c5ec05bada481cf8fdcfa9a9592b81f43d57ed3ea4c0` 及四份 evidence：

| Kind | Digest | Octets |
| --- | --- | ---: |
| environment | `94c8c9c922545b1a4ee6e06d756c255dfda2bbcb62349bdd4111f7c136c6e329` | 1347 |
| MoonECAT result | `7cb6fb54e1815f83a7c47e8c99ee83d32b3085589191198ba3a3b21090504fa5` | 128201 |
| Lockwire trace | `000c7b1add7b4d65b84d4e50a9d7c50d27ca7eeed4defd4cad1f94562f0d812c` | 7301799 |
| pcapng | `ce7b9f5c31b354bab293da79942807cb94d84acd9814dc3211be9b6c777aad16` | 400392 |

Independent verifier 已给出三个 Passed assessment：

- link `92e4db089a5b79e0a1b5e687c0fba5f177c8e1e96cc7597ad9e02e4cc17b04fb`，4146 packets；
- PDO `187b22c619238f7bea815aa559025a46fefa3ad313bf8f47b21fd519fa8b8799`，1000/1000 payload match；
- WKC `e4157f18f90b3c60d6bf2b71e9b5d5f6966ec25702aa761fbcdea41bb1cf63c3`，1000/1000 WKC match。

application 随后调用 signer 时返回
`VerifierRejected("assessment is not claim eligible")`，因此原子 claim set 未形成。对已持久化
link assessment 的无 NIC 最小复现为：

```powershell
Write-Output "92e4db089a5b79e0a1b5e687c0fba5f177c8e1e96cc7597ad9e02e4cc17b04fb" |
  & _build\ar7v\isochronon-ar7v-verifier.exe sign
```

CAS inspection 使用同一 canonical decoder 确认该 node kind/digest/status 均正确，verifier ID 为
`moonecat.safeop.verifier.v1`。这与 `@contract.ar7m7_safeop_verifier_id` 相同，却与 signer 唯一
接受的历史值 `verifier.moonecat.windows-npcap.v1` 不同，故根因已确定在 sign eligibility，
不是设备、PDO/WKC、pcap/tshark、CAS 或签名密钥。

## Abstraction And Interface Proposal

在 executable package 内增加 private、无分配的 exact predicate，列出同一 independent verifier
支持的两个 verifier identity：

```text
ar7v_verifier_id
ar7m7_safeop_verifier_id
```

signer 仍必须同时满足 canonical digest exact、`Passed` status 和上述 closed-world identity。
未知值不得 fallback、prefix-match 或从 assessment 自声明动态扩展。增加 white-box regression 覆盖
历史 identity、SafeOp identity 和 unknown identity；不增加 public API，也不改变 wire/CAS schema。

## 验证计划

- 先以保持旧行为的 private predicate 加回归，证明 SafeOp case 为 red；再扩展 exact allowlist。
- `moon test workbench_server/cmd/ar7v_verifier --target native`，以及 contract/deployment/ar7v 定向测试。
- `moon check --target all`、四目标 workspace tests、`moon fmt`、`moon info`、public `.mbti` diff。
- 重建 fixed verifier，更新 deployment SHA pin，校验 source image/fixed image/pin 三者一致。
- fresh-eyes audit 必须确认 unknown/non-Passed/digest/CAS identity 仍 fail closed；本任务不访问 NIC。

## Implementation

- 新增 private `ar7v_claim_signer_accepts_verifier_id`，只 exact 接受
  `@contract.ar7v_verifier_id` 与 `@contract.ar7m7_safeop_verifier_id`。
- 新增 private `ar7v_claim_signer_accepts_assessment`，以 AND 关系保留 canonical digest exact、
  `Passed` status 和 closed-world verifier identity 三个必要条件；`load_node` 的
  `AssuranceAssessmentNode` kind 与 artifact identity 校验仍先执行。
- white-box regression 首先在旧单 identity 行为上对 SafeOp case 变红，随后覆盖两个允许 identity、
  错误 digest、Failed/Incomplete/Untrusted 以及 unknown identity。
- release verifier 重建并部署到 fixed path，source image、fixed image、deployment pin 均为
  `21c0cdc667f940bc4f74117c60764c73815a6096ce1a8bc60ca1972d48d45467`。

## Audit / Review

fresh-eyes audit/review `PASS`，Critical/High/Medium/Low 均为 0。审查确认 allowlist 不从
assessment 动态扩展、不做 prefix/fallback；outer issuer 仍要求 request/assessment verifier ID
一致并本地验证签名，signer 仍从 fixed CAS canonical reopen。generated verifier C 对
`WindowsNpcap`、`pcap_open_live`、`SafeOpPdoOperation`、`run_safeop_pdo` 禁止符号扫描均为 0；
没有协议字段、live provider operation、public API 或 schema 变化。旧 graph 未重签，本任务未访问 NIC。

## Validation

- deterministic red：SafeOp identity 在旧 predicate 上 `0/1`；修复后 verifier native `1/1`。
- contract/deployment/ar7v/package-boundary 四目标分别 `6/6`、`3/3`、`3/3`、`23/23`。
- `moon check --target all`：59 个既有 warnings、0 errors。
- `moon test --target all`：wasm/wasm-gc `3134/3134`、JS `3135/3135`、native `3298/3298`。
- native release build、targeted `moon fmt`、`moon info`、public `.mbti` 无 diff、source/fixed/pin
  hash exact、generated-C forbidden-symbol scan、`git diff --check`：PASS。
- Hurl/lifecycle：N/A；没有 HTTP/server/frontend route 变化。

## Sources

- `workbench_server/cmd/ar7v_verifier/main.mbt`, accessed 2026-08-05：assess dispatch 与 sign eligibility。
- `workbench_server/cmd/ar7m7/main.mbt`, accessed 2026-08-05：exact composition verifier ID 进入 verifier/issuer/request。
- `workbench_server/ar7v/independent_ports.mbt`, accessed 2026-08-05：outer verifier/issuer ID 与 Passed gate。
- `workbench_server/ar7v_contract/contract.mbt`, accessed 2026-08-05：两个 fixed verifier identity。
- fixed CAS session `ar7m7-135070578000000`, observed 2026-08-05：fresh live graph 与 deterministic sign failure。
