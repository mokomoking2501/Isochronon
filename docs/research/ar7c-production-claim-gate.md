# AR7C：Production claim gate 研究与实现边界

## 任务结论

AR7C 应落在 `isoproject/production_admission`，作为 provider-neutral 的 headless
application 纵切，而不是加入 `isoassurance`、具体协议栈或 Workbench。该纵切复用现有
`ArtifactStore`、`AssurancePolicy`、`VerifierTrustBundle`、`RunnableRevision` 和
`RunPermit`，不增加第四种持久化真相，也不打开 NIC、执行 provider operation 或解释协议
数据。

生产准入必须完成两个彼此独立的判断：

1. assurance：从 composition 明确给出的 bounded claim/disposition digest 集合加载并
   重建 exact graph，验证签名、scope、policy、assessment 和 disposition，派生短期
   `AssuranceGrant`；
2. authorization：对同一个 runnable/backend/binding/configuration/target/effect tuple
   校验并一次性消费 `ProductionRun` 的 `RunPermit`。

grant 只回答“已有证据是否满足本次 production policy”，permit 只回答“本次外部副作用
是否被授权”。两者不能互相替代。

## 现有实现证据

- `isoassurance/grant.mbt` 已按 exact runnable、operation、environment 和完整 requirement
  集派生 grant，并拒绝 missing、ambiguous、expired、revoked、superseded、unconsumed
  claim/disposition；`admit_assurance` 已要求 ProductionRun 必须携带未过期且 scope exact
  的 grant。
- `isoproject/activation/activation.mbt` 的 `RunPermit` 已绑定 purpose、activated/runnable、
  provider operation、backend、resolved binding、run configuration、target、effects、expiry
  和 nonce，并通过 mutable consumed bit 保证单进程对象的一次性消费。
- `isoproject/storage` 已有且只应保留三个领域端口。`ArtifactStore::resolve_claim_graph`
  会遍历 claim 的完整传递闭包；file adapter 会在读取 checksum/codec/transaction identity
  错误时 quarantine 并 fail closed。
- VerificationRun 已把 assessment 作为其 artifact digest 集的强引用节点，把 claim 作为
  assessment 加全部 artifact 的强引用节点。但 `VerificationClaim`、
  `SignedClaimDisposition`、`AssuranceGrant` 尚不能从 canonical payload 重建，artifact kind
  也尚未包含 grant，因此 production application 目前只能依赖进程内对象，不能消费真实
  CAS。
- `workbench_api` 已有 assessment/claim/grant/permit view vocabulary，但当前 artifact
  projection 不填 assurance，Verification read model 只表达 VerificationRun。Workbench
  server 只有只读 `GET /api/verification`，没有 production admission projection。

## 发现的缺口

1. canonical codec 不闭合：assessment 可重建，claim/disposition/grant 不可重建；
2. `ClaimDispositionBody::signing_bytes`、`SignedClaimDisposition::signature` 直接返回内部
   `Bytes`，不符合 defensive copy 边界；
3. ArtifactStore closed kind 缺少 `AssuranceGrantNode`，新 grant 无法作为不可变 CAS 节点
   固化并强引用选中的 claims；
4. 没有 application gate 验证 claim node 的 kind、payload digest、direct references、
   assessment canonical consistency 与 graph resolution；
5. 没有 immutable receipt 把 grant、consumed permit 和 exact pre-run tuple 固定在一起；
6. Workbench 缺少只读 production admission 状态，但不应新增 UI/HTTP override 或执行入口。

## 冻结设计

### Canonical reconstruction

把 assessment 私有的 bounded length-prefixed field parser 提升为 `isoassurance` 包内通用
parser，并新增：

- `VerificationClaim::from_canonical_bytes`；
- `SignedClaimDisposition::canonical_bytes/from_canonical_bytes`；
- `AssuranceGrant::canonical_bytes/from_canonical_bytes`。

所有 parser 都重新运行 validated constructor，并要求输出与输入 byte-exact；非 canonical
decimal、乱序/重复 digest、未知/额外字段、非法 UTF-8、截断和超限全部拒绝。不增加旧
schema compatibility alias。

### Artifact graph

在现有 closed set 中加入 `AssuranceGrantNode`。grant node 的 direct references 必须恰好是
grant 的排序 claim digest 集。它不是新的 store，也不成为 claim-graph root；claim pin 和
run artifact 仍是 GC roots，调用方若需长期保留 grant，应显式保留 grant digest 或 pin
其 claims。

production gate 对每个 exact claim：

1. 先调用 `resolve_claim_graph`，使 missing/corrupt/quarantined 传递节点 fail closed；
2. 加载 root，要求 kind/digest/payload 与重建 claim 一致；
3. 加载 claim 指向的 assessment，要求 kind/digest/payload、Passed、scope、policy、verifier
   和 artifact 集与 claim 一致；
4. 要求 claim direct references 恰好等于 assessment digest 加 claim artifact digests，
   assessment direct references 恰好等于 assessment artifact digests；
5. 用 composition-owned trust bundle 验证签名和时效。

