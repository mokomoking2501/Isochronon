# ECAT2-V1C1 Profile Effect Oracle 契约研究

## 范围

- 任务：按owner拆分`ECAT2-V1C-GUARDED-LIVE-ENTRY-VERIFIER-ORACLE`，先实现profile-owned safe-output effect-oracle契约。
- 运行阶段：运行后的独立effect observation；本任务不创建`LinkSession`、不打开Npcap、不启动`dumpcap`、不发送EtherCAT frame，也不签发assessment/claim。
- 证据类别：本地架构、current MoonBit public interface、历史live composition与deterministic test。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| V1任务树 | `docs/research/ecat2-v1p-live-readiness-and-task-tree.md` | V1C必须组合guarded live entry、independent verifier和profile-owned effect oracle；只有V1V执行fresh hardware。 | 采纳 | 这是已接受的交付顺序，并保留默认dry-run。 |
| scope owner计划 | `docs/research/ecat2-v1a0-live-assurance-scope-owner-plan.md` | `cia402.safe-output-effect`属于profile/application owner，不能只凭provider artifact或pcap判Passed。 | 采纳 | V1C1必须把该package ownership和negative gate固化进类型。 |
| root scope计划 | `workbench_server/composition/moonecat_full_run_assurance.mbt` | exact nine-scope plan已包含CiA 402 effect scope，no-live verification保持`Incomplete`。 | 采纳 | 新port为既有exact scope提供future evidence，不增加或删除scope。 |
| profile package | `profile_cia402/profile_cia402.mbt`、`profile_cia402/manifest.mbt` | 已拥有CiA 402 state、Object Contract、profile manifest和effect assurance operation identity，但没有oracle identity/request/observation/port。 | 扩展 | 缺失的owner seam应在此处，而不在Lockwire或MoonECAT。 |
| provider full-run evidence | `MoonECAT/isochronon_provider/full_run_evidence.mbt` | 记录safe output image、ESM/PDO/WKC/CoE/DC facts，同时`physical_output_verified`固定false。 | 采纳边界 | V1C verifier可join协议证据，但不能把它当physical-effect oracle。 |
| AR7V verifier | `workbench_server/ar7v/independent_ports.mbt` | 使用独立fixed executable执行assessment和signing。 | 后续采纳 | V1C4复用process separation；V1C1只定义profile-owned evidence input。 |
| generic VerificationRun | `isoproject/verification_run/application.mbt` | verifier接收terminal bundle并产生assessment；persistence和claim保持generic。 | 采纳 | profile oracle契约不需要修改generic VerificationRun API。 |

## 抽象与接口提案

| 关注点 | 提议抽象 | 调用面 | 适配原因 |
| --- | --- | --- | --- |
| oracle deployment identity | `Cia402EffectOracleIdentity`固定closed evidence class、supported effect、revision和exact binding digest | composition-owned V1C launch | pin external observation mechanism，同时不把EtherCAT或Lockwire依赖带入profile。 |
| expected physical effect | `Cia402SafeOutputEffectExpectation` | safety manifest与verifier | 绑定axis、profile manifest、safe-image digest、expected effect和oracle identity。 |
| per-run request | `Cia402SafeOutputEffectOracleRequest` | V1C verifier到profile oracle | observation前join session/runnable/program/safety-manifest/expectation、exact clock domain和fresh window。 |
| observation/result | `Cia402SafeOutputEffectObservation` + `Cia402EffectOracleEvidence` + `Cia402SafeOutputEffectOracleResult` | oracle到V1C operation/verifier | 返回strict reopen、canonical bounded的`confirmed`/`contradicted`/`not-observed` observation，并要求exact external evidence payload join，避免dangling digest。 |
| port | `Cia402SafeOutputEffectOraclePort` | injected V1C composition | implementation可替换，effect semantics仍由profile拥有。 |
| negative trust boundary | `TransportEvidenceOnly`可表达但永远不能physical-effect-pass eligible | verifier decision | TxPDO/provider/pcap facts可保留诊断价值，但不能变成physical-effect proof。 |

## V1C依赖拆分

