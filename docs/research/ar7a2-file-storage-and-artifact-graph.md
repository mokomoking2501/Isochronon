# AR7A2 文件存储与 Artifact Graph 研究

## 范围

- 任务：在现有 `ProjectRevisionStore`、`RunJournalStore`、`ArtifactStore` 三个领域持久端口上实现基本文件系统适配器。
- 输入：`docs/architecture/project-activation.md`、`docs/architecture/artifacts-and-evidence.md`、AR7A1 scoped assurance contract 与当前 `isoproject/storage`/Workbench 实现。
- 非目标：不新增第四个领域存储端口，不引入 SQLite 权威状态，不恢复 live session，不打开 NIC/capture，不连接设备，不产生 claim 或 live/device evidence。

## Existing Implementation Survey

| 当前面 | 代码事实 | 采用/问题 |
| --- | --- | --- |
| 三个持久端口 | `isoproject/storage/storage.mbt` 已公开 `ProjectRevisionStore`、`RunJournalStore`、`ArtifactStore`，package-boundary oracle 固定其数量。 | 保留恰好三个端口；文件系统只作为 adapter capability，不成为领域 truth。 |
| Project revision | 当前 project store 只保存 `ProjectRevisionPin + ProjectDocument`。 | 不足以证明 exact selected dependency closure 和 composition pin；持久单元改为 immutable `ProjectRevisionRecord`。 |
| Journal | 当前 in-memory journal 已拒绝 gap、同 sequence 冲突、pin 切换和 terminal 后追加。 | 保留语义；持久格式增加逐记录 checksum frame，partial/corrupt suffix 不得变成可见事件。 |
| Terminal commit | `commit_terminal_artifact` 在两个 in-memory adapter 上先 preflight、后同时写入。 | 文件 adapter 必须在既有 journal/artifact truth 上提供等价 staged unit-of-work，不能发明 transaction domain port。 |
| Artifact | 当前 `StoredArtifact` 只保存 terminal bundle，没有 blob/assessment/claim/disposition graph、claim pin、完整性解析或 GC。 | 扩展 `ArtifactStore` 所拥有的 content-addressed graph；bundle 仍是唯一 run truth，pcap/assessment/claim 是被引用的独立 node。 |
| Assurance | AR7A1 的 grant derivation消费已经受信的 atomic claim，但当前 storage 没有证明 claim 引用的 artifact/blob 都可读且未损坏。 | storage 提供 fail-closed claim graph resolution；application 只有在解析成功后才可把 claim 交给 grant gate。 |
| 文件 API | 同步 `moonbitlang/x/fs` 没有 fsync/rename contract；async fs 有 sync/rename，但与当前同步领域端口不匹配。 | 不把某个 host API 泄漏到领域端口；定义最小同步 filesystem capability，并要求显式 `flush`。native/embedded adapter 各自承担真实 durability。 |
| Workbench | 当前 application 直接持有三个 in-memory store，并在激活后保存 document、运行结束时提交 terminal bundle。 | 迁移为 record 保存和 stored-record promotion gate；本任务仍保持默认 no-live in-memory composition。 |

## Abstraction And Interface Proposal

### `ProjectRevisionRecord`

`ProjectRevisionRecord` 由 canonical `ProjectDocument + ActivatedProjectRevision` 构造，固定：

- typed `ProjectRevisionPin`；
- canonical project JSON；
- composition generation/digest；
- inspection 实际消费的 object-contract/protocol/profile/provider-manifest dependency closure，按 kind/requirement/identity/revision/digest 排序。

record 使用独立 schema/version、canonical JSON 和 domain-separated digest。`ProjectRevisionStore` 只保存/读取 record。`promote_stored_runnable_revision` 在调用 activation promotion 前先读取 exact record，并比较 revision pin、composition pin 和 selected closure；缺失或漂移均 fail closed。

### Artifact graph

`ArtifactStore` 保存闭集 `RunArtifact | EvidenceBlob | AssuranceAssessment | VerificationClaim | ClaimDisposition`。每个 node 保存 declared content digest、canonical payload、排序且无重复的强引用，以及 run artifact 专属 runnable pin。storage frame 另带独立 checksum，因此即使 storage 不拥有 payload 的领域 digest codec，也能检测 bit corruption。

- claim graph resolution 从 `VerificationClaim` root 做有界、确定性遍历；missing、quarantined 或 checksum-corrupt node 立即失败，调用方不能产生新 grant。
- claim pin 是 `ArtifactStore` 内 append-only root metadata；GC 自动保留 pinned claim 的传递闭包。
- terminal `RunArtifact` 是 journal 原子提交的一半并作为永久 root，GC 不得破坏 terminal journal/artifact pair。
- 未 pin 且不被 run artifact/显式 retention root 强引用的 assessment/claim/blob/disposition 才可回收。

### 文件事务与恢复

文件 adapter 使用 log-structured immutable transaction：

1. 对每个 typed part 生成 checksum frame；
2. 写入 `staging/<transaction-digest>/<part>`；
3. 对每个 staged part 显式 `flush`；
4. 最后写入并 `flush` checksum-framed `commits/<transaction-digest>` marker；
5. reader 只投影视为完整且 checksum 正确的 commit。

transaction digest 由 canonical manifest 计算，声明顺序不影响 identity。atomic rename 可由具体 adapter 优化，但不是正确性前提。崩溃后，无 marker 的 staging 只报告 abandoned，不可见；marker/part partial 或 checksum mismatch 进入 quarantine。recovery 只审计并重建 projection，不恢复 live session，也不为 non-terminal journal 自动生成 terminal artifact。

