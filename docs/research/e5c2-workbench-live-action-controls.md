# E5C2 workbench live action controls 研究

## 范围
- 任务：在 E5C1 browser workbench 上增加 Windows/Npcap interface、exact confirmation、device scan、commissioning、diagnostics capture 控件，并为 E5A 四条 live route 提供 typed request/response handler。
- 运行阶段：engineering workbench live-action planning/gate；不进入真实 device I/O execution。
- 证据类别：本地实现 / 本地参考仓库 / native HTTP smoke / 浏览器交互。
- 非目标：本轮不运行 command preview、不枚举真实 Npcap interface、不打开 NIC、不扫描设备、不写 pcap、不声称 live evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E5A workbench server plan | `isoproject/workbench_server/workbench_server.mbt` | `WorkbenchServerConfig` 已统一 adapter/interface/confirm/allow_live/artifact_dir；四条 live route 在 gate 满足时生成具体 command preview，否则保留 placeholder/no-live command；gate 要求 Windows/Npcap adapter、`\Device\NPF_...` 路径和 exact confirmation。 | 采纳 | E5C2 必须复用该 gate/command source，不能在 UI/backend 复制安全规则。 |
| E5B/E5C1 native backend | `isoproject/workbench_backend/server.mbt`、`frontend.mbt` | 同源提供 browser shell、JSON read resources、E5B generic refusal；handler 尚不读取 request body，四条 E5A live route 尚未落成。 | 扩展 | E5C2 增加 body parse 与 typed JSON response，但保留 server lifecycle/no-live smoke。 |
| PROFINET shared contract | `C:\Users\afate\profinet\profinet_master_backend\shared\contract.mbt`、`validation.mbt` | request/response derive `ToJson`/`FromJson`；live request 先校验 `allow_live`、interface、timeout，再由 server 执行；frontend 显式持有 busy/warning/live state。 | 采纳 contract/lifecycle 模式 | typed JSON、先验证后处理、busy/error state 可复用；E5C2 不采纳其 handler 直接调用 live protocol API。 |
| PROFINET server endpoint runner | `C:\Users\afate\profinet\profinet_master_backend\server\main.mbt` | `run_endpoint[T : FromJson]` 将 invalid JSON、validation error、backend error 分层；POST handler 读取 body 后分派。 | 部分采纳 | E5C2 需要同样清晰的 invalid/refused/blocked/handoff-ready 结果，但没有 backend execution error，因为不执行命令。 |
| Provider/Lockwire CLI | `isoproject/cmd/main/main.mbt`、`fieldbus_core/cmd/main/main.mbt`、`lockwire/cmd/main/main.mbt` | PROFINET/MoonECAT scan、provider `harness-exec`、Npcap capture 都有独立 allow/confirm 安全阀与命令入口。 | 采纳为 handoff target | server 只交付 command preview；未来 executor/evidence 仍由 owning CLI 与 E5V 承担。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Action vocabulary | `WorkbenchLiveActionKind`：PROFINET scan、MoonECAT scan、commissioning、diagnostics capture | `mokomoking2501/isoproject/workbench_view` | 与 E5A route 一一映射，UI/backend 不使用自由字符串决定命令。 |
| Typed request | `WorkbenchLiveActionRequest`：adapter、interface_name、confirm_interface_name、allow_live、artifact_dir | browser POST body / backend `FromJson` | 所有 action 共用同一 gate 输入；route path 决定 action，不信任 body action 字段。 |
| Typed response | `WorkbenchLiveActionResponse` | 四条 POST API / browser result pane | 固定 schema、HTTP status、gate status、blocker、command preview、handoff readiness、route may-open 与 server-now no-open 边界。 |
| Gate conversion | `workbench_live_action_response(kind, request)` | `workbench_view` 调 E5A `workbench_server_plan` | `allow_live=false` → 403 refused；其余 gate 缺口 → 422 blocked；exact live-ready → 202 handoff-ready；所有分支都不执行命令。 |
| Invalid JSON | `workbench_live_action_invalid_json_response(kind)` | backend parse failure | 返回 400 typed response，不把空 body 当默认 live request。 |
| UI lifecycle | interface combobox/text input、exact confirm、allow toggle、artifact dir、四 action buttons、result/status | E5C1 inspector | action 期间统一 busy/disabled；统一 HTTP timeout 防止控件永久 busy；结束显示 refused/blocked/handoff-ready、blocker 和 command preview；不得显示 device/capture 成功。 |

