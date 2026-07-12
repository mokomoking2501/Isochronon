# E5C7 工程工作台共享契约与 Hurl 门禁研究

## 范围

- 任务：把 workbench 浏览器与 native backend 共用的 route、response schema、request shape 和写请求 DTO 收口为 target-independent shared contract，并增加 stateful Hurl 黑盒 API gate。
- 运行阶段：engineering/workbench HTTP control plane；不进入 DCP、Endpoint Mapper、Connect、PrmEnd、AppReady、RT、alarm、release 或 EtherCAT mailbox/DC，不执行 live provider。
- 证据类别：本地架构、本地 MoonBit 实现、本机 sibling `profinet` 参考、本机 Hurl 8.0.1、native localhost HTTP。
- 非目标：本轮不把现有 UI 改写为新的组件框架，不接 Lockwire/MoonECAT/PROFINET runtime producer，不打开 NIC，不扫描设备，不生成 pcap/tshark、真实 timing、设备或板级 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E5C6 backend | `isoproject/workbench_backend/{server,frontend}.mbt` | native server 与 embedded browser JS 分别手写 `/api/*` path、`isoproject.workbench.*` schema 和 project activate、runner start、live action request 字段；HTTP white-box/native smoke 已覆盖生命周期，但没有跨 target contract owner。 | 采纳现有状态机，替换重复契约常量 | project/runtime/runner 生命周期已经闭合，不应为构架迁移重写行为；重复 route/schema/request shape 会让前后端独立漂移。 |
| Domain API owner | `isoproject/workbench_project_document/types.mbt`、`workbench_runner/types.mbt`、`workbench_view/live_action.mbt` | 三个浏览器写请求 DTO 分散在 feature package；各自提供 `FromJson` / `ToJson`，backend 再调用 feature parser。 | 请求 DTO 下沉 shared，domain response 保留原 owner | 请求 wire shape 是跨 target API contract；project/runner/live response 的业务状态机仍由各 feature package 所有，避免 shared 反向依赖高层 store。 |
| Browser transport | `isoproject/workbench_backend/frontend.mbt` | `fetchResource(path, schema)` 的调用点重复传 path/schema；写请求用 JS object literal；WebSocket event/gap schema 也写死。 | 改为 shared manifest 驱动 | 当前 UI 可继续使用原生 JS，但 route/schema/request field set 应来自同一 MoonBit contract manifest。 |
| 本机 PROFINET workspace | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，`moon.work`、`profinet_master_backend/shared/{contract,validation}.mbt`、`profinet_master_backend/server/main.mbt`、`profinet_master_frontend/app/{moon.pkg,main.mbt}` | core/backend/frontend 为独立 workspace member；backend `shared` 同时被 native server 与 JS frontend 导入；request/response DTO、`FromJson`/`ToJson` 与 validators 只有一个编译期 owner。该 checkout 无 `origin` remote。 | 采纳 shared + dual-target consumer 模式 | 与用户对“参考 profinet”的澄清一致；不复制其 PROFINET resource 类型或 Rabbita UI 框架。 |
| 本机 PROFINET Hurl | `C:\Users\afate\profinet\profinet_master_backend/server/api.hurl`、根 `Makefile` | 单个 stateful Hurl 文件覆盖资源 GET、live gate、validation、malformed JSON、stream conflict；wrapper 负责 build、server lifecycle 与 Hurl 调用。 | 采纳黑盒职责分工 | Hurl 适合断言 HTTP status/header/JSONPath；进程清理、WebSocket 多 consumer 与 Npcap 条件探测继续由 PowerShell 承担。 |
| Hurl 8.0.1 本机文档 | `C:\Program Files\hurl\README.md` 的 JSON/file body、capture/assert 与 `--file-root` 说明 | Hurl 可用 `file,<name>;` 发送生成的 65,537-byte body，并可在同一文件 capture JSONPath 变量供后续请求使用。 | 采纳 | 能真实覆盖 413 bounded body 与 preview digest-bound activation，无需把大 fixture 提交进仓库。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Shared owner | `mokomoking2501/isoproject/workbench_shared` | native backend、JS frontend contract member、unit tests | package 不依赖 native/http/store，可在 `native`、`js`、`wasm-gc` 编译；只拥有 wire-level endpoint/DTO/validation facts。 |
| Endpoint inventory | `WorkbenchApiEndpoint` + `WorkbenchApiEndpointContract` + manifest | backend dispatch/status gate、browser method/media/status/schema lookup、Hurl inventory assertions | method/path、request media/fields、response schemas、status codes 与 no-live boundary 只维护一次；browser 不手写 `POST`/media，backend 不发送未声明状态。 |
| Shared write DTO | `WorkbenchProjectActivateRequest`、`WorkbenchRunnerStartRequest`、`WorkbenchLiveActionRequest` | browser request builder、backend JSON parser、domain operation | 消除三套 feature-local wire request 定义；domain store 继续验证 current project/revision/session 等状态。 |
| Frontend member | `mokomoking2501/isoproject_workbench_frontend/app` | `moon check/test/build --target js` + backend embed | 作为独立 JS target consumer 导入 `workbench_shared`，把 manifest 与三个 typed DTO serializer 安装到页面；native backend 嵌入该实际编译产物，behavior JS 不再另造 request fields。 |
| Backend adapter | shared route lookup + feature response adapters | `handle_workbench_request` | HTTP method/path 先解析成 typed endpoint enum，再进入现有 state owner；不改变 E5C6 状态机。 |
| Browser bootstrap | `globalThis.IsoProjectWorkbenchApiContract` + `IsoProjectWorkbenchApiRequests` | `/workbench-contract.js` + `/workbench.js` | UI transport 不再散落 path/schema/request field literals；页面调用 JS-target typed serializers，`GET /api/workbench/contract` 可独立检查 manifest。 |
| Hurl gate | `isoproject/workbench_backend/api.hurl` + `scripts/workbench-hurl-api.ps1` | localhost native server | 顺序覆盖 200/202/400/403/409/413/422、revision reset、stale revision、live/no-live；wrapper 总是回收 server。 |

