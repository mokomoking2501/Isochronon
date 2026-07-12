# E5A workbench server Npcap 布置研究

## 范围
- 任务：根据用户裁决“workbench、允许 live、workbench server、Npcap 布置”，为 IsoProject 工程工作台补第一层 server 契约、资源路由、live gate 与 Windows/Npcap handoff 计划。
- 运行阶段：engineering workbench server contract；不实现真实 HTTP listener、浏览器 UI、后台 async runtime 或网卡打开。
- 证据类别：本地 / 参考实现。参考 `C:\Users\afate\profinet` 的 backend/frontend/server 契约形状，Isochronon 本轮保持 no-live 静态计划。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| IsoProject headless 模型 | `isoproject/README.mbt.md`、`isoproject/plan/plan.mbt`、`isoproject/commissioning` | E1-E4 已形成离线项目树、run/test plan、commissioning/evidence package；所有路径默认不扫描设备、不打开 NIC、不声称 live evidence。 | 采纳 | workbench 必须承接这些 project/run/commissioning artifact，而不是绕过 headless 闭环。 |
| IsoProject provider live scan CLI | `isoproject/cmd/main/main.mbt` | `profinet-live-scan` 与 `moonecat-live-scan` 已经需要 `--allow-live` 才可能打开 provider live adapter。 | 采纳 | workbench server 的 device scan 路由应 handoff 到这些 CLI，而不是把 native driver import 泄漏到协议层。 |
| Fieldbus provider harness | `fieldbus_core/cmd/main/main.mbt` | `harness-run-plan` / `harness-exec` 通过 `--allow-live` 与 exact `--confirm-interface` 保护真实执行，输出 no-live/live handoff line。 | 采纳 | live commissioning 路由应指向 provider harness，而不是在 UI 层直接拼协议栈。 |
| Lockwire Npcap CLI | `lockwire/cmd/main/main.mbt` | `npcap-list-ifaces`、`npcap-capture-pcap`、`npcap-roundtrip-pcap` 等命令把接口枚举、capture、pcap artifact 与 `--allow-*` 分开。 | 采纳 | Windows/Npcap 布置必须以 Lockwire owning raw NIC/capture path 为边界。 |
| PROFINET backend shared contract | `C:\Users\afate\profinet\profinet_master_backend\shared\contract.mbt`、`validation.mbt` | server/frontend 共用 request/response contract；live/native endpoint 必须 `allow_live=true`，否则返回 `LiveNotConfirmed`。 | 采纳模式 | IsoProject workbench server 应有资源路由、request gate 与稳定输出 schema。 |
| PROFINET native server | `C:\Users\afate\profinet\profinet_master_backend\server\main.mbt`、`moon.pkg` | native HTTP server 使用 `moonbitlang/async/http`、嵌入 frontend bundle，并提供 `/api/interfaces`、`/api/master/scan`、`/api/oscilloscope/*`。 | 暂拒直接搬运 | Isochronon 当前没有 workbench backend module、frontend embedding pipeline 或 async server runtime；直接搬运会把 E5 扩成 listener/UI/streaming runtime。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Server 部署契约 | `WorkbenchServerConfig` + `WorkbenchServerPlan` | `mokomoking2501/isoproject/workbench_server` | 用静态 plan 表达 host/port、adapter、interface、allow_live、confirm-interface 和 artifact dir，不需要先引入 HTTP runtime。 |
| 资源路由 | `WorkbenchRouteKind` + `WorkbenchRoute` | `workbench_server_plan_lines()` 与 CLI `workbench-server-plan` | 对齐 `profinet` 的资源 REST 思路：interfaces、project tree、task monitor、device scan、commissioning、diagnostics、evidence package。 |
| Live gate | `allow_live && interface_name` 是 `\Device\NPF_...` && `interface_name == confirm_interface_name && adapter == "windows-npcap"` | 路由 `may_open_nic_when_invoked` | 让 server plan 能区分 no-live safe、live-ready、bad Npcap path 与 blocked-confirmation，避免把允许 live 误写成已经有 live evidence。 |
| Npcap handoff | command preview 指向 `lockwire/cmd/main`、`isoproject/cmd/main`、`fieldbus_core/cmd/main` | 外部 runner / 后续 native HTTP server | 保持底层真实链路收敛到 Lockwire，fieldbus protocol 只经 provider harness 组合。 |
| 真实 server runtime | 后续 E5B：`workbench_backend/server` native HTTP listener | 参考 `C:\Users\afate\profinet\profinet_master_backend/server` | 需要新增 async/http dependency、route handler、API smoke、可能的 frontend embedding；应单独实现和验证。 |

## 风险与开放问题
- `workbench_server` 本轮不会监听端口，也不会启动后台任务；它只生成可审计部署计划。
- 即使 `allow_live=true` 且 interface confirmation 匹配，本轮仍不产生 pcap/tshark、真实设备、板级或认证 evidence。
- 真实 HTTP server 应在 E5B 单独处理 `moonbitlang/async/http` 依赖、Windows MSVC native build、API smoke，以及是否嵌入 UI bundle。
- Npcap 真实 interface 名、PROFINET/MoonECAT 设备参数、pcap filter 与 artifact 目录仍由现场 operator/runner 提供并验证。

## 实现目标
- `isoproject/workbench_server/workbench_server.mbt`：新增 server plan、route contract、live/Npcap gate 与 line 输出。
- `isoproject/workbench_server/workbench_server_test.mbt`：覆盖 no-live、live-ready、confirm mismatch、missing interface 与 route command preview。
- `isoproject/cmd/main/main.mbt`：新增 `workbench-server-plan` CLI，不开 NIC，只打印计划。
- `isoproject/README.mbt.md`：记录 E5A 边界与后续 E5B。
- `TASKS.md`：回填 E5A 完成证据，并保留 E5B/E5C/E5V 未完成项。

## 来源
- `TASKS.md`，访问日期 2026-07-10：E5 原始 Deferred 行与 live/workbench 缺口。
- `isoproject/cmd/main/main.mbt`，访问日期 2026-07-10：现有 provider live scan CLI 与 `--allow-live` gate。
- `fieldbus_core/cmd/main/main.mbt`，访问日期 2026-07-10：provider harness `harness-run-plan` / `harness-exec` live handoff。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-10：Npcap interface/capture/pcap CLI owner。
- `C:\Users\afate\profinet\AGENTS.md`，访问日期 2026-07-10：PROFINET console 的 native backend、shared contract、frontend embedding 与 API gate 说明。
- `C:\Users\afate\profinet\profinet_master_backend\shared\contract.mbt`、`validation.mbt`，访问日期 2026-07-10：resource request/response 与 `allow_live` validation。
- `C:\Users\afate\profinet\profinet_master_backend\server\main.mbt`、`api.hurl`，访问日期 2026-07-10：资源 REST route 与 API smoke 形状。
