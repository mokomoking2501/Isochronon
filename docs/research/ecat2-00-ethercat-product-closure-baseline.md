# ECAT2-00 EtherCAT 产品闭环裁决基线研究

## Scope

- Task：把 2026-08-05 已接受的 EtherCAT Q1–Q63 裁决写入规范架构、ADR、迁移计划和可执行任务树。
- Runtime stage：架构与任务 intake；不改变 runtime、provider、CLI、Workbench 或 live operation。
- Evidence class：本地架构、公开接口、实现、历史实机 artifact graph；本任务不产生新硬件证据。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| Lockwire 边界 | `docs/architecture/boundaries.md`、`docs/architecture/real-backend-and-assurance.md` | Lockwire 只拥有 transport/time/order/fault/scenario/trace/backend，不解析 PDO、SDO、WKC、ESI 或 CiA 402。 | Adopt | 与既有模块 DAG、package-boundary oracle 和 AR7 现场路径一致。 |
| stack-owned provider seam | `MoonECAT/isochronon_provider` | `IdentityLinkPort::from_link_session`、`SafeOpPdoLinkPort::from_link_session` 已从 already-open `LinkSession` 驱动 MoonECAT operation。 | Adopt and deepen | 证明唯一生产入口可以沿既有 seam 扩展，无需把 EtherCAT 语义搬入 root。 |
| 当前 SafeOp operation | `MoonECAT/isochronon_provider/safeop_pdo_*` | 固定单从站、SafeOp、只读 TxPDO、LRD、exact mapping/WKC、PreOp cleanup。 | Adopt as historical slice | 适合作为新 full-runtime operation 的 evidence precedent，但不是 OP/RxPDO/DC 通用实现。 |
| AR7M7V hardware graph | `docs/research/ar7m7v-moonecat-safeop-hardware-evidence.md` | fixed “以太网 2”/VT EX CA20，4188 packets，1000/1000 LRD payload/WKC exact，三个 Passed assessment/claim。 | Adopt as scoped evidence | 只支持 link/SafeOp read-only PDO/WKC 三个 atomic scope，不能升级为全局 EtherCAT verified。 |
| MoonECAT protocol/runtime core | `MoonECAT/protocol`、`MoonECAT/mailbox`、`MoonECAT/runtime` | 已有 ESM、PDO、CoE/SDO、FoE/EoE/SoE、DC、scan/validate/run、simulation/HIL/analysis 等广泛 API。 | Reuse selectively | 文件和测试存在只证明 implementation；必须逐项接入唯一 provider operation 并取得相称 evidence。 |
| MoonECAT CLI native surface | `MoonECAT/cmd/main` | help 仍列出 `native-windows-npcap`/`native-linux-raw` 与大量 direct command；实现中多数 native path 已改为 provider-harness pending。 | Reject as production truth | CLI 文字、historical command surface 与最终 `IsoProject → Lockwire → MoonECAT` 路径不一致。 |
| MoonECAT generic replay/fault/timebase/HIL | `MoonECAT/hal/mock`、`MoonECAT/runtime/simulation`、`MoonECAT/runtime/hil` | 同时包含中立 transport recording/replay/fault/timebase 与 EtherCAT VirtualSlave/protocol deviation。 | Split ownership | 中立 mechanics 应收敛到 Lockwire；VirtualSlave 和 EtherCAT 偏差仍由 MoonECAT 拥有。 |
| MoonECAT 旧成熟度文档 | `MoonECAT/docs/ARCHITECTURE.md`、`MoonECAT/project_workflow/08_integrated_roadmap_and_backlog.md` | 多处把 protocol/runtime/CLI 标为 L3 Production 或 L4 complete。 | Reject as current capability authority | 与 AR7M7V 明确未证明 OP/output/DC/multi-slave/reconnect 的边界冲突。 |
| 根任务真相源 | `TASKS.md` 的 `MC1F` 和 AR7 rows | 仍把 MoonECAT live closure 概括为 identity，未完整吸收最终 SafeOp graph，也未承载新 product closure 顺序。 | Replace with ECAT2 tree | 需要一个只含一个 next Open item、其余由依赖解锁的任务族。 |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| 完成定义 | `Base Master Closed`、optional feature pack、scoped evidence 三层 | architecture/status/TASKS | 避免把 code、设备证据、认证压成一个布尔值。 |
| 唯一生产路径 | `IsoProject application → Lockwire LinkSession → MoonECAT provider operation` | CLI/Workbench 共用 application entry | 复用 AR7 已证明的 session/permit/capture/artifact lifecycle。 |
| operation taxonomy | identity、commission、cyclic、diagnose、mailbox 等 typed operation | `MoonECAT/isochronon_provider` | 每个 operation 有独立 effects、budget、result schema 和 assurance scope。 |
| 工程真相 | immutable `EtherCatNetworkPlan` | provider-owned compiler consumes activated project/profile closure | ESI、ENI、project intent 和 online observation 不再争夺 runtime truth。 |
| 周期运行 | compiled process image/datagram/WKC plan | full cyclic provider operation | mapping、offset、schedule、expected WKC 在副作用前进入 digest。 |
| 输出安全 | exact output effect + safe image + explicit arm lifecycle | generic `RunPermit` and MoonECAT policy | 不引入协议私有权限旁路，也不允许进入 OP 就自动驱动设备。 |
| 语义桥 | MoonECAT address/codec facts → profile/Object Contract observation | provider normalization seam | MoonECAT 不拥有 CiA 402 业务状态机，root 不解析 PDO。 |
| evidence | per-scope assessment/claim | existing isoassurance graph | link、identity、mapping、ESM、PDO、WKC、mailbox、DC、timing、recovery 可独立失败。 |

