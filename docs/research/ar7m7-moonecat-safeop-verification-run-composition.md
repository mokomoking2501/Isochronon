# AR7M7 MoonECAT SafeOp VerificationRun composition

## Scope

- Task: 将 ECAT-P1-006 的 SafeOp/PDO 外部 verifier 接入现有
  `VerificationRunApplicationEntry`，并形成固定 Windows/Npcap target 的可执行 CLI
  composition。
- Runtime stage: pre-run composition、VerificationRun admission/capture/provider/
  verifier lifecycle；本任务不执行 live hardware run。
- Evidence class: local code、generated public interface、architecture decision、no-live
  unit/source/boundary evidence。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| AR7 lifecycle | `docs/architecture/real-backend-and-assurance.md` | CLI/Workbench 必须通过同一 `VerificationRunEntryPoint`，顺序固定为 permit、lease、capture、environment、backend/provider、bundle、independent verifier、assessment/claim。 | Adopt | SafeOp 不建立第二套 lifecycle 或直接协议 CLI。 |
| Exact SafeOp project | `workbench_server/composition/moonecat_safeop_project.mbt` | 独立 revision/runnable 固定 VT EX CA20 asset、4 ms/1000-cycle policy、`native.npcap`、三个 atomic scopes，且 operation-only plan 没有 runner assignment。 | Adopt | Verification request 单独选择 provider operation，不把一次性 operation 伪装成 runner。 |
| Identity live composition | `workbench_server/ar7v/`、`workbench_server/cmd/ar7v/` | 已有 fixed “以太网 2” GUID/LUID/MAC/100 Mbps target、secure Npcap binding、named mutex、dumpcap capture、file CAS、external verifier process 和 claim issuer。 | Adopt and deepen | 复用 exact host/NIC/tool/deployment 能力；SafeOp 只增加 typed target/operation/environment projection。 |
| Independent verifier | `workbench_server/cmd/ar7v_verifier/main.mbt` | 独立进程从 CAS 重开 bundle/evidence，运行 fixed tshark，再调用 MoonECAT identity verifier。 | Adopt and dispatch | 按 exact operation/verifier id 分派 identity 或 SafeOp；不得由 runner 自评。 |
| SafeOp provider verifier | `MoonECAT/isochronon_provider/verification` | `SafeOpPdoVerificationTarget` 和 `verify_safeop_pdo_external_evidence` 检查 provider result、native lossless trace、zero-drop pcapng、exact correlation、14-field tshark、LRD/PDO/WKC，并返回 PDO/WKC 独立 disposition。 | Adopt | 根层只传 typed target/工件，不解析 EtherCAT/PDO/WKC。 |
| SafeOp provider operation | `MoonECAT/isochronon_provider` | `run_safeop_readonly_pdo` 在已打开 `LinkSession` 上执行 identity gate、PreOp/SafeOp 配置、LRD-only cycles、PreOp cleanup；`.v2` result 内嵌 stack-owned canonical identity artifact。 | Adopt | operation port 只做 lifecycle adapter；协议实现和 identity/PDO 证据 join 仍由 MoonECAT 拥有。 |
| Historical identity evidence | `docs/research/ar7v-windows-moonecat-device-evidence.md` | 历史 run 只对 link/identity 两个 scope 形成 claim。 | Reject as cyclic evidence | 不复用历史 bundle/claim 证明本次 PDO/WKC；SafeOp 必须 fresh permit/fresh bundle。 |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| Exact SafeOp runtime target | `Ar7vSafeOpTarget` | fixed factory + read-only accessors | 同时冻结 SafeOp runnable、MoonECAT verification target、identity policy、Npcap binding/config 和 host tools；构造阶段不打开 NIC。 |
| Environment evidence | `Ar7vSafeOpEnvironmentEvidence` | bounded canonical parser/getters | 复用 fixed NIC/tool facts，并额外固定 composition/target/binding/profile/policy/mapping/identity-policy digests；verifier 独立重开。 |
| Provider execution | `Ar7vSafeOpOperationPort` | existing `VerificationOperationPort` | open/finish/abort 继续由 Lockwire `LinkSession`；execute 只把 consumed receipt、frame context、typed assets 交给 MoonECAT。 |
| Independent assessment | operation-dispatched AR7 verifier | existing verifier response protocol | SafeOp report 成功返回即支持 link assessment；PDO/WKC disposition 分别形成 `Passed`/`Failed`，只给 Passed scope 签 claim。 |
| User entry | `workbench_server/cmd/ar7m7` | existing `execute_verification_from_cli` | CLI 只组装 fresh permit/request/ports，不复制 application lifecycle。 |
| Verifier identity | composition-owned getter backed by shared deployment constant | request/verifier/claim issuer | 防止 project policy、runner 和 verifier 三处手写字符串漂移。 |

