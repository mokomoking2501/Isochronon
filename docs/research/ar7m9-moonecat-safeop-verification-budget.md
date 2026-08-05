# AR7M9 MoonECAT SafeOp Verification Budget

## 现场证据

修复 startup mailbox drain 后，AR7M7V session `ar7m7-114279078000000` 不再发生
frame-context 错误。committed trace 已走完 PDO Configuration、PDO Assignment 与 activated
ESI `0x1600/0x1a00` 全部 16 个 entry 的 online readback，并在约 2250 个 trace event 后开始
process mapping；此时触达原 15 s provider absolute deadline，主错误为 `RecvTimeout`，cleanup
因同一 deadline 已耗尽而无法发送。

这证明原 10 s capture budget 和 15 s request deadline 是 preserve-device-mapping 纵切留下的
预算，不能覆盖 bounded 分段 SDO 下载、exact readback、process mapping、状态推进、固定
1000×4 ms LRD cycle 和 PreOp cleanup。

## 裁决

1. Lockwire fixed verification capture 上限由 10 s 提升为 30 s；4096 packets、16 MiB、
   full snaplen、zero-drop 和 full-consumption 约束不变。
2. exact SafeOp `RunBudget.max_duration_ns` 与 `VerificationRunRequest.deadline_ns` 统一固定
   30 s，permit TTL 固定 35 s。共享常量由 `ar7v_contract` 持有，composition/CLI 不各自手写。
3. 2 ms 单事务 timeout、1000 cycles、4 ms period、16384 trace events、4096 frames 和
   2048 frame octets 不变。预算扩展不是 timing claim，也不改变 EtherCAT 状态机/PDO/SDO。
4. CLI 在 capture/NIC side effect 前验证 resolved run budget 与 shared deadline、capture cap
   的关系；不允许只扩大 runner deadline 而遗漏 pcap parser/verifier cap。
5. verifier 必须从同一提交重建并重新固定 SHA-256；旧 verifier image 不可验证新 runnable。

## 验收

本任务只完成 code/test/audit/deployment pin，不运行设备。随后 AR7M7V 使用 fresh permit 和
fresh evidence graph 重跑固定“以太网 2”/VT EX CA20；只有新 bundle 可证明下载、readback、
SafeOp cycle、WKC、capture 和 claim。

## 实现结果

- Lockwire capture duration 上限已固定为 30 s；4096 packets、16 MiB、full snaplen、
  zero-drop 与 full-consumption 约束未改变。
- `ar7v_contract` 公开共享的 30 s run deadline 与 35 s permit TTL；SafeOp composition、CLI
  request 和 verifier 均消费这些固定约束。CLI 在构造 capture port、打开 CAS、创建 permit
  或进入 NIC side effect 前拒绝 budget/capture/permit 不一致。
- runnable composition digest 为
  `a367de66891115e2673987e4e43ae40e765a5152d49802a468dee9b959c4fb88`；同一提交重建的
  fixed verifier SHA-256 为
  `2565aa7475f557d3b25f7b69372e25ed27a5067f824ad7422d57826c293fc335`。

## Audit 与验证

fresh-eyes audit/review 为 `PASS`，Critical/High/Medium/Low 均为 0。审查确认 duration、
packet、byte、event、transaction、frame 与 cycle 上界仍闭合；预算关系在 side effect 前
fail closed；30 s 进入 runnable provenance；历史 identity capture 仅共享更大的 fixed parser
cap，仍由其独立 15 s request/20 s permit 保持有界；root 与 Lockwire 未新增 PDO/SDO 语义。

验证结果：

- `moon check --target all`：`PASS`，59 个既有 warning、0 error；
- `moon test --target all`：wasm/wasm-gc `3130/3130`、JS `3131/3131`、native
  `3293/3293`；
- `lockwire/capture/pcapng`、`workbench_server/ar7v_contract`、
  `workbench_server/composition`、`workbench_server/ar7v_deployment`、
  `workbench_server/ar7v` 四目标分别 `25/25`、`6/6`、`17/17`、`3/3`、`3/3`；
- `lockwire/test/package_boundary` 四目标各 `23/23`；
- targeted `moon fmt`、`moon info`、public `.mbti`、fixed verifier file digest 与
  `git diff --check` 均为 `PASS`。

Hurl/lifecycle 不适用：未改变 HTTP/server/frontend route。本任务未打开 NIC、连接设备或
声称 live success；现场闭环仍由 AR7M7V 独立验收。
