# AR7M12 dumpcap Finalize Grace

## 现场证据与根因

AR7M11 后的 fresh session `ar7m7-118884203000000` 已生成 MoonECAT SafeOp result
`7a4bdea887e878a613f8652b428d40605bd023192f517e19def84d0bacb6abf1`（128201 bytes）
和 Lockwire trace `6f647c045f6bbadf577e7a8dfb9ac85f7b0243a9472d55128cd6515488381093`
（7414898 bytes），说明 provider 已越过原 evidence/trace/frame bound。最终失败发生在
`CaptureFinalizeStage`：`dumpcap did not exit with complete bounded stdout/stderr: no-stderr`。

当前 `DumpcapVerificationCapturePort` 把同一个 request deadline 同时用于：

1. provider/capture ready 的 30 s operation deadline；
2. dumpcap `-a duration:30` 自动停止；
3. native child process 强制 terminate deadline；
4. exit 后 stdout/stderr EOF drain deadline。

在 Windows 的 30 s 边界，dumpcap 尚未被 `GetExitCodeProcess` 观察为 exited 时，native wait
先按同一 deadline terminate 并返回 `timed_out=true`。随后 pipe 可以闭合，但第一次和最终
exit fact 不一致，capture 正确 fail closed。这是 autostop 与 process-finalize 共用瞬时边界的
竞态，不是 PDO/WKC/device 失败，也不能通过忽略 stderr EOF 或接受 timed-out exit 修复。

## 边界裁决

- capture/provider request deadline 和 dumpcap argv 继续固定 30 s；capture ready 继续受该
  deadline 约束。
- process spawn/wait/pipe drain 使用 `request.deadline + 5 s` 的 fixed finalize grace；grace
  只允许自动停止后的 exit/EOF/ISB 收尾，不延长 provider operation 或采集窗口。
- 加法 overflow 必须在 spawn 前 fail closed；grace 不可由工程、用户或运行中配置。
- final exit code 必须为 0、`timed_out=false`、stdout/stderr EOF 均 complete；pcap parser、
  ISB zero-drop、no truncation 和 full-consumption gate 全部保持。
- 本代码任务不打开 NIC；修复后的现场效果由下一次 fresh AR7M7V run 验收。

## 实现

- `DumpcapCaptureState` 分离 `capture_deadline` 与 `process_deadline`。start 在 spawn 前以
  overflow-safe 加法计算后者；dumpcap `HostProcessRequest` 使用 35 s process deadline。
- `await_ready` 仍校验并使用原 30 s capture/request deadline；ready 前退出或到期仍 terminate
  并 fail closed。
- provider terminal 后的 `finish`/`drain_after_exit` 使用 35 s process deadline，等待
  dumpcap 依其 `duration:30` 正常退出并观察双 pipe EOF；原 first/final exit 一致性、code 0、
  `timed_out=false`、parser finish 均未删除。
- fake `HostProcessPort` 记录 spawn/wait deadlines，证明 finalize 全部使用 exact +5 s；新增
  Int64 overflow rejection。independent verifier 重建并部署，fixed SHA-256 为
  `0c136358b725f7c56d3cdb2a1a72ef0428f902ba7c7ba16d4c873efd1155e22a`。

## Audit / Review

fresh-eyes audit `PASS`，Critical/High/Medium/Low 均为 0。确认 grace 既不改变 capture argv
的 30 s，也不进入/延长 provider operation；capture ready 使用原 deadline；只有 transport
child exit/EOF/ISB drain 使用 fixed、不可配置的 5 s。deadline overflow 在 spawn 前拒绝，
timed-out/nonzero/mismatched exit、任一 stream 未闭合、parser/ISB/drop/truncation/consumption
失败仍全部 fail closed。没有引入 EtherCAT/PDO/WKC 语义、运行中开关或 live claim。

## Validation

- `moon check --target all`：59 个既有 warnings，0 errors。
- `moon test --target all`：wasm/wasm-gc `3132/3132`、JS `3133/3133`、native
  `3295/3295`。
- `isoproject/verification_run` 四目标 `25/25`；`ar7v_deployment` 四目标 `3/3`；package
  boundary 四目标 `23/23`。
- targeted `moon fmt`、`moon info`（无 public `.mbti` 变更）、fixed verifier SHA-256、
  `git diff --check` PASS。
- Hurl/lifecycle 不适用：未改变 HTTP/server/frontend route；本代码任务未再次打开 NIC。
