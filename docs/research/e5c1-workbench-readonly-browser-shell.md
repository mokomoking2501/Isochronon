# E5C1 只读浏览器工作台研究

## 范围
- 任务：把 E1-E4 的 typed `IsoProject` 工程模型接到 E5B native server，交付可刷新、可选择工程节点、可查看任务配置的第一条浏览器 workbench 纵向切片。
- 运行阶段：engineering workbench read model + localhost browser shell。
- 证据类别：本地实现 / 本地参考仓库 / native HTTP smoke / 浏览器截图。
- 非目标：本轮不枚举 Npcap interface、不执行 device scan、不启动 runtime task、不打开 NIC、不生成 pcap/tshark 或设备 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| IsoProject typed model | `isoproject/IsoProject.mbt` | `IsoProject` 公开 `DeviceTree`、`DeviceNode`、`Application`、`TaskConfig`、`RuntimeProfile` 与 `lint()`；`iso_project_fixture()` 提供两节点、一应用、一任务和两个 offline profile 的稳定工程。 | 采纳 | workbench resource 必须投影现有工程模型，不能在 server/UI 维护第二份工程真源。 |
| E5A route contract | `isoproject/workbench_server/workbench_server.mbt` | 已登记 `GET /api/project/tree` 与 `GET /api/tasks`，并把它们标为无需 live permission、不得打开 NIC。 | 采纳 | E5C1 直接闭合既有 route，不新增同义 endpoint。 |
| E5B native server | `isoproject/workbench_backend/server.mbt`、`scripts/workbench-backend-api-smoke.ps1` | localhost listener 已提供 plan/interfaces/refusal 文本 API，native smoke 能构建、直接启动 exe、验证 endpoint、停止 server 并确认端口释放。 | 采纳 | E5C1 扩展同一 server 与 smoke，保留 E5B lifecycle 和 no-live 边界。 |
| PROFINET resource frontend | `C:\Users\afate\profinet\profinet_master_frontend\app\main.mbt` | 使用 Rabbita `Model`/`Msg`/`update`/`view`，通过 resource API 刷新 interface、scan device，并把 busy/warning/live gate 放进显式 UI state。 | 采纳模式 | workbench 需要显式 loading/error/selection state，live 状态不得由 UI 推测。 |
| PROFINET frontend embedding | `C:\Users\afate\profinet\profinet_master_backend\server\main.mbt`、`moon.pkg` | server 同源提供 `/` 与 `/frontend.js`，生产构建将 JS gzip 后嵌入 native backend。 | 部分采纳 | E5C1 采纳同源 frontend + API，避免 CORS/双进程；首切片资产较小，先作为 backend 私有 HTML/JS，后续体量或复用需要时再升级独立 JS module/gzip pipeline。 |
| PROFINET live/oscilloscope runtime | `C:\Users\afate\profinet\profinet_master_backend\server\oscilloscope.mbt` | task group 持有 AR session、queue、WebSocket stream 与 teardown lifecycle。 | 拒绝本轮搬运 | 该实现绑定 PROFINET AR/RT；E5C1 只显示 configured/not-observed，通用 runtime adapter 和 diagnostics stream 属于 E5C3。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 工程树 read model | `WorkbenchProjectTreeResource` + `WorkbenchProjectNode` | `mokomoking2501/isoproject/workbench_view` | 从 `IsoProject.device_tree` 与 application binding 派生稳定 JSON，不泄漏 backend/UI 私有状态。 |
| 任务监控 read model | `WorkbenchTaskResource` + `WorkbenchTaskItem` | `mokomoking2501/isoproject/workbench_view` | 明确区分 `configuration_status=configured` 与 `runtime_status=not-observed`，避免把 fixture 当成运行证据。 |
| JSON contract | `to_json_text()`，schema 分别为 `isoproject.workbench.project-tree.v1` 与 `isoproject.workbench.tasks.v1` | `GET /api/project/tree`、`GET /api/tasks` | `derive(ToJson)` 让字段和可选 `Int64` 结构化编码，避免字符串拼接与转义漂移。 |
| Browser shell | backend 私有 `workbench_index_html()` / `workbench_frontend_js()` | `GET /`、`GET /workbench.js` | 第一屏就是工程工作台；工程树、task table、node inspector、refresh/error 状态形成可用闭环，不做营销页。 |
| UI layout | 稳定三栏工程布局：project explorer、task table、inspector/status；移动端顺序折叠 | browser DOM/CSS | 对工程用户优先扫描、比较和重复操作；避免装饰性卡片与伪 live 指示。 |
| Live boundary | JSON 固定 `live_observed=false`，task 固定 `runtime_status=not-observed` | API、DOM status、tests | E5C1 只证明 read model 和 browser shell；Npcap/action/runtime/evidence 分别留给 E5C2/E5C3/E5V。 |

