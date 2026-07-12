# E5C6 工程工作台项目文档生命周期研究

## 范围
- 任务：把 E2 `parse_iso_project_text` / `lint_ingested_project` 接入 native workbench，形成 project document preview、lint inspection、digest-bound activate、project-dependent read-model reset 与 browser lifecycle。
- 运行阶段：engineering/project management；不进入 DCP、Endpoint Mapper、Connect、PrmEnd、AppReady、RT、alarm、release 或 EtherCAT mailbox/DC，不执行 live provider。
- 证据类别：本地架构、本地 MoonBit 实现、本机 sibling `profinet` 前端参考、native HTTP/browser smoke。
- 非目标：不读取任意 server filesystem path，不热下载控制程序，不保留或迁移旧 runtime evidence，不打开 NIC，不扫描设备，不生成 pcap/tshark、真实 timing、设备或板级 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 架构 engineering/runtime 边界 | `docs/Isochronon-architecture.md` §5.1、§5.5 | engineering 工件与 runtime truth 分离；操作员配置走 runtime parse，编译期器件表才走 codegen。 | 采纳 | project document 是 operator engineering input；activate 只能重建 configured/read-model state，不能声称 runtime 已运行。 |
| E1 typed project | `isoproject/IsoProject.mbt` | `IsoProject` 聚合 device tree、applications、tasks、library/provider registry、runtime profiles；字段公开且数组可变，`lint()` 检查 binding。 | 采纳并加 defensive copy | document store 必须保存 typed project，而不是另造第二套模型；返回 current/preview 时不能让外部数组 mutation 污染 store。 |
| E2 ingest/lint | `isoproject/ingest/ingest.mbt`、`ingest_test.mbt` | JSON 与 YAML-like 子集都能解析到同一 typed fixture；`lint_ingested_project` 在 E1 lint 上增加 duplicate id 检查。YAML-like 行格式用 comma/pipe 分隔，不提供通用 escaping。 | 采纳 parser/lint，拒绝 YAML-like 作为 canonical output | preview 接受两种输入；current editor 文本用固定字段顺序的 canonical JSON，避免 comma/pipe round-trip 歧义。 |
| E5C1 read model | `isoproject/workbench_view/view.mbt` | project tree/tasks 每次由传入 `IsoProject` 投影；当前 backend helper 却固定调用 `iso_project_fixture()`。 | 采纳 projection，替换 composition root | activate 后 GET tree/tasks 应从 current document store 投影，不应继续返回编译期 fixture。 |
| E5C3A runtime store | `isoproject/workbench_runtime/runtime.mbt` | store 私有持有 project；constructor 生成 sequence=0 的 configured/not-observed snapshot、空 diagnostics/evidence。 | 采纳 reset 语义 | activate 创建新 store 即可保证旧 source/session/sequence/diagnostics/evidence 不迁移。 |
| E5C4 contract monitor | `isoproject/workbench_contract_monitor/monitor.mbt` | axis registry 固定，但 `asset_configured` 由 project 是否登记 `axis-object-contracts` 决定；constructor 生成 monitor_sequence=0。 | 采纳 | 通用工程仍可查看 registry，但未登记 asset 时 ingest 明确 validation-error，不伪装 contract monitoring 可用。 |
| E5C3B1 runner | `isoproject/workbench_runner/{runner,types}.mbt` | store 只把“恰有 `fast-cycle` task”记为 compatible；session id/stream cursor 当前不含 project revision；backend task slot 在 completed callback 后仍可能保留。 | 扩展 | runner resource 要公开 compatibility/project revision；session/event/page/gap/cursor 都绑定 revision；task slot 以 session identity 清理，activate 拒绝 active callback。 |
| Backend composition | `isoproject/workbench_backend/server.mbt` | `main` 分别创建 fixture/runtime/contract/runner store 并按值传给 handler；runner async closure 捕获这些 store；project tree/tasks helper仍重新取 fixture。 | 重构为单一 project state owner | project current 与四个 dependent store 必须在同一 backend state 内同步替换；runner active 时不允许 activate。 |
| Workbench browser | `isoproject/workbench_backend/frontend.mbt` | 当前只读 project tree，无 document draft/preview/activate；runner reconnect 只按 session id 判断 cursor reset。 | 扩展 | 增加 drawer/panel、textarea、file picker、preview/lint/activate；project revision 变化先断开旧 stream 并清空 cursor/journal。 |
| 本机 PROFINET 前后端构架 | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，`moon.work`、`profinet_master_backend/shared/{contract,validation}.mbt`、`server/{main.mbt,api.hurl}`、`profinet_master_frontend/app/{moon.pkg,main.mbt,profile_storage.mbt}` | workspace 分为 core/backend/frontend；target-independent `shared` 同时被 native server 与 JS frontend 导入，统一 request/response/validation；`api.hurl` 对 REST、validation gate 与 offline behavior 做黑盒断言。Profile UI 另用 `FileReader`、editable draft、显式 Load。该 checkout 无 `origin` remote。 | 构架模式后续采纳；本轮只采纳已有 E5 backend 内的 typed owner + file/text/edit/activate lifecycle | 用户裁决先闭合现有 E5C6，后续 E5C7 再迁移 shared contract/frontend package 与 Hurl gate；本轮不临时拆大 frontend。拒绝 localStorage 作为 server current truth。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Package owner | `mokomoking2501/isoproject/workbench_project_document` | backend composition + target-independent tests | parse/preview/digest/current revision 属于 workbench engineering orchestration，不应放进通用 E2 parser 或 native HTTP main。 |
| Current resource | `WorkbenchProjectDocumentResource` | `GET /api/project/document` | 返回 project revision、canonical digest/text、format、summary、runner compatibility 与 fixed no-live/reset provenance。 |
| Preview | `WorkbenchProjectDocumentStore::preview(text)` | `POST /api/project/document/preview`，`text/plain` | 最大 64 KiB；backend 先检查 Content-Length，再最多读取 capacity+1 bytes，chunked/缺长度请求同样不会无界物化；每次 attempt 单调 preview sequence；区分 `too-large`/`parse-error`/`lint-invalid`/`preview-ready`，任何失败不改 current。 |
| Canonical form | fixed-order canonical JSON + deterministic `SimDigest` | current resource、preview、activate request | entity 与 set-like id array 按 id/text 排序，固定字段顺序和 JSON escaping；digest 用 state+event count 标识同一 canonical typed project，不把它描述为 cryptographic signature。 |
| Activation | `WorkbenchProjectActivateRequest{preview_sequence,preview_digest}` + outcome | `POST /api/project/document/activate` | 只接受 latest ready preview exact match；no preview/stale/digest mismatch/runner active 分离；成功后 revision +1 并返回 typed project 给 backend 重建 stores。 |
| Backend state | private `WorkbenchBackendProjectState` | 所有 project/runtime/contract/runner routes | 同时持 document/runtime/contract/runner store；activate 在无 `await` 的单个 handler turn 内 cancel stale terminal slot、替换四 store，避免半新半旧响应。 |
| Runner epoch | `project_revision` in store/session/resource/event/page/gap | start request、REST resource、WebSocket `revision` query | 同 project id 再激活也不会复用旧 session/cursor；backend revision mismatch 返回 409，browser revision 改变先断开与清空。 |
| Runner slot | private `{session_id,project_revision,active,task}` handle | backend start/stop/activate | starting/running 或 active token=true 时拒绝 activate；async closure `defer` 只清理 identity 仍匹配的自身 slot，terminal stale inactive slot 在 activate 前 cancel/clear，防止旧 callback 清除后续 session。 |
| Browser lifecycle | Project document panel + file picker + preview/lint + activate | existing same-origin JS | file picker 在 browser 内读 text，不向 server 发送 path；preview 不改 tree；activate success 后原子 refresh document/tree/tasks/runtime/contract/runner。 |

