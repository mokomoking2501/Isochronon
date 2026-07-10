# E5B workbench native server 研究

## 范围
- 任务：基于 E5A `isoproject/workbench_server` contract 实现真实 native workbench HTTP server。
- 运行阶段：E5B native backend；允许启动 localhost HTTP listener 与返回 plan/API refusal，不打开 NIC、不执行 live route、不生成 live evidence。
- 参考来源：`C:\Users\afate\profinet\profinet_master_backend/server` 的 `moonbitlang/async/http` server 写法，以及本仓库 E5A workbench server plan。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| IsoProject E5A server contract | `isoproject/workbench_server/workbench_server.mbt` | 已定义 host/port、adapter、interface confirmation、8 条 workbench route、live gate、route command preview，并明确 `server_executes_live_io_now=false`、`live_evidence_claim=false`。 | 采纳 | E5B HTTP handler 应包装该 contract，而不是重新定义 live gate。 |
| IsoProject CLI | `isoproject/cmd/main/main.mbt` | `workbench-server-plan` 只打印 E5A plan，不监听端口。 | 采纳 | E5B 可沿用同一参数语义：`--host`、`--port`、`--adapter`、`--iface`、`--confirm-interface`、`--artifact-dir`、`--allow-live`。 |
| PROFINET backend server | `C:\Users\afate\profinet\profinet_master_backend\server\main.mbt` | `@http.Server::new(@socket.Addr::parse(...)).run_forever(...)`，handler 通过 request method/path 分发，`send_response` 后写 body。 | 采纳模式 | 这是 MoonBit native HTTP server 的直接可用形状。 |
| `moonbitlang/async/http` 本地包 | `.mooncakes/moonbitlang/async/src/http` | `Request` 暴露 `meth/path/headers`，`ServerConnection` 支持 `send_response` 与 `@io.Writer` 写 body；README 示例为 404 server。 | 采纳 | 本仓库已有包缓存，E5B 可新增 module dependency 并用 native target 验证。 |
| PROFINET API smoke | `C:\Users\afate\profinet\profinet_master_backend/server/api.hurl` | 通过 HTTP 请求验证 route 可达性。 | 采纳模式 | IsoProject E5B 应提供可重复 smoke，但只断言 plan/interfaces/refusal，不断言真实设备。 |

## 抽象与接口提案
| 关注点 | 建议实现 | 调用面 | 边界 |
| --- | --- | --- | --- |
| Native server 包 | `isoproject/workbench_backend` | `moon run --target native isoproject/workbench_backend -- --port 8765` | `supported_targets="+native"`，只承担 HTTP listener 与 response。 |
| Plan API | `GET /api/workbench/plan` | 文本 line schema 复用 `workbench_server_plan_lines()` | 保持 byte-stable line evidence，避免提前引入 shared JSON contract。 |
| Interfaces API | `GET /api/interfaces` | 返回 planned command preview 与 no-live 状态 | E5B 不枚举真实 Npcap interface，避免把 server smoke 变成 NIC smoke。 |
| Live route refusal | `POST /api/workbench/live-route` | 返回 `403 Forbidden` + refusal body | 即使 `--allow-live` gate 满足，E5B server 仍不执行 route，只返回 plan/refusal。 |
| Smoke | `scripts/workbench-backend-api-smoke.ps1` | 先同步构建 native package，再直接启动生成的 `workbench_backend.exe`，验证 plan/interfaces/refusal 三个 endpoint，停止进程并确认端口释放 | Smoke 只证明 listener/handler/API 可达；不作为 D57V/D1V/D2V/R1V live evidence。直接启动 exe 避免 `cmd -> moon run -> backend` 子进程链在父进程停止后遗留 listener。 |

## 风险与开放问题
- 本轮不嵌入浏览器 UI，也不实现 device scan、工程树 UI、任务监控 UI、在线诊断 UI。
- `GET /api/interfaces` 暂不调用 `lockwire npcap-list-ifaces`；后续如改成真实枚举，需要单独记录 Npcap 安装、权限、网卡精确确认与 live evidence 边界。
- `POST /api/workbench/live-route` 是强拒绝 endpoint；真实 route execution 应进入 E5V 或后续 live adapter 任务，并保留 pcap/tshark/board smoke。
- 文本 API 是为了先锁住 handler 与 no-live contract；若 E5C frontend 需要 typed JSON，可再补 shared JSON response contract。
- Windows smoke 不通过长期驻留的 `moon run` 包装启动 server；只停止包装层会遗留 `moon.exe` 与 backend 子进程。当前脚本改为构建后直接持有 backend 进程，并在写出 `PASS` 前验证 listener 已释放。

## 实现目标
- `isoproject/moon.mod`：新增 `moonbitlang/async` dependency。
- `isoproject/workbench_backend`：新增 native HTTP server、route handler、line response、CLI args。
- `scripts/workbench-backend-api-smoke.ps1`：新增 localhost API smoke，自动启动/停止 server。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 E5B 已完成内容与剩余 live evidence 缺口。

## 来源
- `TASKS.md`，访问日期 2026-07-10：E5B open task 与 E5V live evidence 缺口。
- `docs/research/e5-workbench-server-npcap.md`，访问日期 2026-07-10：E5A contract 边界与 E5B 后续建议。
- `isoproject/workbench_server/workbench_server.mbt`，访问日期 2026-07-10：workbench route contract、live gate 与 line output。
- `C:\Users\afate\profinet\profinet_master_backend\server\main.mbt`、`moon.pkg`，访问日期 2026-07-10：MoonBit native HTTP server 参考。
- `.mooncakes/moonbitlang/async/src/http/README.mbt.md`、`server.mbt`、`types.mbt`，访问日期 2026-07-10：`@http.Server`、`Request`、`ServerConnection` API。
