# AR7B3 VerificationRunApplication 研究

## Existing Implementation Survey

- `isoproject/activation` 已有 exact `RunPermit`、closed `OperationEffect`、一次性 consume 与 `ConsumedRunPermit`，但当前 `SelectedCommissioningAction::execute` 在 provider wrapper 内部消费 permit；provider 抛错后，caller 无法取得 consumed receipt，无法可靠区分“消费前拒绝”和“消费后失败”。
- `isoproject/storage` 已有三个 persistent domain port、non-terminal `RunJournalEntry`、terminal journal + run artifact 原子提交、CAS evidence/assessment/claim graph和 file-backed transaction；它没有第四个 application store，也不拥有 live lifecycle。
- `lockwire/capture/pcapng` 已有 bounded capture parser、exact dumpcap/tshark identity/argv 和无 shell `HostProcessPort` contract；任务开始时没有 composition-owned native process adapter。
- `MoonECAT/isochronon_provider` 已有 typed `inspect_bus_identity`、provider-owned capture filter、canonical result artifact和独立 assurance decoder；port 明确要求 application 先打开 Lockwire session，provider 不拥有 permit、capture、storage 或 claim signing。
- `workbench_server/application` 只编排 deterministic runner session；它没有 run purpose、capture、permit、assessment/claim stages，不能改名复用为 live verification truth。

## Abstraction And Interface Proposal

- 在 `isoproject/verification_run` 新建 protocol-neutral `VerificationRunApplication`。request 固定 session/runnable/operation/backend/binding/config/target/effects/permit 和 absolute application deadline；所有 text/digest/collection defensive copy、bounded、canonical。
- application 自己执行 exact permit admission。permit 消费前的 mismatch/expired/duplicate 只产生 `AuthorizationAudit`，不构造 run bundle；一旦 consumed receipt 存在，后续 capture/environment/backend/provider/terminal/cleanup/persistence/verifier 前失败都进入唯一 `Incomplete` terminal bundle 路径。
- ports 按责任拆为 admission/lease、capture、environment、operation、persistence、verifier 和 optional claim issuer。它们只接受 typed request/receipt，不接受 shell command、arbitrary path、provider CLI 文本或 caller 自报 live success。
- 固定顺序为 `admit -> capture-start -> environment -> capture-ready -> backend-open -> provider-operation -> backend-terminal/close -> capture-finalize -> bundle-commit -> verifier -> assessment-append -> optional claim-append`；cleanup 总是逆序、幂等，cleanup error 也使 terminal 为 Incomplete。
- bundle 是 application-owned frozen canonical artifact，引用 provider result、Lockwire trace、pcapng/environment/tool facts；assessment/claim 只能在 bundle commit 后 append，不得回写 bundle。
- CLI 和 Workbench 只调用同一 application method与 bounded read projection。Workbench 不 spawn provider CLI，不解析 MoonECAT result，不合成 global verified badge，也无 permit/grant override。
- no-live fixtures用 scripted ports证明全部 stage order、每个 failure point、permit mismatch/expiry/replay、cleanup failure、extra/duplicate callback、defensive copy、assessment Passed/Failed/Incomplete/Untrusted 与 claim-only-after-Passed；native concrete adapters另由 AR7V 运行配置提供。

## 实现结论

- `VerificationRunRequest.session_id` 必须等于 one-time permit nonce。application 使用可信
  `VerificationAdmissionClockPort` 两次读时钟：先 exact validate，再查询持久 session、取得
  cooperative lease，随后重新检查时间和 session，最后才 consume permit。重启后即使重建
  一个字段相同的新 permit，只要 journal 已有该 nonce，也会在 lease/consume/外部 effect
  前拒绝并只写 authorization audit。
- permit consumption 从 `SelectedCommissioningAction` 移入 application admission；provider
  wrapper 改为 `execute_admitted`，逐字段核对 consumed receipt 的 purpose、activated/runnable、
  backend、action subject、binding/config/target/effects，不能自行消费或扩大授权。
- 消费后的 execution stage 失败按逆序尝试 backend abort、capture abort 和 lease release；
  cleanup 失败追加到 failure detail，仍尝试后续 cleanup。bundle 首次 commit 失败只允许以
  `Incomplete` 重试一次。bundle 冻结后才调用 verifier；verifier failure/invalid output 追加
  独立 `Incomplete` assessment，不改写 frozen bundle；非 `Passed` assessment 永不调用
  claim issuer。
- `InMemoryVerificationPersistence` 和 `FileVerificationPersistence` 只映射现有
  `RunJournalStore`/`ArtifactStore`/`FileStorage`，没有第四个 application truth。terminal
  journal + run artifact 保持原子，assessment/claim 作为强引用图节点追加；file fixture 在
  reboot 后解析完整 graph，并拒绝重建 permit nonce。
- `lockwire/capture/native_process` 提供 Windows no-shell process port：fixed absolute path、
  file version、spawn 前后 SHA-256 与 actual image path；空环境；`STARTUPINFOEX` explicit
  three-handle inheritance；suspended process 先进入 kill-on-close job 再 resume；bounded
  stdout/stderr、异步 stdin writer、absolute `native-monotonic` deadline；GC finalizer 终止
  job、取消同步 writer I/O 并等待线程退出。其他 target 只有显式 unavailable adapter。
- `DumpcapVerificationCapturePort` 流式读取 stdout pcapng，在 exact target IDB 到达前不允许
  backend open；正常 exit 后再次 drain stdout/stderr 并复核 complete exit，drop/truncation/
  overflow 继续由 pcapng parser fail closed。abort 只可返回显式 partial evidence。
- Workbench 最初新增独立 `isochronon.workbench.verification-run.v1` read model，把
  authorization、execution terminal、assessment 与 claim 分开；AR7B3F 随后以 breaking
  `v2` 把 singular assessment/claim 改为 bounded atomic arrays。没有 global verified 或
  override。CLI helper 与 Workbench application 都只调用 `VerificationRunEntryPoint`。

## 本机工具核对（不打开 NIC）

- 只执行 `dumpcap.exe --help` 检查参数语义。Wireshark 4.6.3 的 `--ifname` 仅用于 pipe
  capture，并不是 physical adapter 的显示名参数，因此 final dumpcap argv 只使用 exact
  `-i \Device\NPF_{...}`，删除错误的 `--ifname`。该检查没有枚举或打开接口。
- 本任务没有执行真实 dumpcap/tshark/verifier success path，没有加载 Npcap backend、发送
  frame、连接从站或生成 accepted claim。native success/process/capture 与 hardware evidence
  仍必须由 AR7V 在重新观察接口并签发 fresh exact permit 后完成。

## 验证口径

- application fixtures覆盖 fixed success order、全部 consumed execution failure、三类 cleanup
  failure、trusted-clock stale/lease-expiry、同对象 replay、file reboot/recreated-nonce replay、
  duplicate evidence、commit retry、verifier invalid/failure、四态 assessment、claim-only-after-
  Passed、defensive collections、CLI common entry、memory/file graph。
- dumpcap fake-process fixtures覆盖 exact IDB readiness 与 wrong-interface rejection；native
  process fixture只证明 missing/unverifiable fixed tool 在 spawn 前拒绝和 Windows C boundary
  可构建。Workbench 另以 typed unit、Hurl lifecycle、deterministic frontend bundle 和实际
  browser 页面检查第五个 Verification panel。