disposition 也只能按 exact bounded digest 集加载；其 node direct references 必须恰好是
prior claim，supersede 时再加 replacement claim。额外合法 entry 不得被 latest-wins 或
目录枚举隐式消费。

### Production admission receipt

准入顺序固定为：

```text
load and resolve exact claim/disposition graph
  -> verify canonical payload/signature/policy/scope/time
  -> derive exact short AssuranceGrant
  -> persist AssuranceGrantNode
  -> admit_assurance(ProductionRun)
  -> validate exact ProductionRun RunPermit
  -> pin every admitted claim graph before authorization consumption
  -> consume the same RunPermit immediately before run
  -> freeze immutable ProductionAdmissionReceipt
```

receipt canonical 内容固定 grant digest、permit digest、runnable、admission operation/
environment、provider operation、backend、binding、configuration、target、effects、nonce 和
admitted time。它只证明 admission 已发生，不证明外部运行成功，也不是 permit replacement。

`ProductionRunSelectionSlot` 允许在 `Prepared` 状态替换 binding/configuration/target；一旦
receipt 被 attach 进入 `Admitted`，任何切换都拒绝。provider open 仍需消费该 frozen tuple，
不能在运行中重解析 catalog 或环境。

### Workbench

增加独立的 bounded `ProductionAdmissionReadModel` 和只读
`GET /api/production-admission`：分别展示 not-observed/admitted、grant、已消费 permit、
exact runnable/operation/environment/backend/binding/configuration/target/effects 和 receipt
digest。application 只接受已经由 headless gate 产生的 validated receipt 作 observation；
HTTP/frontend 不获得 policy、trust key、claim selection、permit construction、admit 或
override API。

## 拒绝项与非目标

- missing/corrupt/quarantined node、wrong kind/digest/reference、invalid signature、expired/
  not-yet-valid claim、revoked/superseded claim、extra/unconsumed entry、policy/runnable/
  environment mismatch、permit mismatch/expiry/reuse均 fail closed；
- claim/grant/configuration/UI 状态不能授权外部 effect；
- AR7C 不动态加载 provider、不读取 ProjectDocument 路径、不执行任意上传、不打开 NIC、
  不执行 cyclic PDO，也不声称 timing/multi-slave/PROFINET/embedded/device certification；
- AR7V identity claims 只可满足当前 identity policy，不能推导 cyclic exchange 或 timing
  capability。

## 验证计划

- `isoassurance`：四目标 codec roundtrip、defensive copy、tamper/non-canonical rejection；
- `isoproject/storage`：grant kind/file codec/defensive copy/graph lifecycle；
- `isoproject/production_admission`：happy path 与所有 fail-closed 条件、声明顺序无关、
  extra unconsumed entry、one-time permit、pre-run-only switch；
- `workbench_api`、server application、frontend、Hurl/lifecycle：只读投影可解码，所有
  mutation method 对该 route 返回 404，不存在 override/admit request codec；
- workspace `moon check --target all`、四目标 targeted/full tests、`moon fmt`、`moon info`、
  public `.mbti`、package boundary 与 fresh-eyes audit。

## 实现与验证结果

实现已按上述边界闭合：`isoassurance` 增加 claim/disposition/grant 的 strict canonical
reconstruction 与 defensive copy；ArtifactStore closed kind 增加 `AssuranceGrantNode`；
`isoproject/production_admission` 从 exact bounded CAS graph 派生 grant，先验证 permit，再
持久化 pin 全部 admitted claim graph，最后一次性消费 permit 并冻结 receipt。Workbench
仅增加只读 Production Admission projection、GET route 和 typed frontend decoder，不存在
admit/override request codec。fresh-eyes audit 额外发现并修复两项：已使用 claim 未 pin 时会
被 GC 删除，以及 Production read model 未把 permit effect 限制在闭集；对应 red/green tests
均已加入。

fixed target CAS 实际重开证明使用 AR7VF 两份 accepted claims：

- link claim `ad30865d7a90748f2faf09f1618185850186f1c06f3bb8b1e01017436a037b81`；
- identity claim `cd9b7fd72b474965cfa272374428bd9b4ecfd11a5599adb73c08df90a9203987`；
- concrete policy `7658529c90a8d2c295c70da0be36d07ec978639517b6a145840fd33a7faf34c4`；
- runnable `60058b150f509193285ae52084e544ddf377b769e9b0cca4e5dfef610488611a`；
- grant `ccb16c8119a2c9eec74a92421c56fc81ee1310bb44556f8b1e0c56c0624f4cab`；
- consumed permit `11aa06fb4b26dc22698b75ee232fa1fdae3e3d200c1814d849da1250721c99de`；
- receipt `640b28a964655eefc6d414c35e4e89ad289482a71a02845ee0249234c54c1abd`。

该命令只访问固定 workspace CAS 和固定 composition，未枚举/打开 NIC、未 capture、未发送
frame、未执行 MoonECAT operation。全 workspace wasm/wasm-gc/JS/native 分别
`3061/3061`、`3061/3061`、`3062/3062`、`3211/3211`；external isoproject/Workbench
consumers 分别 `834/834`、`14/14`；Hurl `23/23`、typed routes `6`、deterministic frontend
bundle、localhost server stop 均 PASS。