## HTTP 与安全语义
| 条件 | HTTP | status | command_handoff_ready | server_opens_nic_now |
| --- | --- | --- | --- | --- |
| invalid JSON | 400 | `invalid-json` | `false` | `false` |
| `allow_live=false` | 403 | `refused` | `false` | `false` |
| interface 缺失/路径错误/confirmation mismatch/adapter 错误 | 422 | `blocked` | `false` | `false` |
| E5A gate 为 `live-ready` | 202 | `handoff-ready` | `true` | `false` |

`route_may_open_nic_when_executed=true` 只描述 handoff command 的潜在行为；不得写成 server 当前已打开 NIC。E5C2 没有 HTTP 200 “live success” 分支。

## 风险与开放问题
- interface picker 在 E5C2 只接受 operator 输入并显示 `interfaces_observed=false`；真实 Npcap enumeration 属于 E5V，不能用 placeholder option 冒充发现结果。
- `202 handoff-ready` 不代表命令已排队、已执行或已产生 artifact；response 必须同时保留 `server_executes_live_io_now=false`、`server_opens_nic_now=false`、`live_evidence_claim=false`。
- command preview 含 interface/artifact path，应只作为 text 展示，不通过 shell 拼接执行；E5C2 backend 不新增 process spawning。
- E5C3 接入 runtime lifecycle 前，busy 只表示 HTTP request 正在处理，不表示现场任务 running。
- browser read/action fetch 必须有有限 timeout，并在 timeout/error 后恢复控件；不能把无响应 localhost listener 表现成永久 busy。
- E5V 取得真实 evidence 后仍需独立 executor/result contract；不能把 E5C2 handoff-ready response 回填成设备成功。

## 实现目标
- `isoproject/workbench_view/live_action.mbt`：action vocabulary、typed request/response、E5A gate conversion、JSON helpers。
- `isoproject/workbench_view/live_action_test.mbt`：覆盖 invalid JSON、no-live、missing interface、bad path、confirmation mismatch、live-ready 四 action 映射与 no-open invariant。
- `isoproject/workbench_backend/server.mbt`：读取 POST body，增加四条 typed action handler 与 JSON/status response。
- `isoproject/workbench_backend/frontend.mbt`：增加 interface/confirm/allow/artifact controls、四 action buttons、busy/error/refusal/handoff result。
- `isoproject/workbench_backend/server_wbtest.mbt`、`scripts/workbench-backend-api-smoke.ps1`：覆盖 handler mapping、invalid/no-live/blocked/202 handoff，不执行命令。
- `isoproject/README.mbt.md`、`TASKS.md`：回填 E5C2 证据并保留 E5C3/E5V 边界。

## 来源
- `TASKS.md`，访问日期 2026-07-10：E5C2 acceptance 与 E5V blocker。
- `isoproject/workbench_server/workbench_server.mbt`，访问日期 2026-07-10：live gate、route/command preview 与 no-live contract。
- `isoproject/workbench_backend/server.mbt`、`frontend.mbt`，访问日期 2026-07-10：E5B/E5C1 native/API/UI 基线。
- `isoproject/cmd/main/main.mbt`、`fieldbus_core/cmd/main/main.mbt`、`lockwire/cmd/main/main.mbt`，访问日期 2026-07-10：provider scan、harness execute、Npcap capture handoff command ownership。
- `C:\Users\afate\profinet\profinet_master_backend\shared\contract.mbt`、`validation.mbt`，访问日期 2026-07-10：typed JSON contract 与 live validation。
- `C:\Users\afate\profinet\profinet_master_backend\server\main.mbt`、`C:\Users\afate\profinet\profinet_master_frontend\app\main.mbt`，访问日期 2026-07-10：POST body dispatch、busy/refusal UI lifecycle。
- `moon ide doc FromJson`、`moon ide outline isoproject\workbench_view\view.mbt`、`moon ide find-references WorkbenchRoute`，访问日期 2026-07-10：JSON decode 与 public route/read-model surface。
