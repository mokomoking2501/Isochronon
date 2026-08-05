# AR7M14 Logical-address Verifier Deployment

## 触发与所有权

AR7M7V session `ar7m7-120693031000000` 已完成 provider/capture，但 independent verifier
在 zero-based packet 2178（pcap frame 2179）拒绝 LRD：Wireshark 4.6.3 输出完整 21-byte
PDO data，却不为 logical-address datagram 输出 `ecat.adp/ecat.ado`。

nested `ECAT-P1-012` / commit `bc974b6` 已在 MoonECAT owner verification seam 固定：
LRD/LWR/LRW 要求完整 data exact 和两地址投影 exact empty；其他 command 继续地址 exact，
register residual suffix 规则不泄漏到 logical commands。root 不复制协议分支。

## 实现边界

- 重建 native independent verifier，复制到 fixed deployment path，并更新 deployment SHA-256。
- runner 的 fixed path/version/hash、runnable/capture/permit/policy/provider operation 均不改变。
- generated verifier 继续禁止 live/Npcap/provider-operation symbols；没有 public API 变化。
- 本代码任务不打开 NIC；fresh AR7M7V run 单独验收现场效果。

## 实现

- 从包含 nested commit `bc974b6` 的 workspace source 重建 native independent verifier。
- source executable、fixed deployment image 与 deployment pin 的 SHA-256 均为
  `9f85a8b11a26ddeaddf7436b60a888cbffd2b963e71189ddcf99894a34fd2afd`。
- root diff 不包含 EtherCAT command/address/data 规则，也没有 runnable/capture/permit/policy
  或 public API 变化。

## Audit / Review

fresh-eyes audit/review `PASS`，Critical/High/Medium/Low 均为 0。generated verifier C 对
`WindowsNpcap`、`pcap_open_live`、`SafeOpPdoOperation`、`run_safeop_pdo` 等
live/provider-operation 禁止符号扫描为 0；独立 verifier 只能消费 frozen evidence。

## Validation

- verifier native build：PASS；source/fixed image/deployment SHA-256 exact。
- `moon test workbench_server\\ar7v_deployment --target all`：四目标 `3/3`。
- `moon test lockwire\\test\\package_boundary --target all`：四目标 `23/23`。
- `moon check --target all`：59 个既有 warnings、0 errors。
- `moon test --target all`：wasm/wasm-gc `3134/3134`、JS `3135/3135`、native
  `3297/3297`。
- `moon fmt`、`moon info`、public `.mbti`、generated-C forbidden-symbol scan、
  `git diff --check`：PASS；无 public API diff。
- Hurl/lifecycle：N/A；未改变 HTTP/server/frontend route，代码任务未打开 NIC。
