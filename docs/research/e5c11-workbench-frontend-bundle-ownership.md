# E5C11 工程工作台前端产物所有权研究

## 范围

- 任务：将 workbench 完整 DOM/CSS/behavior 从 `mokomoking2501/isoproject/workbench_backend` 迁入 `mokomoking2501/isoproject_workbench_frontend/app`，使 JS member 成为页面行为与 shared contract 的单一编译产物 owner，native backend 只提供 thin shell、gzip bundle 与 API。
- 运行阶段：engineering/workbench HTTP control plane 与静态前端交付；不进入 DCP、Endpoint Mapper、Connect、PrmEnd、AppReady、RT、alarm 或 release 协议阶段。
- 证据类别：本地源码、本机 sibling PROFINET 工作区、MoonBit JS/native 构建、Node、Hurl、localhost lifecycle 与可用时的 browser 交互。
- 非目标：不改写 E5C1-E5C10 的 UI 状态机，不引入 Rabbita 或新组件框架，不执行 provider command，不打开 NIC，不产生 pcap/tshark、真实 timing 或设备 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Isochronon frontend member | `isoproject_workbench_frontend/app/{main.mbt,moon.pkg}` | JS target 只安装 33-endpoint shared manifest、5 个 typed request builder 和 operation guards；不持有 DOM、CSS、fetch/WebSocket 或交互状态机。 | 保留 shared owner，扩展为完整 frontend bootstrap | E5C7 已经证明 dual-target contract，不应重新分叉 route/DTO。 |
| Isochronon native frontend source | `isoproject/workbench_backend/frontend.mbt` | 约 120 KB/2251 行；同时持有整页 HTML/CSS 和约 1500 行 behavior JS。backend 分别服务 `/workbench-contract.js` 与 `/workbench.js`，两者均为未压缩 UTF-8 文本。 | 迁移 | 尽管契约已共享，但 native package 仍是业务 UI owner，与用户指定的前后端构架不符。 |
| Isochronon backend build | `isoproject/workbench_backend/moon.pkg` 与 `embedded_workbench_contract_frontend.mbt` | 仅把 release JS contract member 直接 `:embed --binary`；generated MoonBit 约 401 KB，behavior 不在 JS member 中。 | 替换为 deterministic postprocess/gzip 再 embed | 降低 generated source 体积，并使实际服务产物与 frontend member 一致。 |
| Isochronon async HTTP | `isoproject/moon.mod` 的 `moonbitlang/async@0.16.8`；`.mooncakes/moonbitlang/async/src/http/send.mbt` | 0.16.8 把 `content-encoding` 与 `content-length` 同时列为 forbidden response header，即使 body 是 gzip bytes 也会静默丢弃 `Content-Encoding`。 | 升级到 sibling 已用的 0.19.2 | 0.19.2 只禁止 framing header `content-length`/`transfer-encoding`，允许 content coding；避免为单个静态资源绕过 HTTP server 手写 response。 |
| Isochronon API gates | `isoproject/workbench_backend/api.hurl`、`scripts/workbench-{hurl,backend-api-smoke}.ps1` | Hurl/PowerShell 分别拉取 contract 与 behavior；Node 只执行 contract bundle，静态资源未检查 gzip/cache/Vary。 | 合并为单 bundle gate | 需要同时证明 HTTP content encoding、解压后语法/contract/UI token 与现有 stateful API 不回归。 |
| 本机 PROFINET frontend/build | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`；`profinet_master_frontend/app/{main.mbt,moon.pkg}`、`profinet_master_backend/server/{moon.pkg,main.mbt,api.hurl}`、`scripts/minify-frontend.mbtx`、`Makefile` | frontend/backend 是独立 workspace member；server `moon.pkg` 用两段 `dev_build` 将 release JS postprocess 为 gzip，再 `:embed --binary`；`/frontend.js` 返回 `Content-Encoding: gzip` 和 `Vary: Accept-Encoding`；Hurl 断言资源头。 | 采纳构建/服务/Hurl 分层 | 直接对应用户澄清的参考范围，且不需要引入 PROFINET domain 类型。 |
| PROFINET Rabbita UI | `profinet_master_frontend/app/main.mbt` | UI 以 Rabbita model/update/view 完整渲染。 | 本轮拒绝 | 把已验证的 E5C1-E5C10 原生 DOM 状态机同时改写为新框架会混合所有权迁移与行为重写，难以定位回归。 |
| PROFINET minifier fallback | `scripts/minify-frontend.mbtx` | 按本机可用性依次选择 esbuild、terser、行压缩或原样 copy。 | 拒绝环境依赖选择，只采纳本地 deterministic compaction/gzip | 同一输入在不同工具安装情况下可产生不同 bytes，不满足本任务的 reproducibility gate。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Frontend owner | `isoproject_workbench_frontend/app/ui.mbt` 内的 frontend-owned document template 与 compiled JS bootstrap | JS `main` 在安装 shared contract 后创建 DOM/CSS，再启动现有 behavior | 保留现有 HTML/CSS/JS 字节级形状，只改 owner 与 bootstrap 顺序，降低交互漂移。 |
| Node-safe bootstrap | `workbench_document_available()` | Node 可 `require()` 单 bundle 检查 shared manifest/builders/guards；browser 才安装 DOM 与 listeners | 同一服务产物可做语法与 typed contract 执行回归，不需要另造 test-only bundle。 |
| Thin native shell | backend-private `workbench_index_html` | `/` 只输出 title、viewport、mount point 和单一 `<script defer src="/frontend.js">` | native package 不再拥有页面结构或业务交互，但仍可直接 localhost 启动。 |
| Deterministic artifact | `scripts/build-workbench-frontend.mbtx` | normalize CRLF、保留非空行并固定前导空白处理，使用 Node zlib level 9 + `mtime=0` 写 gzip | 不依赖 esbuild/terser，可对同一 release JS 重复生成并比较 bytes/SHA256。 |
| Generated embed chain | backend `moon.pkg` 的 postprocess 与 embed 两段 `dev_build` | JS release output → `embedded_workbench_frontend.js.gz` → generated `embedded_workbench_frontend.mbt` | 沿用 MoonBit 已支持的 generated-source 依赖边，不在 native 代码中手编 byte array。 |
| Static response | `moonbitlang/async@0.19.2` + `send_binary` + 固定 frontend headers | `/frontend.js` 返回 gzip bytes、`text/javascript`、`Content-Encoding: gzip`、`Vary: Accept-Encoding`、`Cache-Control: no-cache`、`nosniff` | 单一 URL 在开发时不使用 immutable 缓存，但响应形状稳定可由 Hurl 审计。 |
| Reproducibility gate | `scripts/check-workbench-frontend-bundle.ps1` | 构建 JS，对同一 input 生成两份 gzip，比较 bytes/SHA256，解压后做 Node syntax 和关键 owner/contract token 检查 | 把“确定性”从文档声明变成可重跑 gate，且不借用 live evidence。 |
| HTTP/runtime gates | Hurl + lifecycle PowerShell + browser | Hurl 负责 shell/gzip headers/decompressed bundle/API status；PowerShell 负责 Node typed builder/race 和 server cleanup；browser 可用时负责 desktop/mobile 真实 DOM 交互 | 保留 E5C7 已建立的分工，不用静态 token 代替交互证据。 |

## 风险与开放问题

- `dev_build` 依赖 release JS 产物；wrapper 必须先显式构建 `isoproject_workbench_frontend/app --target js --release`，不声称 native-only 命令能从空 `_build` 自动跨 target 构建。
- DOM template 迁入 JS bundle 后，thin shell 在 bundle 失败时不提供业务 UI；Hurl 与 browser 必须同时检查 bundle 载入，避免只看 HTTP 200。
- Node `require()` 没有 DOM；bootstrap 必须先安装 contract/builders/guards，仅在 `document` 可用时运行 UI，否则 typed-builder 回归会失去服务产物级执行证据。
- gzip 确定性只证明相同 JS input 的字节重现，不是依赖供应链签名、source authentication 或 live evidence。
- E5C3B2/E5V/D57V/D1V/D2V/R1V 保持 Deferred/Blocked；前端构架迁移不能提升 `runtime_observation_verified`、`trace_source_verified` 或 `live_evidence_claim`。

## 实现目标

- `isoproject_workbench_frontend/app/{main,ui}.mbt`：安装 shared contract/DTO/guards，在 browser 中创建完整 DOM/CSS 并运行现有 behavior，在 Node 中保留 contract-only 可执行性。
- `scripts/build-workbench-frontend.mbtx`、`scripts/check-workbench-frontend-bundle.ps1`：确定性 compact/gzip 与重现性/解压/语法 gate。
- `isoproject/workbench_backend/{moon.pkg,frontend,server,server_wbtest}.mbt`：两段 generated embed、thin shell、gzip binary response，删除独立 contract script route 与 native-owned behavior。
- `isoproject/workbench_backend/api.hurl`、`scripts/workbench-{hurl,backend-api-smoke}.ps1`：单 bundle header/body/Node gate 与现有 stateful API/lifecycle 回归。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 frontend/backend/shared 所有权、构建顺序、验证证据和 no-live 边界。

## 来源

- `TASKS.md`、`docs/Isochronon-architecture.md`、`docs/research/e1-engineering-framework-design.md`、`docs/research/e5c7-workbench-shared-contract-hurl.md`，访问日期 2026-07-11：engineering/runtime、shared contract/Hurl 与 live evidence 边界。
- `isoproject_workbench_frontend/app/{main.mbt,moon.pkg}`、`isoproject/workbench_backend/{frontend.mbt,server.mbt,moon.pkg,api.hurl}`、`scripts/workbench-{hurl,backend-api-smoke}.ps1`，访问日期 2026-07-11：当前 dual-script、generated embed、UI owner 和验证链。
- `C:\Users\afate\profinet`，commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，无 `origin` remote，访问日期 2026-07-11：已检查 `profinet_master_frontend/app/{main.mbt,moon.pkg}`、`profinet_master_frontend/dist/app.min.js.gz`、`profinet_master_backend/server/{moon.pkg,main.mbt,api.hurl,embedded_frontend.mbt}`、`scripts/minify-frontend.mbtx` 和根 `Makefile`。
- `.mooncakes/moonbitlang/async/src/http/{send,server}.mbt` 的 0.16.8 与 `C:\Users\afate\profinet\profinet_master_backend/.mooncakes/moonbitlang/async/src/http/send.mbt` 的 0.19.2，访问日期 2026-07-11：核对 response forbidden-header 集合、`Content-Encoding` 支持与 `Server` 构造 API。
