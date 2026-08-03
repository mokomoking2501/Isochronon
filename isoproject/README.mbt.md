# IsoProject

`mokomoking2501/isoproject` 是 Isochronon 的 headless 工程入口。它只负责：

- 校验并持久化协议中立的 `ProjectDocument`；
- 在一个不可变 `BackendCompositionPin` 下生成 `ProjectInspection`；
- 把通过检查的 revision 提升为 `ActivatedProjectRevision`；
- 在 runtime availability 与预算满足后生成结构性的 `RunnableRevision`。

它不实现协议、provider、runner、设备扫描、NIC I/O 或 Workbench wire schema。

## 状态链

```text
ProjectDocument + ProjectRevision + BackendCompositionPin
  -> ProjectInspection
  -> ActivatedProjectRevision
  -> RunnableRevision
```

同一个 revision 只由 `mokomoking2501/isoproject/activation` 编译一次。
Workbench、CLI 和 runner preparation 只能投影或消费该结果，不能再次解释工程文件。

## Package

- `model`：validated project intent、dependency requirement、deployment、task、
  timing、link、run preset 与 budget。
- `document`：strict canonical JSON、显式 YAML import、revision 与 content digest。
- `activation`：不可变 compilation catalog、inspection、plan、typed rejection、
  exact runner assignment、activation 与 runnable promotion。
- `storage`：唯一三个持久端口 `ProjectRevisionStore`、`RunJournalStore`、
  `ArtifactStore`；immutable `ProjectRevisionRecord`、checksum-framed file transaction、
  CAS artifact/assessment/claim graph、recovery/quarantine/pin-aware GC，以及 all-target
  power-cut memory filesystem contract adapter。
- `storage/native`：composition-owned host directory adapter，使用实际 file flush；root
  不来自 `ProjectDocument`。`StorageFileSystem` 只是基础设施 capability，不是第四个
  domain store；嵌入式 BSP 实现同一 capability。
- `verification_run`：协议中立 headless application；固定 permit/session preflight、
  cooperative lease、capture/environment/backend/provider/cleanup、frozen bundle、独立
  assessment 与 optional claim 顺序。CLI 和 Workbench 只复用同一 typed entry。
- `production_admission`：从现有 `ArtifactStore` 重建 exact claim/disposition graph，
  派生并持久化短期 grant，核对/消费独立 one-time ProductionRun permit，并冻结
  pre-run-only selection 与 canonical receipt；不执行 provider 或外部 I/O。
- 根 package：interface version 2 的窄 facade 和协议中立 fixture。

## Canonical document

canonical storage 只有 JSON。YAML 仅作为显式 import，必须用 literal block
承载完整 canonical JSON：

```yaml
canonical_json: |
  {"schema":"isoproject.document.v1",...}
```

decoder 会对 decoded semantic model 重新 canonicalize；非 canonical 顺序、
未知字段、重复 identity、悬空引用和非法约束都会被拒绝。

## 使用

```mbt check
///|
test "canonical project facade" {
  let project = project_document_fixture()
  let canonical = project_document_to_canonical_json(project)
  let decoded = try! project_document_from_canonical_json(canonical)
  assert_eq(
    project_document_digest_hex(decoded),
    project_document_digest_hex(project),
  )
}
```

运行前 implementation selection 必须固定在 compilation catalog 和 composition
pin 中；`ProjectDocument` 不保存 backend 名、package/path/symbol、动态库或任意文件路径。

`RunnerOffer` 只注册 runner 能力；`RunnerAssignmentOffer` 才把 exact project
revision、preset、deployment、task binding 和 protocol role 分派到 runner/backend。
`RunProfilePlan` 不复制 runner identity，`ProjectInspection` 分别公开 assignment
requirement 与 resolved assignment；activation 产生的 terminal `RunnerAssignment`
再固定 `ActivatedRevisionPin`、plan digest 和 exact `ResolvedLinkPlan`。
`ProjectActivationSlot` 仅是进程内原子替换单元，不属于三个 persistent storage
ports。

`RunPreset` 只固定 `AssurancePolicyRef`，不保存 claim、grant 或授权。一次执行的
`RunPermit` 在 run admission 前单独核对并原子消费；它不进入 `RunnableRevision`，
也不由 project promotion 代为授权。`VerificationRunApplication` 把 session identity
固定为 permit nonce，并在 lease 前后查询持久 journal；消费前拒绝只写 authorization
audit，消费后的 execution/cleanup/pre-freeze persistence failure 固定为 terminal
`Incomplete` bundle。frozen bundle 后的 verifier failure 追加独立 `Incomplete`
assessment，不改写已有 bundle。

ProductionRun 使用另一个 headless gate：`Project/RunProfilePlan` 的 policy ref 必须与
composition 提供的 concrete policy exact 相等；所有 selected claim graph 先经过 CAS
resolution、canonical reconstruction、direct-reference consistency 和 trust verification。
只有 grant admission 通过后才消费同 tuple 的 `RunPermit`。运行前可替换
binding/configuration/target，receipt 产生后禁止热切换。Workbench 只读该 receipt 的
projection，不拥有 admit/override 入口。
