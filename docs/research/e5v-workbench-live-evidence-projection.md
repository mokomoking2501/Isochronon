# E5V：Workbench 现场证据只读投影

## 任务结论

AR7VF/AR7C 已把 fixed “以太网 2” target 的 run bundle、四份 evidence blob、两个
assessment、两个 accepted claim 和一个短期 grant 固化到 file CAS。E5V 不应再次打开
NIC、运行 provider、调用 dumpcap/tshark/verifier 或签发 claim；它只应按 deployment
固定的 immutable snapshot descriptor 重开 exact graph，并把 owner 已验证的事实映射为
bounded Workbench read model。

因此本任务是 read-only composition 纵切，不是新的 live runner：

```text
deployment-owned exact snapshot descriptor
  -> FileStorage exact node/graph reopen
  -> VerificationRun bundle/authorization/assessment/claim/grant canonical reconstruction
  -> Lockwire trace + pcapng read-only correlation metadata
  -> AR7V fixed environment typed decode
  -> Workbench Verification v3 projection
  -> localhost GET + typed frontend panel
```

## 现有能力与缺口

- `VerificationRunBundleView` 已能从 bundle canonical bytes 重开 header、scope 和 evidence
  references，但尚未保存/公开 canonical stage records，也没有 authorization audit view；
- `workbench_api.VerificationRunReadModel` v2 已分开 authorization、terminal、assessment、
  claim 和 stage，但没有 evidence artifact、interface、capture/correlation 或 related grant；
- `ProductionAdmissionReadModel` 已只读显示一次进程内 admission result，但 AR7C receipt 没有
 作为 restart snapshot 持久化。E5V 不得伪造 receipt，也不得把历史 grant 显示成当前有效
 Production admission；
- `Ar7vEnvironmentEvidence` 已 strict parse fixed target environment，但只公开 capture
 interface、topology/policy digest 和时间，Workbench 所需的 GUID/MAC/link/speed getter 尚缺；
- 普通 Workbench server 总是从 `not-observed` 启动，没有 bounded fixed snapshot selector。

## 冻结设计

### Snapshot ownership

`workbench_server/ar7v_deployment` 持有唯一 fixed `Ar7vEvidenceSnapshotDescriptor`：exact
bundle、assessment、claim 和 historical grant digest。数组 defensive copy、排序、拒绝重复；
不接受 CLI digest、任意路径、latest enumeration 或上传文件。placeholder-policy 的历史
claims 不进入 descriptor。

Workbench server 只接受闭集启动值：

- `none`：现有 `not-observed`；
- `ar7vf-fixed`：只读重开 deployment 固定 snapshot。

未知值 fail closed。该 selector 不是 claim selector、admission override 或执行入口。

### Restart-safe graph gate

composition-owned `workbench_server/e5v_evidence` 负责：

1. exact 加载 `RunArtifactNode` 并重建 bundle v3；
2. exact 加载/重建 accepted authorization audit，核对 session、permit 和 bundle reference；
3. 要求 bundle direct references 恰好等于 authorization 加四份 evidence；
4. exact 加载四份 evidence blob，分别验证 environment raw digest、trace content digest、
   pcapng content digest、bundle owner/schema/digest/octet；
5. 用 Lockwire generic parser 派生 trace/pcap exact correlation metadata，不解释 EtherCAT；
6. exact 重建 assessments/claims，核对 direct references、scope/policy/verifier/artifact 和
   signature-at-issuance；
7. exact 重建 historical grant，并以 concrete policy、exact claims 和 grant issued time重新
   派生同一 digest。grant 只作为 related historical artifact 展示，不成为 active permit。

缺失、wrong kind/digest/reference、corrupt/quarantined、非 canonical、wrong fixed target、
额外/缺少 assessment/claim/evidence、signature/policy/scope/grant mismatch 均拒绝启动。

### Workbench contract

Verification read model breaking 升为 v3，新增三个彼此分开的 bounded 投影：

- `evidence_artifacts`：owner/schema/digest/octet；
- `interface_evidence`：environment digest、target、NPF interface、GUID/index、MAC、link、
  TX/RX speed、reobserved time；
- `capture_evidence`：capture/trace/mapping digest、packet/trace/mapped-I/O count、zero-loss 和
  exact-consumption facts；
- `related_grants`：policy/runnable/operation/environment、claim digests、issued/expiry。

它仍保留 authorization、run terminal、assessment、claim、stage 的独立字段，不新增
`verified`、rank 或 badge。related grant 的 expiry 明示其历史时效，不产生 current
Production admission；`ProductionAdmissionReadModel` 仍保持 `not-observed`，除非 headless
AR7C gate 在同一进程产生真实 receipt。

Workbench application 只新增接收已经通过 boundary 的 stored projection observation；HTTP
不提供 load、refresh、execute、sign、admit 或 override route。frontend 继续只用 typed codec。

## 非目标

- 不重跑 AR7V，不调用 NIC/dumpcap/tshark/verifier，不读取 signing seed；
- 不把 pcap 作为 replay 单一真相，不从 generic Workbench 解析 EtherCAT payload；
- 不证明 cyclic PDO、WKC/DC 稳态、timing、multi-slave、Linux/embedded/PROFINET 或认证；
- 不把历史 grant 当作当前 authorization，不构造/消费新的 permit；
- 不增加第四个 persistence port、evidence database、global registry 或 arbitrary path loader。