## Risks And Open Questions

- Q1–Q63 已全部接受；本任务没有剩余架构选择。
- OP/RxPDO 会产生物理输出。实现完成不自动授权实跑；live task 必须固定 safe image、effect、机械安全条件和 external oracle。
- 当前只有一个 exact 单从站 SafeOp graph。multi-slave、DC、reconnect、soak 和 output effect 继续保持未验证。
- root 与 nested MoonECAT 是两个 Git repository；任务和提交必须分别闭合，不能把 nested user-dirty `.github/skills` 带入提交。
- 现有 root user changes `isoproject/storage/native/ffi_storage_native.mbt`、`provider_profinet/trace_bridge/bridge.mbt` 和 nested PROFINET work 不属于本任务。
- 并发 `moon ide` 会竞争 `_build/packages.json`；后续 MoonBit IDE/build 命令必须串行。

## Implementation Targets

- `docs/architecture/ethercat-and-moonecat.md`：Q1–Q63 的 normative 落点。
- `docs/adr/0010-ethercat-master-product-closure.md`：接受的不可逆边界和后果。
- `docs/architecture/decision-ledger.md`：按 E01–E10 映射全部问题。
- `docs/migration/architecture-reset.md`：增加 Phase 8 及七阶段依赖。
- `docs/status/current-capabilities.md`：区分当前 SafeOp evidence 与目标产品闭环。
- `TASKS.md`：新增 ECAT2 root task tree，下一项仅 `ECAT2-R1` 为 Open。

## Sources

- `docs/architecture/real-backend-and-assurance.md`, accessed 2026-08-05：Lockwire/MoonECAT owner、SafeOp scoped evidence、permit/capture/verifier lifecycle。
- `docs/research/ar7m7v-moonecat-safeop-hardware-evidence.md`, accessed 2026-08-05：4188 packets、1000/1000 PDO/WKC 和明确 non-claims。
- `MoonECAT/isochronon_provider/pkg.generated.mbti`, accessed 2026-08-05：stack-owned identity/SafeOp operation 与 LinkSession port。
- `MoonECAT/cmd/main`, accessed 2026-08-05：旧 CLI/native handoff surface 和待清理帮助文本。
- `MoonECAT/project_workflow/08_integrated_roadmap_and_backlog.md`, accessed 2026-08-05：历史 L1–L4 成熟度与当前 evidence 冲突。
- `TASKS.md`, accessed 2026-08-05：现有 AR7/MC1F/E5/D57V/M7 状态和 root task routing。
