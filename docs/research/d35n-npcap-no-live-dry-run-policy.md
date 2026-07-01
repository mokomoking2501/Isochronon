# D35N Npcap No-live Dry-run Manifest Policy 研究

## 范围

- 任务：`D35N-NPCAP-NO-LIVE-DRY-RUN-POLICY`。
- 运行阶段：Lockwire native driver preflight manifest checker。
- 证据类别：本地 no-live dry-run、manifest/log/hash、stdout evidence token；不包含真实 NIC open、raw frame send/recv、pcap/tshark、设备互操作或认证。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Npcap send dry-run | `scripts/native-live-preflight.ps1`、`lockwire/cmd/main/main.mbt` | preflight 默认记录 `npcap send dry-run without interface or allow flag`，命令不传 `--iface` / `--allow-send`，stdout 包含 `attempted_open=false`、`send_attempted=false`、`live_send_evidence=false`。 | 采纳 | 这是插网卡前验证 send 安全阀的本地证据。 |
| Npcap roundtrip dry-run | `scripts/native-live-preflight.ps1`、`lockwire/cmd/main/main.mbt` | preflight 默认记录 `npcap roundtrip dry-run without interface or allow flags`，命令不传 `--iface` / `--allow-send` / `--allow-capture`，stdout 保持 send/capture/roundtrip evidence 全 false。 | 采纳 | 可证明没有双 allow 时不会尝试 live roundtrip，也不会伪造 roundtrip evidence。 |
| Npcap capture artifact dry-run | `scripts/native-live-preflight.ps1`、`lockwire/cmd/main/main.mbt` | preflight 默认记录 `npcap capture artifact dry-run without interface or allow flag`，命令不传 `--iface` / `--allow-capture`，stdout 包含 `pcap_write_attempted=false`、`artifact_evidence=false`、`live_capture_evidence=false`。 | 采纳 | 可证明 capture artifact 入口缺安全阀时不打开 adapter、不捕获、不写 pcap。 |
| D34N discovery policy | `scripts/check-native-preflight-manifest.ps1`、`docs/research/d34n-npcap-discovery-manifest-policy.md` | 已将 `npcap interface discovery` 纳入可选 checker policy，并明确 discovery 不是 live capture evidence。 | 扩展 | D35N 延续同一 checker 形状，把 no-live dry-run 安全阀也纳入二次审计。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Checker 开关 | `-RequireNpcapNoLiveDryRuns` | `scripts/check-native-preflight-manifest.ps1` | 需要插网卡前或实机归档后强制证明 dry-run 安全阀仍有效时启用。 |
| 命令集合 | 三个固定 command name | manifest `commands` | `native-live-preflight.ps1` 已稳定命名，可按 name 查找并校验每个 command 的 `may_open_nic=false` 与 args。 |
| stdout token | command-specific false evidence token | per-command stdout log | 避免“命令成功但其实尝试 open/send/capture/write”的回归。 |
| target 适用面 | native 与 wasm 都可检查 | checker 参数 | wasm fallback 与 Windows native no-live path 都应保持不打开 NIC；不要求 Npcap runtime 可用。 |

## 风险与开放问题

- 本 policy 不应该要求 `target=native`，否则会失去对 wasm/fallback no-live 安全形状的回归覆盖。
- 本 policy 只校验缺 interface/allow 的 dry-run 输出；显式 `--iface NAME --allow-*` 的 live evidence 仍由 `-RequireLiveAttempt` / `-RequireLiveEvidenceFields` 以及 D1V live validation 管理。
- 如果后续 preflight command name 改名，checker 需要同步更新；D35N 会把该命名当成 manifest schema 约束的一部分。

## 实现目标

- `scripts/check-native-preflight-manifest.ps1`：新增 `-RequireNpcapNoLiveDryRuns`，要求三个 Npcap dry-run command 存在、已执行通过、`may_open_nic=false`，并校验 args 不含 live open/allow flag。
- checker 解析 stdout，按 command 要求 `attempted_open=false`、`send_attempted=false`、`capture_attempted=false`、`pcap_write_attempted=false`、`live_*_evidence=false`、`artifact_evidence=false` 等 token。
- `lockwire/README.mbt.md`：把 no-live preflight checker 示例扩展为同时要求 Npcap discovery 与 no-live dry-run policy。
- `TASKS.md`：归档 D35N，并回填 D1V 仍 locked。

## 验收草案

- wasm no-live Npcap manifest + `-RequireNpcapNoLiveDryRuns` 通过。
- Windows native no-live Npcap manifest + `-RequireNoLiveAttempt -RequireEnvironmentSnapshot -RequireUdpLoopbackSmoke -RequireNpcapInterfaceDiscovery -RequireNpcapNoLiveDryRuns` 通过。
- 缺少 Npcap dry-run command 的 raw-socket-only manifest + `-RequireNpcapNoLiveDryRuns` 按预期失败。
- 篡改 Npcap dry-run args 的 manifest + `-RequireNpcapNoLiveDryRuns` 按预期失败。
- `moon fmt --check`、`git diff --check` 和 `git diff --cached --check` 通过。

## 来源

- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：`npcap send dry-run without interface or allow flag`、`npcap roundtrip dry-run without interface or allow flags`、`npcap capture artifact dry-run without interface or allow flag` 命令命名和参数。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：`npcap-send-smoke`、`npcap-roundtrip-smoke`、`npcap-capture-pcap` 的结构化 stdout 字段。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：D34N 后的 checker 扩展点和 stdout/hash 校验基础。
- `docs/research/d34n-npcap-discovery-manifest-policy.md`，访问日期 2026-07-01：Npcap discovery policy 先例与 no-live/live evidence 边界。
