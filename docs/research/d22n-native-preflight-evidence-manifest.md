# D22N 原生预检证据清单研究

## 范围

- 任务：`D22N-NATIVE-PREFLIGHT-EVIDENCE-MANIFEST`。
- 运行阶段：Lockwire native driver 手动验证工具。
- 证据类别：本地脚本 / JSON manifest / 命令日志；不包含实机证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D21N preflight runner | `scripts/native-live-preflight.ps1` | 统一执行 Npcap/raw socket discovery、no-live dry-run 和显式 allow 的手动命令，并在 stdout 标记 `may_open_nic=true/false`。 | 采纳 | 继续沿用同一入口，不新增另一套验证脚本。 |
| CLI report 输出 | `lockwire/cmd/main/main.mbt` | 各命令已经输出 `attempted_open`、`opened`、`live_*_evidence`、`artifact_evidence` 等字段。 | 采纳 | manifest 应保存原始 stdout/stderr 日志，不重新解释底层 evidence。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、pcap/tshark、权限实跑和设备互操作仍 locked。 | 部分采纳 | manifest 只补归档和审计能力，不解除真实验证 blocker。 |
| `-PlanOnly` 约定 | `docs/research/d21n-native-live-preflight-runner.md` | `-PlanOnly` 只打印命令矩阵，不执行命令。 | 采纳 | 保持无副作用语义，不在 plan-only 路径写 manifest。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 可归档证据 | `preflight-manifest.json` | `scripts/native-live-preflight.ps1` 非 `-PlanOnly` 路径 | 一次预检可以留下 target、adapter、allow flag、命令、exit code、日志 hash 和 artifact 路径。 |
| 原始输出保留 | per-command stdout/stderr logs | `_build/lockwire-live-preflight/logs/` | 避免只依赖终端滚动输出，后续 live run 可直接归档。 |
| 安全边界 | `may_open_nic_command_count` 与 `live_attempt_permitted` | manifest 字段 | 审计时能区分 no-live dry-run、plan-only 和显式 interface+allow 的 live/manual 尝试。 |
| 失败可诊断 | failed command record | manifest `run_status` / `run_error` / command `status` | 即使命令失败，也应保留已执行命令和日志路径。 |

## 风险与开放问题

- manifest 记录命令输出和接口名，归档前需要按项目需要判断是否包含本机接口标识。
- manifest/hash 只证明脚本命令和本地输出被记录，不证明 pcap/tshark、设备互操作、Linux raw socket 权限或认证。
- `-PlanOnly` 继续保持无文件输出；如需归档 plan，可后续另加显式 `-WritePlanManifest`。

## 实现目标

- `scripts/native-live-preflight.ps1`：非 `-PlanOnly` 路径写入 `preflight-manifest.json` 和 per-command stdout/stderr 日志。
- `lockwire/README.mbt.md`：记录 manifest/log 路径与证据边界。
- `TASKS.md`：归档 `D22N-NATIVE-PREFLIGHT-EVIDENCE-MANIFEST`，并回填 D1V 的本地证据归档能力。

## 来源

- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：D21N 预检 runner 与 `may_open_nic` 命令矩阵。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：Npcap/raw socket CLI report 字段。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
- `docs/research/d21n-native-live-preflight-runner.md`，访问日期 2026-07-01：`-PlanOnly` 与 no-live 边界。
