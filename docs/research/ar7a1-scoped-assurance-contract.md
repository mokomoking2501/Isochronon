# AR7A1 Scoped Assurance Contract 研究

## 范围

- 任务：实现窄 `mokomoking2501/isoassurance`，并以一次 breaking migration 删除全局 evidence rank、`DeviceVerified` 和旧 `OperationPermit`。
- 输入：ADR-0009、`docs/architecture/real-backend-and-assurance.md`、`docs/architecture/artifacts-and-evidence.md`、当前 Lockwire/IsoProject/provider/Workbench 公开接口。
- 非目标：不实现文件存储、capture、协议 verifier、私钥存储、真实签名服务或 live runner；不打开 NIC，不连接设备，不产生 production claim。

## 当前实现证据

| 当前面 | 代码事实 | 设计问题 |
| --- | --- | --- |
| Lockwire backend | `lockwire/runtime` 的 `BackendRegistration` 持有 `BackendEvidenceLevel`，并把等级写入 catalog canonical bytes。 | backend registration 自报等级，不能证明 exact interface/device/operation/environment。 |
| Project preset/offer | `RunPreset.required_evidence`、`BackendOffer.evidence` 和 `RuntimeAvailability.evidence` 通过整数 `rank()` 比较。 | 把编译、contract test、loopback 和 device verification 错误压成全局单调序。 |
| Runnable promotion | Native `promote_runnable_revision` 校验并把 `OperationPermit` 写进 `RunnableRevisionPin`。 | permit 在 run admission 前被结构阶段消费语义污染；`RunnableRevision` 不应携带授权。 |
| Permit | `OperationPermit` 只允许一个 `OperationEffect`，没有 purpose、resolved binding/config digest 或一次性消费状态。 | 无法表达 exact effect set，也无法阻止复用。 |
| Provider action | `SelectedCommissioningAction::execute` 只比较单 effect 后执行。 | provider action 需要在执行前原子消费 exact permit，并留下 consumed permit provenance。 |
| Workbench | artifact/host DTO 暴露 `highest_level`、`device_verified`、`live_evidence_claim` 等全局布尔量。 | 与 scoped assessment/claim/grant 分离状态冲突，容易产生全局绿灯。 |

## Ed25519 实现调研

MoonBit 当前 `moonbitlang/x@0.4.38` 只提供 SHA-256 等基础 primitive，没有 Ed25519。注册表存在 `hustcer/ed25519@0.5.1`，其公开接口提供严格 `verify`/`verify_result`，实现为 pure MoonBit，依赖 `Tigls/mb-hash@0.1.0` 的 SHA-512。

本任务对 tag `v0.5.1` 对应 commit `5871b7df27d124f1c10e9c56bf593192b13c0bf2` 做了只读源码/API 检查。实现检查 canonical point encoding、public-key prime-order subgroup、small-order `R` 和 `S < L`；README 明确说明该库未经独立审计且不是 constant-time。因此本任务只在纯验证路径使用固定版本，不在 `isoassurance` 暴露 signing/private-key API，也不把它当作 HSM 或生产私钥实现。

临时 clone 上的验证结果：

```text
moon check --target all  PASS
moon test --target all   wasm/wasm-gc/js/native 各 47/47 PASS
moon info                PASS
```

生产信任仍来自 composition 提供的 public trust bundle；密码学签名正确不等于 key 被接受。`TestOnlyVerifierKey` 即使使用有效 Ed25519 signature，也必须得到 `Untrusted`，不能产生 `TrustedClaim`。

## 目标抽象

### `isoassurance`

纯模块只拥有：