1. `V1C1`：profile-owned oracle contract和negative trust boundary。
2. `V1C2`：root-owned immutable mechanical safety manifest、exact safe-image join和one-time execute guard；默认dry-run。
3. `V1C3`：future fresh V1B target上的native VerificationRun composition、deferred `LinkSession` open、terminal前oracle observation/external evidence bundle join、dumpcap和file CAS。
4. `V1C4`：independent full-run verifier/issuer、closed CLI与server-owned Workbench launch registration。

拆分依据是public owner和lifecycle dependency。四个任务共同保留原V1C的全部deliverable；V1V仍是唯一fresh hardware execution任务。

## 风险与开放问题

- profile oracle contract不证明oracle deployment已经存在；V1V仍需exact external sensor或hardwired feedback binding及fresh evidence。
- `TransportEvidenceOnly`可以产生canonical diagnostic observation，但V1C verifier必须保持effect assessment为`Incomplete`或`Failed`，不得签发physical-effect claim。
- `NoObservedMotion`只接受independent physical sensor；`DriveDisabledFeedback`只接受independent hardwired feedback；cross-class claim在request形成前即被拒绝。
- safety-manifest truth和one-time execution authority仍是root/deployment concern，不进入`profile_cia402`。
- 两个DC register scope仍保留在exact expected set并等待V2；V1C不得删除它们以换取全绿。

## 实现目标

- `profile_cia402/effect_oracle.mbt`：public identity、expectation、request、observation/evidence/result和port。
- `profile_cia402/effect_oracle_reopen.mbt`：strict bounded parser与byte-exact、digest-pinned reopen。
- `profile_cia402/effect_oracle_test.mbt`：reopen/tamper、fresh clock window、bounded validation、external/transport eligibility和port覆盖。
- `profile_cia402/moon.pkg`：canonical parser需要的UTF-8与decimal parse import。
- `docs/architecture/ethercat-and-moonecat.md`：记录V1C owner split和V1C1 boundary。
- `TASKS.md`：将V1C展开为四项dependency tree，并仅在audit/validation后关闭V1C1。

## 实现与验证

- public contract已实现identity、expectation、fresh clock-window request、observation、64 KiB bounded external evidence、joined result与replaceable port；所有persisted component均支持digest-pinned byte-exact reopen。
- negative coverage拒绝invalid identity/digest、cross-class effect、missing/mismatched evidence、pre-run/stale instant、deadline overflow与tampered canonical bytes；`TransportEvidenceOnly`即使confirmed也不能physical-effect-pass eligible。
- fresh-eyes audit先发现并修复2项High（stale/clock ambiguity、dangling evidence可判eligible）、2项Medium（write-only canonical、effect/class未join）和1项Low（新文件过大），最终`PASS`且无未解决项。
- `moon fmt --check profile_cia402`、`moon info profile_cia402`与public `.mbti` review通过；profile四目标测试各`7/7`，targeted +73只有20个既有warning/0 error。
- workspace `moon check --target all`为148个既有warning/0 error；`moon test --target all`为wasm`1601/1601`、wasm-gc`1601/1601`、JS`1602/1602`、native`1639/1639`。
- package boundary为95 packages、222 Lockwire/IsoProject sources、54 required interfaces且全部violation为0；research source paths与`git diff --check`通过。
- 本任务未改变HTTP/frontend，Hurl/lifecycle/browser不适用；未打开NIC/capture/device，未创建permit/assessment/claim或live/output/timing evidence。

## 来源

- `TASKS.md` V1C/V1V，访问日期2026-08-26：accepted software/live boundary与blocker。
- `docs/architecture/ethercat-and-moonecat.md`，访问日期2026-08-26：safe image、mechanical safety与output-oracle gate。
- `docs/research/ecat2-v1p-live-readiness-and-task-tree.md`，访问日期2026-08-26：V1 delivery order与default dry-run。
- `docs/research/ecat2-v1a0-live-assurance-scope-owner-plan.md`，访问日期2026-08-26：exact scope ownership与negative self-verification rule。
- `profile_cia402/profile_cia402.mbt`、`profile_cia402/manifest.mbt`，访问日期2026-08-26：current profile public surface。
- `MoonECAT/isochronon_provider/full_run_evidence.mbt`，访问日期2026-08-26：provider evidence facts与fixed-false physical-output boundary。
- `isoproject/verification_run/application.mbt`，访问日期2026-08-26：generic verifier/claim lifecycle。