## 验证计划

- unit：authorization/bundle stage strict reconstruction；snapshot defensive/order gate；
  Verification v3 boundary、relation、bounds 与 typed external consumer；
- native fixed CAS：exact snapshot reopen，确认 bundle、4 artifacts、2 assessments、2 claims、
  1 related grant、24 capture packets 与 exact mapping；
- localhost：fixed selector Hurl、typed client、deterministic frontend、server stop；
- browser：实际页面显示固定 interface/capture/run/assessment/claim/grant/artifact，且没有
  admission/execute/sign/override control；
- `moon check --target all`、四目标 targeted/full tests、`moon fmt`、`moon info`、package
  boundary、Markdown links、`git diff --check` 和 fresh-eyes audit。

## 实施结果

- `VerificationRunBundleView` 与新的 `VerificationAuthorizationAuditView` 都可从 canonical
  bytes strict 重开；bundle 同时恢复 8 个 frozen stage record。
- `Ar7vEvidenceSnapshotDescriptor` 固定 AR7VF bundle `cfc37e98…c43a`、两个 assessment、
  两个 accepted claim 和 AR7C historical grant `ccb16c81…4cab`，所有数组 defensive
  copy；server 只接受 `none` / `ar7vf-fixed`，未知值 fail closed。
- native fixed CAS 实测重开成功：4 个 evidence artifact、ifIndex `14`、GUID
  `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`、MAC `c8:ff:bf:03:53:af`、100 Mbps
  link、24 packets、125 trace events、36 mapped I/O events、zero loss/exact consumption、
  2 Passed assessment、2 claim、1 historical grant。
- historical grant 按其 `issued_at_ns` 重新验证两个 claim 并重新派生出同一 canonical
  digest；它的 issued/expiry 进入 Verification v3，但 `/api/production-admission` 仍为
  `not-observed`。
- fixed-selector Hurl 4/4、默认 lifecycle Hurl 23/23、typed client、deterministic gzip
  frontend 与 server/port cleanup 均通过；POST `/api/verification` 为 404。
- 尝试执行实际浏览器页面检查时，浏览器控制后端没有可用 browser instance；因此本任务
  不声称新增 visual browser evidence。typed frontend 仍经 route-specific Verification v3
  codec、panel wiring、JS test、bundle gate 和 localhost Hurl 验证。

本实现没有打开 NIC、调用 dumpcap/tshark/verifier、读取 signing seed、连接设备或生成新
claim/grant/permit/receipt。展示的现场事实完全来自已经接受的 AR7VF/AR7C immutable
artifact graph。

## 审计与最终验证

fresh-eyes audit 最终 `PASS`，Critical/High/Medium/Low 均为 0。审计过程中修复了三项
实际问题：

1. 不再给 Artifact v2 / Production Admission v1 共用的 `AssuranceGrantView` 增加字段，
   E5V historical grant 改用 Verification v3 专属 `VerificationGrantView`，避免静默改变
   既有 wire shape；
2. fixed graph 中的 MoonECAT provider result 不再只核对 CAS digest/reference；composition
   调用 provider-owned decoder，额外核对 result schema/digest、expected topology/policy、
   zero issue、observed/expected count 与 transaction count；
3. Verification v3 对 session/operation/environment/verifier/policy/grant/stage detail 增加
   明确文本上限，并拒绝未知 incomplete `failure_stage`，使 typed projection 真正有界。

最终验证结果：

- `moon check --target all`：`PASS`；仅有 nested MoonECAT/profinet_master 既有 52 条
  deprecation/ambiguous warning，本任务根包 0 error；
- workspace full tests：wasm `3062/3062`、wasm-gc `3062/3062`、JS `3063/3063`、
  native `3212/3212`；
- workspace 外 `compat/workbench_typed_client_consumer` 四目标均 `14/14`，并通过
  `moon fmt --check .`、`moon info`；
- package boundary `PASS`：91 packages、221 sources、所有 architecture violation 为 0；
  native stub catalog `PASS`：31 modules / 49 C files；provider composition contract
  `PASS`：2 providers、1 runner、1 operation、no-live；
- fixed snapshot lifecycle：Hurl `4/4`；default lifecycle：Hurl `23/23`；两者 typed client、
  deterministic frontend gzip `71235` bytes / SHA-256
  `1b8dc9a68978368476df5412709741a631cf7094d1080ee058c6064a7e0ac9fb`、server stop 和
  port cleanup 均 `PASS`；
- targeted format、Hurl format、PowerShell AST、Markdown relative links、unknown snapshot
  fail-closed、stale v2/verification POST scan、`moon info` public surface review 与
  `git diff --check` 均 `PASS`。native-only `e5v_evidence` 的 `moon info --target native`
  正确报告其唯一 read-only loader/error surface；canonical wasm 不生成该包 `.mbti`。

浏览器控制后端仍无可用 instance，因此没有新增视觉浏览器证据；这不会被 typed/Hurl
结果替代或误报为 browser PASS。本轮只读取既有 fixed CAS，没有再次打开“以太网 2”。