- `AssuranceScope(subject, operation, environment)`；
- exact `ClaimRequirement` 与 immutable `AssurancePolicy`/`AssurancePolicyRef`；
- `Passed | Failed | Incomplete | Untrusted` 的 `AssuranceAssessment`；
- 由 Passed assessment 构造的 atomic `VerificationClaimBody`、Ed25519-v1 signed `VerificationClaim`；
- composition supplied `VerifierTrustBundle` 与 opaque `TrustedClaim`；
- append-only signed revoke/supersede record 与 opaque `TrustedDisposition`；
- fail-closed deterministic `AssuranceGrant`；
- `VerificationRun | ProductionRun` assurance admission，其中 Production 必须匹配 exact grant，Verification 不依赖未来 claim。

该模块只接受 canonical identity、typed policy/ref 和 64 位 lowercase digest；collection 构造时排序、去重并 defensive copy。claim/grant/revocation digest 使用 purpose-specific `isocontent` domain。签名算法固定为 `ed25519-v1`，没有 algorithm 字段或 negotiation。

### Project 与授权

- `RunPreset.required_evidence` breaking 替换为 exact `AssurancePolicyRef`；`RunProfilePlan` 复制该 ref，不复制 claim 或 grant。
- backend registration/offer/runtime availability 删除所有 evidence 字段；backend capability 仍只表达“能否做”。
- `RunnableRevision` 不保存 permit；其 pin 只冻结结构、composition、plan 和预算。
- `RunPermit` 留在 IsoProject application/activation 边界，不属于 `isoassurance`。它绑定 purpose、activated pin、operation subject、backend、resolved binding digest、run configuration digest、target identity、exact six-member effect set、expiry 和 nonce，并在 provider/run admission 前一次性消费。
- `AssuranceGrant` 与 `RunPermit` 没有继承关系：grant 只回答 Production policy，permit 只授权一次外部 effect。

## Canonical 与失败策略

- 所有 canonical field 使用固定顺序、字段名和 UTF-8 byte length；无 map iteration、locale、声明顺序或 host target 差异。
- policy requirement、artifact digest、effect set、runner id 等无序集合先排序并拒绝 duplicate。
- 一个 requirement 同时命中多个 active claim 时拒绝，不做 latest-wins；必须有显式 signed supersession 才能排除旧 claim。
- revoke/supersede record 本身必须由 accepted verifier key 验签；test-only key 不能撤销 accepted claim。
- accepted disposition 只能处置同一 `verifier_id` 拥有的 claim；supersession 必须点名同 policy/scope/verifier 的 exact newer replacement，缺失 replacement 或使用无关 later claim 均拒绝。
- claim expiry、policy mismatch、missing/ambiguous claim、revoked/superseded claim、grant expiry或 exact scope mismatch 全部 fail closed。
- Workbench DTO 删除全局等级/verified bool，改为独立 assessment/claim/grant/permit projection；当前 offline runner 只返回空 assurance 集合，不提升 live 状态。

## 验证计划

- `isoassurance` RFC 8032 seed fixture、canonical digest fixture、tamper、test-only trust、revocation、supersession、ambiguous/missing claim、grant/admission 分离，四 target 全通过。
- package 内 black-box tests 与独立 `compat/isoassurance_consumer` 证明公开 `.mbti` 可消费且不暴露 signer/private key。
- `compat/isoproject_activation_consumer` 和 `compat/provider_composition_consumer` 迁移到 policy ref 与 exact `RunPermit`。
- retired-surface oracle 对代码/API/JSON 检查 `BackendEvidenceLevel`、`RequiredEvidenceLevel`、`DeviceVerified`、`OperationPermit`、`highest_level`、`device_verified`、`live_evidence_claim` 均为零。
- `moon check --target all`、targeted/all workspace tests、`moon fmt`、`moon info`、package boundary、Markdown links 和 `git diff --check`。

## 实现与审计结果

- 新增独立 workspace member `mokomoking2501/isoassurance`；生产源码只使用
  `hustcer/ed25519@0.5.1` verify path，签名 seed/`sign` 只存在于 `_test.mbt` 黑盒测试，
  public `.mbti` 不暴露 signer、private key、seed 或 secret API。独立
  `compat/isoassurance_consumer` 不依赖 Ed25519 包，证明 policy/assessment/claim-body/
  admission 可从公开接口消费。
