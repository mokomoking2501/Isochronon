# AR1 isocontent 基础模块研究

## Scope

本任务建立 `mokomoking2501/isocontent` 深模块，固定以下最小契约：

- domain owner 先产生 versioned canonical bytes；
- `isocontent` 以 compile-time domain marker 做 domain separation；
- SHA-256 结果由 opaque `ContentDigest[D]` 表示；
- canonical lowercase hex 只作为 wire/persistent DTO；
- `SimulationFingerprint`、协议 checksum、外部 file fact 与 content identity 分离。

首个迁移纵切覆盖 parent workspace 中同一 terminal artifact chain：

1. `workbench_project_document` 的 canonical `ProjectDocument`；
2. `workbench_report` 的 canonical commissioning report export；
3. `workbench_artifact_bundle` 的 canonical offline artifact member 与 bundle。

本任务不重建 ProjectDocument schema、不迁移 provider manifest text model、不修改 Lockwire runtime fingerprint、不改真实 I/O 或 evidence level。

## Existing Implementation Survey

### 盘点方法与结果

对排除 `_build`、`.mooncakes` 和 docs 后的 `.mbt` 定义执行 digest/canonical/fingerprint/checksum 扫描，共识别 247 个相关函数定义：

| Owner | 定义数 | 主要语义 | AR1 处理 |
| --- | ---: | --- | --- |
| `lockwire` | 199 | `SimDigest`、trace/replay/fault fingerprint、runtime binding Int64 digest、assurance SHA256 fact parser/checker | 不迁移；AR2 区分 SimulationFingerprint/runtime pin，AR7 处理 assurance |
| `isoproject` | 23 | ProjectDocument/report/bundle content identity、manifest/composition identity、RunProfilePlan fingerprint | 迁移前三项；manifest/composition 留 AR4/AR5，plan 留 AR4 |
| `fieldbus_core` | 20 | provider manifest text digest、protocol payload digest、provider assurance | provider manifest 留 AR5；payload/assurance 不属于 isocontent |
| `MoonECAT` | 4 | 协议/配置 checksum 或 provider-local digest | 不迁移；provider owner 后续按语义处理 |
| `isocontract` | 1 | trace payload digest range 检查 | 不是 content identity；D33/AR3 删除该匹配语义 |

### 当前错误复用

以下三个 persistent identity helper 都用 `@core.SimDigest` 产生 `state:event_count` 字符串：

- `isoproject/workbench_project_document/document.mbt::canonical_document_digest`
- `isoproject/workbench_report/report.mbt::deterministic_report_digest`
- `isoproject/workbench_artifact_bundle/bundle.mbt::deterministic_bundle_digest`

这使 persistent content identity 依赖 Lockwire simulation primitive，且不同领域只靠 seed `5506`、`5508`、`6509` 区分。字段继续以 `String` 穿过 wire DTO；其内部 core 计算没有 purpose-specific type。

`isoproject/plan` 的 `RunTestPlan.digest : SimDigest` 描述当前计划编译/模拟指纹，不应在本阶段机械改成 content digest。`workbench_protocol_monitor` 与 `fieldbus_core/cia402_scenario_loop` 共享旧 text manifest digest；它们将在 typed-first manifest owner 确立时一起迁移，避免 AR1 固化待删除 text/source-symbol seam。

### 可复用实现

当前 workspace 已解析 `moonbitlang/x`，其 `moonbitlang/x/crypto` 提供 pure MoonBit `sha256(Data) -> FixedArray[Byte]`，可用于 all-target 实现。`moonbitlang/core/encoding/utf8` 提供稳定 UTF-8 编码。

## Abstraction And Interface Proposal

### 深模块 Interface

`isocontent` 只公开：

```text
ContentDomain
CanonicalBytes[D]
ContentDigest[D]
ContentError
```

核心操作：

```text
CanonicalBytes::new(domain, schema_version, bytes)
CanonicalBytes::digest()
ContentDigest::parse_hex(domain, text)
ContentDigest::to_hex()
ContentDigest::matches(canonical)
```

