# AR7B3F 有界多 scope VerificationRun 结果纠偏

## Existing Implementation Survey

- `isoassurance` 已把 `AssuranceAssessment` 与 `VerificationClaim` 定义为单一 `AssuranceScope` 的原子事实；`AssurancePolicy` 通过一组 exact `ClaimRequirement` 组合多个 claim，不存在全局 verified。
- `isoproject/verification_run` 的 frozen bundle 已能同时引用 environment、provider result、Lockwire trace 与 pcapng，但 `VerificationVerifierPort`、`VerificationRunResult` 和 application 后处理只允许一份 assessment/claim，并把 scope 隐式推导为 `target_identity + operation_id + backend_id`。
- `workbench_api.AssuranceProjection` 已使用 assessment/claim 数组，只有第五个 `VerificationRunReadModel` 仍保留 singular 字段；因此错误在 application contract，不应通过 UI 聚合字段掩盖。
- AR7V 首次硬件目标明确要求同一 `inspect-bus-identity` bundle 至少产生 `lockwire.windows-npcap.link-io` 与 `moonecat.inspect-bus-identity` 两个 atomic scope。重复打开 NIC 跑两次会破坏同一 wire/runtime 证据闭包，也不是可接受的替代方案。

## Abstraction And Interface Proposal

- `VerificationRunRequest` 显式持有 1..16 个 `expected_scopes`；constructor defensive copy，按 scope canonical tuple 排序，拒绝 duplicate。声明顺序不改变 request/application 行为。
- `VerificationVerifierPort` 对一个 frozen bundle 返回完整 assessment 数组。application 要求返回集合与 `expected_scopes` exact match，且每个 scope 恰好一次；额外、缺失、重复、policy/verifier/bundle mismatch 全部 fail closed。
- verifier 不可用或返回非法集合时，application 为每个 expected scope 追加一份独立 `Incomplete` assessment。不得产生 aggregate/global assessment，也不得让某个 scope 的 Passed 代替另一个 scope。
- application 按 canonical scope 顺序持久化 assessments；只对每个 Passed assessment 独立调用 issuer、校验并追加 claim。`VerificationRunResult` 暴露 defensive-copy `assessments()`/`claims()` 数组，不保留 singular compatibility alias。
- Workbench Verification read model直接投影 atomic assessment/claim 数组。boundary 要求 scope 唯一、claim 只引用同 scope 的 Passed assessment；仍分别展示 authorization、execution terminal、assessment 与 claim，不合成为绿灯。

## Verification Plan

- application fixtures覆盖两个 scope 的声明顺序无关、完整成功、mixed Passed/Failed、verifier missing/extra/duplicate/reordered、invalid batch replacement、每个 Passed scope恰好一个 claim、defensive copy 与 file/memory graph。
- typed API覆盖多 scope canonical JSON、duplicate/missing claim relation、Incomplete terminal 禁止任一 Passed、unavailable/rejected 空数组。
- 运行 `moon check --target all`、四 target targeted/full tests、`moon fmt`、`moon info`、package boundary、frontend bundle、Hurl lifecycle、Markdown links、`git diff --check`，完成 fresh-eyes audit 后回填本任务并单独提交。

## Implementation Conclusion

- `VerificationRunRequest` 现在强制 1..16 个 expected scopes，scope subject 必须是 content digest；scope tuple 使用显式 UTF-8 byte lexicographic order，constructor defensive copy、排序并拒绝 duplicate。`VerificationRunBundle` 升为 canonical v2，把 verifier identity 与完整 expected scope set 一并冻结。
- `VerificationVerifierPort.assess` 返回 bounded assessment array。application defensive-copy 并规范排序，要求 exact scope set、policy、verifier 与 frozen bundle 全匹配；missing/duplicate/extra/invalid batch 被整体替换为每个 expected scope 一份独立 `Incomplete`，但不改写 execution terminal bundle。
- assessments 先按 canonical scope 顺序分别 append；issuer 只对每个 `Passed` scope 单独调用并追加 claim。`VerificationRunResult` 只公开 defensive `assessments()`/`claims()`，singular API 已直接删除。
- Verification read model breaking 升为 `isochronon.workbench.verification-run.v2`，使用专属 `VerificationAssessmentView` 与既有 claim view 的数组；typed boundary 拒绝无序、重复、超过 16、Incomplete terminal 上的 Passed、没有同 scope Passed assessment 的 claim。Artifact v2 的既有 `AssuranceAssessmentView` 未被修改。

## Audit And Validation

- fresh-eyes audit 最终 `PASS`，Critical/High/Medium/Low 均为 0。审计期间修复两个问题：scope subject 原先未收紧为 digest；复用 Artifact `AssuranceAssessmentView` 会造成未提升 Artifact schema 的 JSON churn，已改成 Verification v2 专属 DTO。
- `moon check --target all` PASS（nested 既有 52 warnings、0 errors）；workspace tests wasm/wasm-gc `3030/3030`、JS `3031/3031`、native `3177/3177`。`isoproject/verification_run` 四目标各 `23/23`，`workbench_api` 四目标各 `8/8`，`workbench_server/application` wasm/native 各 `3/3`，frontend JS `1/1`。
- package boundary PASS（82 packages、218 Lockwire/IsoProject sources、0 violations）；native stub catalog PASS（31 modules/49 C files）；provider composition PASS（2 providers、`executes_live_io=false`）。localhost lifecycle port 8999 PASS：Hurl `21/21`、typed client 5 routes、frontend gzip `62360` bytes/SHA-256 `3b600e32c9bdbf4767dbd7ba3b497d6831a9ffb203baa65952fd3726d3b5a049`、server stopped。
- `moon fmt --check`、`moon info` public surface、relative Markdown links、retired singular API scan 与 `git diff --check` PASS。

## Evidence Boundary

本纠偏任务只改变 no-live application/typed projection。它不打开 NIC、不启动 capture、不发送 frame、不连接从站、不运行现场 verifier、不生成 accepted hardware claim；AR7V 的 Blocked 状态必须保留到 concrete composition 与现场 run 完成。