ECAT-P1-007 审计发现，若 root 从 result 取出 `identity_result_digest` 再把同值作为
`expected_identity_result_digest` 回传，检查会退化为恒真。为此 SafeOp result `.v2`
内嵌 bounded canonical identity artifact，MoonECAT verifier 独立重开它，并把 exact
topology/policy/profile、identity TX effect 和本次 trace 中 WKC=1 的 16-byte SII raw
response 连成前置证据链，root 不再读写该 digest。这个 join 是 PDO/WKC disposition 的
必要条件，但不会额外生成 identity scope，也不会复用历史 identity claim；本纵切仍只对
本次 bundle 的 link/PDO/WKC 三个 scope 作结论。

## Risks And Open Questions

- verifier executable 增加 SafeOp dispatch 后 digest 必须重新构建并由 deployment 精确回填；
  runner 不允许以旧 digest 或 PATH fallback 启动。
- AR7M10 后的现场计数替代了早期 2000--3000 packet/event 估算：1088 setup TX 加 983
  cycle 已产生约 20712 trace events 和至少 4142 capture frame。AR7M11 因而固定
  12288 provider evidence、32768 trace、8192 frame/packet、16384 pcapng block，同时保持
  30 s/16 MiB/2 ms 上界；不得再引用本任务最初的 10 s/4096/16384 估算作为当前容量。
- WKC 单次不匹配时 bundle 可以 completed，PDO/WKC assessment 必须分离；连续三次导致
  operation 提前结束时 verifier 应 fail closed，不伪造完整 PDO claim。
- 本任务的 no-live tests 只能证明 wiring/fail-closed shape；只有下一独立 live row 才能
  声称 NIC open、SafeOp、PDO、WKC、pcap/tshark 或 signed claim。

## Implementation Targets

- `workbench_server/composition/moonecat_safeop_project.mbt`: 暴露 exact verifier id，保持
  project policy 与 concrete verifier 同源。
- `workbench_server/ar7v_contract/`: SafeOp verifier id 和 bounded environment evidence。
- `workbench_server/ar7v/`: SafeOp target、environment/operation ports，复用 fixed host
  primitives 与 independent process adapters。
- `workbench_server/cmd/ar7v_verifier/`: exact operation dispatch 和 MoonECAT SafeOp
  evidence join。
- `workbench_server/cmd/ar7m7/`: fresh permit/request/capture/CAS/entry composition。
- `workbench_server/ar7v_deployment/`: rebuilt verifier digest/public trust pin。
- `lockwire/test/package_boundary/`: 审计新增 package/import shape，继续阻止 verifier
  依赖 runner executable。
- `README.mbt.md`、`docs/status/current-capabilities.md`、`TASKS.md`: current/no-live/live
  boundary 与下一硬件 row。

## Sources

- `docs/architecture/real-backend-and-assurance.md`, accessed 2026-08-04: SafeOp owner、
  atomic scope、operation-only project、capture 和统一 application lifecycle。
- `docs/research/ar7m6-moonecat-safeop-project-composition.md`, accessed 2026-08-04:
  exact revision/runnable/policy closure。
- `MoonECAT/docs/research/ecat-p1-006-safeop-external-evidence-verifier.md`, accessed
  2026-08-04: typed target、LRD/PDO/WKC external join 和 no-live boundary。
- `MoonECAT/docs/research/ecat-p1-007-safeop-identity-evidence-join.md`, accessed
  2026-08-05: embedded identity artifact、exact target 和 native trace/SII raw join。
- `workbench_server/ar7v/`, `workbench_server/cmd/ar7v/`,
  `workbench_server/cmd/ar7v_verifier/`, accessed 2026-08-04: concrete identity
  VerificationRun reference implementation。
