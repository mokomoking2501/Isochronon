# AR7M13 Register-aware Verifier Deployment

## 现场证据与所有权

AR7M12 后的 fresh session `ar7m7-119502812000000` 已完成 provider operation 与 pcapng
capture，但旧 independent verifier 在 packet 74 报
`tshark EtherCAT projection mismatch at packet 74`。raw FPWR 的 128-byte SyncManager payload
被 Wireshark 4.6.3 register-specific dissector 消费前 19 bytes，generic `ecat.data` 只保留
109-byte exact suffix。

该语义属于 MoonECAT external evidence decoder。nested `ECAT-P1-011` / commit `1bb5d58`
已保持 LRD 完整 exact，并只允许非 LRD 的空投影或 raw-data exact suffix；root 不复制
EtherCAT command/register/data 规则。

## 实现边界

- 从当前 workspace source 重建 `workbench_server/cmd/ar7v_verifier` native executable，复制到
  fixed deployment path，并更新 deployment-owned SHA-256。
- runner 仍只接受 fixed path/version/hash；verifier 仍经 MoonECAT owner verification seam 校验。
- 不改变 runnable、capture、permit、provider operation、public API 或 claim policy。
- 本代码任务不打开 NIC；部署后的真实效果由 fresh AR7M7V run 验收。

## 实现

- `moon build workbench_server\\cmd\\ar7v_verifier --target native` 从包含 nested commit
  `1bb5d58` 的 workspace source 生成 verifier。
- source executable 与 fixed deployment image 的 SHA-256 均为
  `d5c534583ae0130fe074cb1ded86ca1b0a4ad3a3ed9e8e18eeb8a0940148996f`；
  `workbench_server/ar7v_deployment` 固定同一 digest。
- 没有修改 runnable/capture/permit/provider operation/policy；没有新增或改变 public API。

## Audit / Review

fresh-eyes audit/review `PASS`，Critical/High/Medium/Low 均为 0。root diff 只包含 verifier
deployment identity 与本任务记录，EtherCAT projection 语义仍由 MoonECAT verification seam
拥有。generated verifier C 对 `WindowsNpcap`、`pcap_open_live`、`SafeOpPdoOperation`、
`run_safeop_pdo` 等 live/provider-operation 禁止符号扫描为 0；独立 verifier 不能发起现场操作。

## Validation

- verifier native build：PASS；source/fixed image/deployment SHA-256 exact。
- `moon test workbench_server\\ar7v_deployment --target all`：四目标 `3/3`。
- `moon test lockwire\\test\\package_boundary --target all`：四目标 `23/23`。
- `moon check --target all`：59 个既有 warnings、0 errors。
- `moon test --target all`：wasm/wasm-gc `3133/3133`、JS `3134/3134`、native
  `3296/3296`。
- `moon fmt`、`moon info`、public `.mbti`、generated-C forbidden-symbol scan、
  `git diff --check`：PASS；无 public API diff。
- Hurl/lifecycle：N/A；未改变 HTTP/server/frontend route，代码任务未打开 NIC。
