# D34N Npcap Discovery Manifest Policy 研究

## 范围

- 任务：`D34N-NPCAP-DISCOVERY-MANIFEST-POLICY`。
- 运行阶段：Lockwire native driver 本地预检与 evidence manifest。
- 证据类别：Windows native Npcap runtime/interface discovery、preflight manifest checker、no-live policy；不包含真实 NIC open、raw frame send/recv、pcap/tshark、设备互操作或认证。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Npcap interface listing | `lockwire/cmd/main/main.mbt` | `npcap-list-ifaces` 输出 `count`、`runtime_available`、`listing_supported`、`live_capture_evidence=false`、`label=native.npcap.interface-list` 和可复制 interface name。 | 采纳 | 这是插网卡前最接近实机验证入口的 discovery 证据，可证明 Npcap runtime 与 listing path 可用。 |
| Preflight runner | `scripts/native-live-preflight.ps1` | native/no-live 预检会记录 `npcap interface discovery` command，标记 `may_open_nic=false`，并归档 stdout/stderr hash。 | 采纳 | 已有 manifest 证据包，只缺 checker 对 Npcap discovery 的强制 policy。 |
| D33N UDP policy | `scripts/check-native-preflight-manifest.ps1` | `-RequireUdpLoopbackSmoke` 已能强制 native-only local command 存在并解析 stdout evidence token。 | 扩展 | D34N 复用同一模式，新增 `-RequireNpcapInterfaceDiscovery -MinNpcapInterfaceCount N`。 |
| D9N interface helper | `docs/research/d9n-npcap-interface-list-helper.md` | D9N 已把 interface listing 明确为“给手动 `--iface NAME` 提供可复制来源”，并保持 `live_capture_evidence=false`。 | 采纳 | 本轮不改变 D9N public API，只把它纳入二次审计。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| Checker 开关 | `-RequireNpcapInterfaceDiscovery` | `scripts/check-native-preflight-manifest.ps1` | 只在需要插网卡前 native readiness 审计时启用，默认兼容旧 manifest。 |
| 接口数量阈值 | `-MinNpcapInterfaceCount N` | checker 参数 | 允许本机至少发现一个 interface；CI 或无 Npcap 环境可不启用该 policy。 |
| stdout token | `runtime_available=true`、`listing_supported=true`、`live_capture_evidence=false`、`label=native.npcap.interface-list` | `npcap-list-ifaces` stdout | 保证 discovery 成功但不伪造成 live capture evidence。 |
| 命令安全阀 | `may_open_nic=false` + `npcap-list-ifaces` args | manifest command | 证明 discovery 不打开 live adapter，不触发 capture/send。 |

## 实现目标

- `scripts/check-native-preflight-manifest.ps1`：新增 `-RequireNpcapInterfaceDiscovery` 和 `-MinNpcapInterfaceCount`，要求 native target、存在 `npcap interface discovery` command、command 已执行通过且 `may_open_nic=false`、args 含 `npcap-list-ifaces`。
- checker 解析 stdout，要求 Npcap runtime/listing token、`live_capture_evidence=false`、`label=native.npcap.interface-list`，并校验 `npcap-list-ifaces count=N` 满足阈值。
- `lockwire/README.mbt.md`：把 no-live native evidence checker 示例扩展为同时要求 UDP loopback 与 Npcap discovery。
- `TASKS.md`：归档 D34N，并回填 D1V 仍 locked。

## 风险与开放问题

- 无 Npcap 或没有可枚举 interface 的机器会在启用 `-RequireNpcapInterfaceDiscovery` 时失败；这是预期的 native readiness gate，不应默认强制到 wasm/no-live CI。
- `npcap-list-ifaces` 只调用 Npcap runtime/listing path，不调用 `pcap_open_live`，因此不能证明 raw frame capture/send、BPF filter 生效、pcap/tshark artifact 或设备互操作。
- 真实 live NIC validation 仍需要 `--iface NAME` 与显式 `--allow-send` / `--allow-capture`，并继续由 D1V locked backlog 管理。

## 验收草案

- native preflight + `-RequireNoLiveAttempt -RequireEnvironmentSnapshot -RequireUdpLoopbackSmoke -RequireNpcapInterfaceDiscovery -MinNpcapInterfaceCount 1` 通过。
- wasm/no-live preflight 不启用 Npcap discovery policy 时继续通过；启用该 policy 时按预期失败，证明 native-only gate 生效。
- impossible min count 负例按预期失败。
- `moon fmt --check`、`git diff --check` 和 `git diff --cached --check` 通过。

## 来源

- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：`npcap-list-ifaces` 输出格式。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：`npcap interface discovery` manifest command。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：D33N 后的 manifest checker policy 扩展点。
- `docs/research/d9n-npcap-interface-list-helper.md`，访问日期 2026-07-01：Npcap listing 的 no-live 边界。
- `docs/research/d33n-udp-loopback-preflight-manifest.md`，访问日期 2026-07-01：native-only local policy 先例。
