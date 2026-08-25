# ECAT2-R2E：006E Root Convergence

## Scope

- 核对nested `cef0aab`完成Base CoE cyclic/startup integration后，Isochronon root是否仍把
  MoonECAT旧`runtime`/`protocol`/`hal`/direct CLI或run-cyclic r2当作当前生产入口。
- 同步architecture/status/Class B matrix/decision ledger/TASKS与composition contract test。
- 不建立full-run project/manifest/runnable，不打开NIC/capture，不连接device。

## Current Code Survey

| Surface | Current fact | Decision |
| --- | --- | --- |
| nested final operation | `production_operation_catalog().run_cyclic()`为r3/result v3，core result v2 | root当前能力事实更新为r3 |
| existing root project | `exact_vt_ex_ca20_safeop_project_composition()`仍绑定`moonecat.safeop-readonly-pdo` r2/result v2及manifest v1 | 保持历史exact evidence contract，不得静默替换成full run |
| root full-run composition | 未找到full MainDevice r3 project/manifest/runnable/provider selection | `ECAT2-R2`继续Deferred |
| retired entry scan | current architecture/source不再消费tracked MoonECAT `runtime/protocol/hal/cmd/main`；命中只在历史TASKS/research记录 | 保留历史记录，不把它解释成current入口 |
| optional closure | 007 DC、008 multi-device recovery和P2-009/R4 historical SafeOp closure cleanup仍未完成 | 不声明Base MainDevice/Class B/release closure |

## Changes

- root architecture和capability status记录006E已完成PreOp drain/InitCmd/PDO download/readback及
  post-PDO inbound-first/round-robin/cutoff scheduler；run-cyclic升级r3/result v3。
- decision ledger ER03/ER04/ER07和Class B 401/402/404/501–505指向`cef0aab` deterministic
  implementation evidence，同时继续保留hardware/conformance gate。
- 新增composition test同时固定full MainDevice r3和历史SafeOp r2，证明两个operation不能因
  `RunCyclic` family相同而互相替代。
- `ECAT2-R2`继续Deferred：root仍缺full-run project/manifest/runnable/provider selection；
  `ECAT2-R4`只在007/008/R2 replacement后删除整个历史SafeOp private lifecycle closure。

## Audit

fresh-eyes audit结论为`PASS`：

- 未改写SafeOp manifest、policy、artifact decoder或历史hardware evidence digest；
- 未把nested fixture/simulation结果升级为live/timing/physical-output/Class B claim；
- current-source scan未发现MoonECAT legacy runtime/CLI生产入口；
- root只消费MoonECAT public typed operation contract，不解析PDO/SDO/WKC/ESM/ENI内容；
- 用户既有`isoproject/storage/native/ffi_storage_native.mbt`、
  `provider_profinet/trace_bridge/bridge.mbt`与nested repo drift未纳入。

## Validation

- `moon test workbench_server/composition --target all`四目标各19/19；
- `moon check --target all`为67个既有warning/0 error；workspace tests为1557/1557 wasm、
  1557/1557 wasm-gc、1558/1558 JS、1592/1592 native；
- package-boundary oracle为92 packages、222 sources、0 violation；targeted formatter、
  current-entry/schema scan、relative links和`git diff --check`均PASS；
- Hurl/lifecycle/bundle N/A：无server/API/frontend route变化。