不公开 `digest(domain: String, ...)`，也不保存全局 domain registry。consumer 用 marker type 实现 open `ContentDomain`；泛型 `D` 让 ProjectDocument digest、report digest、bundle digest 在 core 内不可混用。wire DTO 只在 owner boundary 调用 `to_hex`/`parse_hex`。

### Domain separation

SHA-256 preimage 固定为：

```text
"isochronon.content.sha256.v1" UTF-8
0x00
domain separator byte length (u16 big-endian)
domain separator UTF-8 bytes
schema version (u32 big-endian, positive)
payload byte length (u64 big-endian)
canonical payload bytes
```

domain separator 由 marker implementation 返回，必须是 1–255 bytes 的 lowercase ASCII `a-z0-9.-/`。调用点不能传任意 domain string。scheme version 与 document schema version 分离。

### Consumer domains

- `isochronon.project-document`
- `isochronon.commissioning-report`
- `isochronon.run-artifact-member`
- `isochronon.run-artifact-bundle`

三者均使用 schema version `1`；domain owner 继续负责 canonical JSON/text 的具体字段、排序和 strict codec。本模块不提供 universal JSON canonicalizer。

### External consumer fixture

`compat/isocontent_consumer/` 是独立 nested `moon.work`，只把 `../../isocontent` 和 consumer module 作为成员。它验证 registry-like module import、公开 `.mbti`、两个外部 domain marker、all-target type checking 和 digest/parse roundtrip；它不加入根 workspace，不通过 root package re-export。

## Risks And Open Questions

- 现有 persistent digest wire value 从 `state:event_count` breaking 变为 64 字符 lowercase SHA-256；旧 artifact/project preview 不兼容，符合实验阶段裁决。
- 当前 ProjectDocument/report/bundle core struct 仍以 `String` 保存 wire digest。AR4/AR6 分离 validated core object 与 DTO 时应把 typed digest 保留到更深层，AR1 先确保计算 seam 和 domain separation 正确。
- domain marker 的 separator 由 consumer implementation提供；重复 separator 需要 architecture review 和 external consumer tests防守，不能靠 runtime global registry。
- `moonbitlang/x/crypto` 的版本必须与 workspace resolution 固定；`isocontent/moon.mod` 应使用当前 workspace 的 `0.4.38` 声明并由 all-target test 验证。
- provider manifest 仍使用 SimDigest 文本摘要；它是已知迁移债务，不可把 AR1 宣称为全 workspace digest 完成。

## Implementation Targets

- `isocontent/moon.mod`、root package、README、black-box tests 和 generated `.mbti`；
- `moon.work` 新 member；
- `compat/isocontent_consumer/` 独立 workspace fixture；
- `isoproject/moon.mod` 增加 dependency；
- ProjectDocument/report/artifact bundle 三 package 改用 purpose marker + `ContentDigest[D]`，删除本地 SimDigest helper 和不再需要的 Lockwire core import；
- bundle white-box report fixture 改用 report domain，避免测试保留旧 helper；
- 相关 unit/lifecycle/Hurl tests、all-target check/test、`moon info`、package-boundary audit、fresh-eyes audit 和 `TASKS.md` 回填。

## Sources

- `TASKS.md` `AR1-ISOCONTENT-FOUNDATION`
- `docs/architecture/domain-model.md`
- `docs/architecture/module-dag.md`
- `docs/architecture/artifacts-and-evidence.md`
- `docs/adr/0003-module-ownership-and-fieldbus-core-removal.md`
- `docs/migration/architecture-reset.md`
- `lockwire/core/core.mbt`
- `lockwire/core/stable_digest.mbt`
- `isoproject/workbench_project_document/document.mbt`
- `isoproject/workbench_report/report.mbt`
- `isoproject/workbench_artifact_bundle/bundle.mbt`
- `isoproject/workbench_protocol_monitor/manifest.mbt`
- `fieldbus_core/cia402_scenario_loop/runtime_adapter_manifest.mbt`
- `moon ide doc "@crypto.sha256" "@crypto.SHA256"`，执行于 2026-07-30。