- claim/policy/assessment/grant/disposition canonical bytes 使用独立 content domain；数组
  构造均 defensive copy、排序并拒绝 duplicate。test-only key、tamper、future claim、
  missing/ambiguous claim、revocation、exact supersession 和 ProductionRun 无 grant 均
  fail closed。
- fresh-eyes audit 首轮发现 accepted verifier 可横向处置另一 verifier claim，已把 grant
  解析收紧为 same-owner disposition，并要求 supersession 的 exact newer replacement
  实际存在且保持同 policy/scope/verifier；补交叉 verifier 与无关 later claim 负例。
- IsoProject preset/plan 改为 exact `AssurancePolicyRef`；backend registration/offer/runtime
  availability 删除全局 evidence rank；Runnable promotion 恢复为纯结构步骤。新
  `RunPermit` 固定六成员 closed effect set、purpose、activated/runnable pin、typed subject、
  backend、resolved binding、configuration、target、expiry、nonce，并在 provider action
  首个 effect 前 exact consume。provider action binding digest 额外固定 provider bundle、
  manifest/action、route、plan、catalog 和 configuration，未复用宽泛 catalog digest。
- Workbench Host/Artifact schema 升到 v2，移除全局等级/verified/live bool，分别投影
  assessment、claim、grant 和 permit；当前 offline artifact 返回空 assurance 集合，不
  提升 live 状态。

当前 `RunPermit` 的一次性状态是同一进程内对象状态，不是 durable nonce store；跨进程
防重放、消费审计和消费后失败提交 `Incomplete` artifact 由 AR7A2/AR7B3 负责。当前
Workbench 只是 typed projection，AR7B3 才写入真实 run/assessment/claim/grant provenance。
本任务没有 signer/private-key service、file store、NIC/capture/device I/O 或 accepted
production claim。

最终验证：

```text
moon check --target all
  PASS，52 个 nested pre-existing warnings，0 errors
moon test --target all
  wasm 2955/2955；wasm-gc 2955/2955；js 2956/2956；native 3098/3098
moon test isoassurance --target all
  四目标各 8/8
compat/isoassurance_consumer
  四目标各 14/14
compat/isoproject_activation_consumer
  四目标各 53/53
compat/provider_composition_consumer
  wasm/wasm-gc/js 各 2925/2925；native 3067/3067
compat/workbench_typed_client_consumer
  四目标各 12/12
scripts/check-package-boundaries.ps1
  PASS，81 packages，185 source/interface facts，全部 violation count 为 0
scripts/check-workbench-server-lifecycle.ps1 -Port 8995
  Hurl 20/20、typed client、frontend bundle、server stop PASS
```

retired code/API/JSON、生产 signing material 和 public signing authority 扫描均为 0；
PowerShell AST、changed Markdown relative links、strict canonical JSON、`moon info`、
`git diff --check` 均 PASS。lifecycle gzip 为 58050 bytes，SHA-256
`c433474b8b2b20d471d4ced98d7916705865ce198988ebad3385b6c4698a04a8`。

## 来源

- [ADR-0009](../adr/0009-scoped-assurance-and-live-authorization.md)
- [真实 Backend、验证运行与 Assurance](../architecture/real-backend-and-assurance.md)
- [工件、证据与授权](../architecture/artifacts-and-evidence.md)
- [项目检查与激活](../architecture/project-activation.md)
- `lockwire/runtime/runtime.mbt`
- `isoproject/model/model.mbt`
- `isoproject/activation/{catalog,inspection,activation}.mbt`
- `provider_contracts/{runner,action}.mbt`
- `workbench_api/api.mbt`
- `hustcer/ed25519@0.5.1`, tag `v0.5.1`, commit `5871b7df27d124f1c10e9c56bf593192b13c0bf2`