## 风险与开放问题

- Shared contract 只证明 wire shape 和本地 HTTP 行为，不证明真实 provider、设备、frame、pcap/tshark 或现场权限；E5V、D57V、D1V、D2V、R1V 保持原状态。
- 当前 HTML/CSS 和 behavior JS 仍由 backend 包维护，但实际页面先加载独立 JS member 编译并嵌入的 contract/typed request builder bundle；本轮不引入 Rabbita 或重写视图组件。若未来完全拆出 behavior bundle，应继续复用同一 shared contract。
- Hurl 不承担 WebSocket 多 consumer/backpressure、server process cleanup、真实 Npcap inventory 条件断言或客户端故意不完成 body 的 raw-TCP 行为；这些由窄职责 PowerShell smoke 补充。常规 GET、validation、状态矩阵和 stateful revision HTTP gate 不再在 PowerShell 重复。
- `POST /api/project/document/preview` 仍是 bounded `text/plain`，不是 JSON DTO；shared descriptor记录 media type和空 request field set，但不把文档文本包进 JSON。
- Stalled-body 补充同时覆盖两条路径：声明 `Content-Length: 65537` 后不发送 body，以及发送 65,537-byte chunk 后不发送终止块；两者都必须在超时内得到 413、`Connection: close` 与 EOF。

## 实现目标

- `isoproject/workbench_shared/`：endpoint inventory、manifest、共享写请求 DTO、静态 request validation 与跨 target tests。
- `isoproject_workbench_frontend/`：独立 JS target contract consumer 与测试。
- `isoproject/workbench_{project_document,runner,view}/`：改用 shared request DTO，保留原 response/state owner。
- `isoproject/workbench_backend/{server,frontend}.mbt`：typed endpoint dispatch、contract bootstrap 与 manifest-driven browser transport。
- `isoproject/workbench_backend/api.hurl`：stateful HTTP status/revision/live-boundary black-box gate。
- `scripts/workbench-hurl-api.ps1`：build/start/wait/run/stop wrapper 和 oversized body fixture generation。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 shared ownership、Hurl/PowerShell 分工、验证与未完成 live evidence。

## 来源

- `docs/Isochronon-architecture.md`、`docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-10：engineering/runtime、配置/观测与 live evidence 边界。
- `isoproject/workbench_backend/{server,frontend,server_wbtest}.mbt`，访问日期 2026-07-10：当前 route、schema、request 与 native state owner。
- `C:\Users\afate\profinet`，commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，无 `origin` remote，访问日期 2026-07-10：检查 `moon.work`、`profinet_master_backend/shared/{moon.pkg,contract.mbt,validation.mbt,shared_test.mbt}`、`profinet_master_backend/server/{moon.pkg,main.mbt,api.hurl}`、`profinet_master_frontend/{moon.mod,app/moon.pkg,app/main.mbt}`、根 `Makefile` 与 `CLAUDE.md`。
- `C:\Program Files\hurl\README.md`、`hurl 8.0.1`，访问日期 2026-07-10：file body、capture/assert、`--file-root` 与 test mode。