## 风险与开放问题
- E5C1 使用 fixture 作为当前工程来源，API schema 必须保留 `project_id` 与明确 source/status；后续 project open/import 只能替换 composition root，不应改变 read-model owner。
- backend 私有 JS 适合首条纵向切片，但 E5C2 action state 增长后应重新评估独立 MoonBit JS frontend；本轮不复制 PROFINET 的大型 live-specific `Model`。
- 浏览器 workbench 必须通过真实 localhost API 加载，不能用静态 hard-coded DOM 冒充 resource integration。
- `runtime_status=not-observed` 不是 stopped/healthy；E5C3 接入 runtime adapter 前不得显示 running、latency、jitter 或在线诊断数据。
- `GET /api/interfaces` 继续保持 E5B planned handoff 文本，不把它包装成虚假 interface 列表。

## 实现目标
- `isoproject/workbench_view/moon.pkg`：建立 target-independent read-model package，依赖根 `mokomoking2501/isoproject`。
- `isoproject/workbench_view/view.mbt`：实现工程树/任务资源、stable JSON 与 no-live 状态。
- `isoproject/workbench_view/view_test.mbt`：覆盖 fixture 投影、parent/application/task/profile binding、JSON schema 和 not-observed 边界。
- `isoproject/workbench_backend/frontend.mbt`：提供实际 workbench HTML/CSS/JS asset。
- `isoproject/workbench_backend/server.mbt`：增加 frontend asset、project tree、tasks routes 与 JSON response。
- `isoproject/workbench_backend/server_wbtest.mbt`、`scripts/workbench-backend-api-smoke.ps1`：扩展 unit/native/API smoke。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 E5C1 运行方式、完成证据与 E5C2/E5C3/E5V 边界。

## 来源
- `TASKS.md`，访问日期 2026-07-10：E5C1 acceptance、E5C2/E5C3 依赖和 E5V blocker。
- `docs/research/e1-engineering-framework-design.md`，访问日期 2026-07-10：`DeviceTree`、`TaskConfig`、headless/workbench 边界。
- `isoproject/IsoProject.mbt`，访问日期 2026-07-10：typed project model、lint 与 fixture。
- `isoproject/workbench_server/workbench_server.mbt`，访问日期 2026-07-10：project tree/task monitor route contract。
- `isoproject/workbench_backend/server.mbt`、`scripts/workbench-backend-api-smoke.ps1`，访问日期 2026-07-10：native listener、E5B API 与 server lifecycle。
- `C:\Users\afate\profinet\profinet_master_frontend\app\main.mbt`、`moon.pkg`，访问日期 2026-07-10：Rabbita resource UI、selection/busy/warning/live gate state。
- `C:\Users\afate\profinet\profinet_master_backend\server\main.mbt`、`moon.pkg`、`oscilloscope.mbt`，访问日期 2026-07-10：same-origin frontend embedding、resource routes 与 runtime stream boundary。
- `moon ide outline isoproject\IsoProject.mbt`、`moon ide doc ToJson`，访问日期 2026-07-10：公开模型 surface 与 `Array`/`Option`/`Int64` JSON 支持。