## 状态与不变量
- 初始 typed fixture 是 revision 1，canonical format=`json`，preview sequence=0；GET 不改变任何 sequence。
- preview attempt 每次 sequence +1；HTTP handler 对已声明超限请求零 body read，对未知/chunked body 最多读取 65,537 bytes 后拒绝；只有 parsed project 与 bounded lint projection 存在时才产生 digest。最多返回 64 个 issue，并公开 retained/dropped count。
- `preview-ready` 必须 lint pass；`lint-invalid` 可显示 summary/issues但 `activation_ready=false`；parse/size error 不保留可激活 project。
- activate request 必须匹配 latest preview sequence、digest 与 preview base revision；成功清除 preview candidate并把 current revision +1。
- backend activation 前 runner resource 不得是 starting/running，task handle 的 active token 必须为 false；terminal stale inactive slot 先 cancel/clear，随后替换 stores。旧 project runtime/contract/runner 对象不复制到新 state。
- runner `project_revision` 在进程内单调；session id 含 revision；event/page/gap 与 WebSocket query revision 全部一致。revision mismatch 不发送旧 event。
- imported project 只有 exactly-one `fast-cycle` task 时 deterministic runner compatible；否则 resource 明确 `compatible_project=false`，start 返回 422。
- 所有 document/preview/activate resource 固定 `server_executes_live_io_now=false`、`server_opens_nic_now=false`、`runtime_observation_verified=false`、`live_evidence_claim=false`。