### 文件系统 capability

`StorageFileSystem` 只暴露 bounded relative-key `write/read/list/remove/flush`，属于文件 adapter 的基础设施 capability，不是第四个领域持久端口。contract 规定 defensive copy、prefix-bounded enumeration、显式 durability point、错误 fail closed 和不允许路径穿越。

- `MemoryStorageFileSystem` 提供 durable snapshot、power-cut/failure injection、corruption/truncation，作为 all-target embedded/basic-filesystem contract fixture。
- native directory adapter 使用同一 capability 和实际 file flush，证明 host filesystem consumer；具体目录只是 composition input，不能由 project document 任意路径选择。

### 运行与 GC 边界

文件 storage 显式记录进程内 active-run guard。任何 running session 都拒绝 GC；recovery 只返回 non-terminal session 列表并保持其停止状态。AR7B3 才负责把 permit consumption、run lifecycle 和异常后的 `Incomplete` bundle 编排到真实 application flow。

普通 `RunJournalStore::append` 只接受 non-terminal entry；terminal entry 只能通过
adapter 的 journal + `RunArtifact` 原子提交入口写入，避免公开端口绕过 unit-of-work。
commit marker 解码后还必须验证 operation 对应的 exact attributes/parts，并把 marker
identity 与 project record、journal entry、artifact node payload 交叉比较。自洽但语义错配
的 marker 同样进入 quarantine，不能成为 read projection。

## 验证计划

- canonical record codec、closure/composition mismatch、声明顺序稳定、defensive copy；
- checksum frame tamper、partial write、commit-before/after power cut、terminal pair 原子性与幂等；
- missing/corrupt/quarantined blob 阻止 claim graph resolution；claim pin 阻止 GC；active run 拒绝 GC；
- recovery 报告 abandoned staging 和 non-terminal sessions，但不自动恢复 live；
- 同一 filesystem contract 覆盖 embedded memory fixture 与 native host directory adapter；
- `compat/isoproject_activation_consumer` 从公开 `.mbti` 保存 record、执行 stored-record promotion 和 artifact graph gate；
- `moon check --target all`、targeted/all tests、`moon fmt`、`moon info`、package boundary、Markdown links 与 `git diff --check`。

## 实现与审计结果

实现完成：`isoproject/storage` 现在仍只拥有三个 domain store，并新增
infrastructure-only `StorageFileSystem`、all-target power-cut memory adapter、native host
directory adapter、immutable `ProjectRevisionRecord`、checksum-framed log transaction、
closed artifact graph、recovery/quarantine 与 pin-aware GC。Workbench 在保存/替换工程时
写入 exact record，start 前经过 persisted closure promotion gate；external consumer 从公开
`.mbti` 完成 reboot 后 record load、promotion、claim graph resolution/pin/GC。

fresh-eyes audit 首轮发现并修复：package-boundary 尚未识别 infrastructure capability；
第二轮发现并修复普通 journal append 可绕过 terminal atomic pair；第三轮收紧
operation-specific marker schema、marker/payload identity、65,536-entry listing bound，以及
native path formatting、32-level recursion 和 symlink/reparse enumeration fail-closed。最终
Critical/High/Medium/Low 均为 0，audit/review `PASS`。

验证结果：

- `moon check --target all`：`PASS`，仅 nested user-dirty MoonECAT/PROFINET 源码既有
  52 warnings，0 errors；
- `moon test --target all`：wasm `2969/2969`、wasm-gc `2969/2969`、JS
  `2970/2970`、native `3113/3113`；
- `moon test isoproject/storage --target all`：四目标各 `18/18`；
- `moon test isoproject/storage/native --target native`：`1/1`；
- external `compat/isoproject_activation_consumer`：wasm/wasm-gc/JS 各 `66/66`、
  native `67/67`；
- package-boundary unit 四目标各 `22/22`，script oracle `PASS`：82 packages、恰好
  3 个 persistent domain traits、native-stub/dependency/public-interface 违规均为 0；
- Workbench localhost lifecycle port 8996：Hurl `20/20`、typed client、frontend bundle、
  host composition、server stop 均 `PASS`；deterministic gzip `58050` bytes，SHA-256
  `c433474b8b2b20d471d4ced98d7916705865ce198988ebad3385b6c4698a04a8`；
- `moon info`、changed Markdown relative links、`moon fmt --check`、
  `git diff --check` 均 `PASS`。

本任务没有打开 NIC、启动 capture、发送 frame、连接设备、恢复 live session、生成真实
claim 或声称 timing/device/live evidence。AR7B1/B2/M1/M2 与 AR7V 继续承担后续
backend/capture/provider/live 闭环。

## 来源

- [项目检查与激活](../architecture/project-activation.md)
- [工件、证据与授权](../architecture/artifacts-and-evidence.md)
- [AR7 真实 Backend 与 Assurance 裁决基线](ar7-real-backend-assurance-decision-baseline.md)
- [AR7A1 Scoped Assurance Contract 研究](ar7a1-scoped-assurance-contract.md)
- `isoproject/storage/{storage,storage_wbtest}.mbt`
- `isoproject/activation/{inspection,activation,catalog}.mbt`
- `workbench_server/application/application.mbt`
- `compat/isoproject_activation_consumer/consumer.mbt`
