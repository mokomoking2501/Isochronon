# E5C12 工程工作台类型化响应解码边界研究

## 范围

- 任务：为所有会进入 workbench browser state 的 JSON REST/WebSocket response 建立 endpoint-aware MoonBit typed decode/canonicalization boundary，使 backend `ToJson` 与 frontend `FromJson` 复用同一 feature-owned response type。
- 运行阶段：engineering/workbench HTTP/WebSocket wire boundary；不进入 DCP、Endpoint Mapper、Connect、PrmEnd、AppReady、RT、alarm 或 release 现场协议阶段。
- 证据类别：本地 response owner 源码、本机 sibling PROFINET shared DTO 实现、MoonBit JS/native/wasm 测试、实际 served Node bundle、Hurl 与 localhost lifecycle。
- 非目标：不把 domain response 类型移入 `workbench_shared`，不将 attachment/raw/plain-text media 包成假 JSON DTO，不重写 E5C1-E5C11 业务状态机，不打开 NIC 或提升 evidence。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| E5C7 shared contract | `isoproject/workbench_shared/{contract,requests}.mbt` | 33 个 endpoint 共享 method/path/media/status/schema，5 个 browser request DTO 共享 `ToJson/FromJson`；response 仅共享 schema 字符串，不共享解码。 | 保留 | `workbench_shared` 必须继续无高层 domain 依赖，否则会形成 request owner 反向依赖 response store 的环。 |
| E5C11 frontend | `isoproject_workbench_frontend/app/ui.mbt` | 完整 UI 已属于 JS member，但 13 处 `response.json()` 与 runner stream `JSON.parse(message.data)` 依然直接得到无类型 JS object；之后由分散的 schema/no-live/identity 手写检查保护状态。 | 替换所有 state-write JSON 入口 | 当 backend response 字段类型、必填字段或 nested shape 漂移时，当前 JS 可在较晚的 render/apply 阶段才失败，甚至部分写入已发生。 |
| Feature response owners | `isoproject/workbench_{view,interface_discovery,project_document,runtime,contract_monitor,runner,report,artifact_bundle}/` | Backend 从 typed store/resource/action 生成 JSON，绝大多数对外 response struct 只 derive `ToJson`；已有 `passes_no_live_boundary` / `passes_no_evidence_boundary` 等业务不变式。 | 在原 owner 增加 `FromJson`，复用现有 predicate | 响应 wire shape 本就是这些 domain resource 的公开形状；解码能力应与序列化能力同 owner。 |
| JSON media 分类 | `workbench_shared/contract.mbt`、`ui.mbt` 各 fetch/download/stream 调用点 | Project/interfaces/runtime/contracts/runner/reports/artifacts/live-action 的 JSON 会进入 state；report/artifact export 成功体是 attachment blob，project preview 请求是 plain text，artifact upload 是 raw bundle JSON 文本，plan/live-route 响应是 plain text。 | 只对 state-write response 解码，保留其余 media owner | response 是 JSON 不代表 request 或 download artifact 应被改变；blob 必须保持原 bytes。 |
| 本机 PROFINET shared DTO | `C:\Users\afate\profinet` commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`；`profinet_master_backend/shared/contract.mbt`、`profinet_master_frontend/app/main.mbt` | `ApiResponse`、`OpResult`、`DeviceView` 等在 shared 中同时 derive `ToJson/FromJson`；frontend `parse_response` 使用 `@json.from_json` 解码 backend 响应后才进入 model update。 | 采纳“同一类型双向 wire”，拒绝复制其单一大 response enum | Isochronon endpoint 与 domain owner 更多，应用聚合 decoder 而非把所有 feature 状态倒入 shared。 |
| Hurl/lifecycle | `isoproject/workbench_backend/api.hurl`、`scripts/workbench-{hurl,backend-api-smoke}.ps1` | Hurl 覆盖 status/schema/stateful HTTP，lifecycle 执行 served JS typed request builders/race guards，但尚未执行 response decoder 或用实际 resource body 验证它。 | 扩展 | 需同时证明 MoonBit unit 反例与实际 served bundle 可解码当前 backend body。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Aggregation owner | `mokomoking2501/isoproject/workbench_response_boundary` | 只依赖 shared endpoint 与 feature response packages，不依赖 backend/http/store | 依赖方向从聚合边界指向 domain owner，`workbench_shared` 仍保持浅层且可被所有 feature 导入。 |
| Decode result | `WorkbenchTypedResponseDecode` | `endpoint_id`、`http_status`、`accepted`、`state_write_allowed`、`canonical_json`、`issues` 与固定 no-live fields | 拒绝时不抛出跨 JS 异常，前端可输出稳定错误；接受时只返回 typed re-serialization 后的 canonical JSON。 |
| Endpoint dispatch | `workbench_decode_state_response(endpoint_id, http_status, text)` | 先用 shared endpoint lookup/status set，再按 enum 调用对应 feature `FromJson`、schema/http-status/boundary predicate | 同时防止未声明 status 与“JSON 形状正确但 endpoint 错位”。 |
| Resource predicates | feature-local `passes_no_live_boundary` / `passes_no_evidence_boundary` / `passes_no_open_boundary` | decoder 在 canonicalization 前执行 | 不把 no-live 规则复制到 JS；前端现有 identity/race 检查继续作为更高层状态机保护。 |
| Stream dispatch | `RuntimeRunnerStream` 分支依次 typed decode `WorkbenchRunnerEvent` / `WorkbenchRunnerGap` | WebSocket message 在 session/revision/cursor 处理前 | 防止 malformed frame 改变 cursor、terminal flag 或 retained event list。HTTP 409 upgrade 错误仍属 handshake，不写 browser state。 |
| JS bridge | `globalThis.IsoProjectWorkbenchApiResponses.decode` | MoonBit frontend `main` 安装；behavior `apiJson(endpointId, response)` 和 `decodeRunnerFrame(text)` 唯一调用 | 保留原生 DOM 与 race guards，只替换 wire-to-object 入口。 |
| Media exclusions | decoder 对 `WorkbenchPlan`、`WorkbenchLiveRoute` 与 report/artifact export 的 `200` attachment 返回 media-owner rejection；export JSON error 可 typed decode 但固定 `state_write_allowed=false` | plain text 仍 `.text()`，attachment 成功体仍 `.blob()`，raw upload/download 不改字节 | 防止为追求“全 typed”破坏 artifact byte fidelity，同时避免错误体重新绕回 raw JSON。 |
| Tests | package unit + frontend JS + served Node + Hurl/lifecycle | valid roundtrip；wrong type/missing/schema/status/no-live flip；实际 initial resources 由 served decoder 接受；旧 stateful 闭环不回归 | 分开 wire parser correctness、compiled bridge correctness 与 HTTP 状态机正确性。 |

## 风险与开放问题

- 为现有 public response struct 增加 `FromJson` 会带来 generated `.mbti` impl 变化；必须用 `moon info` 审查，不应新增字段或改变序列化形状。
- Typed canonicalization 会丢弃 backend 多发的未知字段；这是预期的向前兼容策略，但 required field/type/schema/no-live 不可宽松。
- Decoder 只保证单 response wire shape 和 domain boundary；project revision、session identity、monotonic sequence、async epoch 仍由 E5C6-E5C10 现有 frontend state machine 校验，不能被 canonicalization 取代。
- Browser plugin 若仍不可用，必须保留视觉/交互 residual；Node 只能证明 served decoder 和 response fixtures，不能替代 DOM 交互。
- E5C3B2/E5V/D57V/D1V/D2V/R1V 继续 Deferred/Blocked；typed decode 不证明 live provider、真实 timing、frame、pcap 或 device evidence。

## 实现目标

- `isoproject/workbench_response_boundary/{moon.pkg,decode,decode_wbtest}.mbt`：endpoint-aware typed decode、canonicalization、media exclusion 和 malformed/schema/status/no-live 反例。
- `isoproject/workbench_{shared,view,interface_discovery,project_document,runtime,contract_monitor,runner,report,artifact_bundle}/`：在原 response owner 增加 `FromJson` 与必要 boundary predicate，不改字段和 `ToJson`。
- `isoproject_workbench_frontend/app/{moon.pkg,main,ui,main_wbtest}.mbt`：安装 response bridge，REST/WebSocket state-write 入口改用 typed decoder，attachment/raw/plain-text 路径不变。
- `scripts/workbench-backend-api-smoke.ps1`：Node 执行 served response bridge，对 13 个实际 state resource、15 个 action、两个 attachment error 与实际 WebSocket frames 做接受/状态写入策略检查，并对 malformed/schema/status/no-live 做拒绝检查。
- `isoproject/workbench_backend/api.hurl`、`scripts/workbench-hurl-api.ps1`：保留完整 status/stateful/no-live HTTP gate，并断言 served bundle 含 response bridge 且无 raw state decoder。
- `isoproject/README.mbt.md`、`TASKS.md`：记录 response owner、media 排除、验证证据与 no-live 边界。

## 来源

- `TASKS.md`、`docs/Isochronon-architecture.md`、`docs/research/e1-engineering-framework-design.md`、`docs/research/e5c7-workbench-shared-contract-hurl.md`、`docs/research/e5c11-workbench-frontend-bundle-ownership.md`，访问日期 2026-07-11：engineering/runtime、shared contract、frontend ownership 与 live evidence 边界。
- `isoproject/workbench_shared/{contract,requests}.mbt`、`isoproject/workbench_{view,interface_discovery,project_document,runtime,contract_monitor,runner,report,artifact_bundle}/`、`isoproject_workbench_frontend/app/{main,ui}.mbt`，访问日期 2026-07-11：endpoint/status/schema、response `ToJson`、boundary predicate 与全部 state-write JSON 入口。
- `C:\Users\afate\profinet`，commit `251be360bd33f37c5fdbb734555cde7ebdd9611a`，无 `origin` remote，访问日期 2026-07-11：已检查 `profinet_master_backend/shared/{contract,validation}.mbt`、`profinet_master_backend/server/main.mbt` 和 `profinet_master_frontend/app/main.mbt` 的 `ApiResponse` 双向 wire 与 `parse_response`。