## 风险与开放问题
- `SimDigest` 不是安全哈希；本任务只用它绑定同一进程内 preview/activate，不能作为签名、供应链或证据 hash。未来持久化/远程协作需单独引入 cryptographic digest。
- `IsoProject` 含可变 Array，store 必须 deep-copy；仅复制顶层 struct 会让测试或 caller 污染 current。
- activate 时重建 store 会有意丢弃旧 unverified runtime/diagnostic/evidence；这是防止跨工程污染的要求，不是数据迁移。
- E5C4 当前只有 axis registry；非 axis project 会显示 asset 未配置并拒绝 monitor ingest。本任务不发明动态 contract plugin registry。
- browser file picker 可读取用户明确选择的本地文件内容，但 server 不接收 path，也不主动读取 filesystem。
- active provider/live session 不在本任务内；真实 hot download、provider reconnect 与现场 evidence 继续由 E5C3B2/E5V 承接。

## 实现目标
- `isoproject/workbench_project_document/{moon.pkg,types.mbt,document.mbt,document_wbtest.mbt}`：bounded preview、canonical JSON/digest、deep copy、current/activate state machine。
- `isoproject/workbench_runner/{types,runner}.mbt`：project revision、compatibility、revision-bound session/event/page/gap 与 tests。
- `isoproject/workbench_backend/{moon.pkg,server,frontend,server_wbtest}.mbt`：project state owner、三条 API、runner task identity/active slot gate、document UI 与 regression tests。
- `scripts/workbench-backend-api-smoke.ps1`：Content-Length/chunked bounded preview、error/lint/ready、stale/mismatch、activate reset、same-id revision、different-id resource replacement、runner incompatibility、cleanup。
- `isoproject/README.mbt.md`、`TASKS.md`：API/operation/trust boundary 与验证回填。

## 来源
- `docs/Isochronon-architecture.md` §5.1/§5.5，访问日期 2026-07-10：engineering/runtime 分离、operator configuration runtime parse。
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-10：project management、headless model 与 workbench 后置边界。
- `isoproject/IsoProject.mbt`、`isoproject/ingest/{ingest,ingest_test}.mbt`，访问日期 2026-07-10：typed model、JSON/YAML-like parser、lint 与 fixture equivalence。
- `isoproject/workbench_view/view.mbt`、`workbench_runtime/runtime.mbt`、`workbench_contract_monitor/monitor.mbt`、`workbench_runner/{runner,types}.mbt`、`workbench_backend/{server,frontend}.mbt`，访问日期 2026-07-10：current project-dependent state 与 runner cursor lifecycle。
- 本机 sibling `C:\Users\afate\profinet`，commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，无 `origin` remote，访问日期 2026-07-10：已检查 `moon.work`、`profinet_master_backend/shared/{moon.pkg,contract.mbt,validation.mbt}`、`server/{moon.pkg,main.mbt,api.hurl}`、`profinet_master_frontend/app/{moon.pkg,main.mbt,profile_storage.mbt}`；shared contract + backend/frontend workspace + Hurl gate 延后 E5C7，FileReader/text draft/explicit load UX 本轮采纳。
