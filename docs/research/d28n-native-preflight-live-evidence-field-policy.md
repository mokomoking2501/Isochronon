# D28N 原生预检 live evidence 字段策略研究

## 范围

- 任务：`D28N-NATIVE-PREFLIGHT-LIVE-EVIDENCE-FIELD-POLICY`。
- 运行阶段：Lockwire native preflight manifest 二次审计。
- 证据类别：本地脚本 / manifest stdout 字段策略 / 实机证据包后置审计；不包含本轮 live NIC、tshark 或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D23N manifest checker | `scripts/check-native-preflight-manifest.ps1` | 已校验 command status、exit code、stdout/stderr bytes 和 SHA256，但不解析 stdout 中的 `live_*_evidence` 字段。 | 扩展 | 实机证据包需要能拒绝“命令成功但 evidence 字段仍为 false”的情况。 |
| D26N pcap policy | `scripts/check-native-preflight-manifest.ps1` | `-RequirePcapArtifactChecks` 可强制 pcap checker command 进入 manifest。 | 采纳模式 | D28 继续采用可选强制策略，默认兼容 no-live 和旧 manifest。 |
| D27N environment policy | `scripts/check-native-preflight-manifest.ps1` | `-RequireEnvironmentSnapshot` 可强制工具链与工作区 provenance 完整。 | 采纳模式 | live evidence 字段策略应与环境策略组合使用，形成实机证据包 gate。 |
| CLI evidence 输出 | `lockwire/cmd/main/main.mbt` | Npcap/raw-socket 手动命令输出 `live_send_evidence`、`live_capture_evidence`、`live_roundtrip_evidence`、`live_roundtrip_pcap_evidence`、`artifact_evidence`、`frame_pool_evidence` 等字段。 | 采纳 | checker 可以读取 per-command stdout 日志并要求对应字段为 `true`。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、pcap/tshark、权限实跑和设备互操作仍 locked。 | 部分采纳 | D28 只补实机证据包的字段 gate，不在本轮生成实机证据。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| live 字段强制 | `-RequireLiveEvidenceFields` | `scripts/check-native-preflight-manifest.ps1` | 实机预检后可要求每个 `may_open_nic=true` command 的 stdout 包含该命令对应的 evidence `true` 字段。 |
| 命令到字段映射 | checker 内部 policy table | command `name` 与 stdout | 避免用“任意 evidence=true”误判 roundtrip/pcap/frame-pool 证据；每类命令有自己的必要字段。 |
| 默认兼容 | 不传 `-RequireLiveEvidenceFields` 时保持旧行为 | no-live CI / 旧 manifest | 本地 no-live 预检不应因为没有网卡 evidence 而失败。 |
| 组合 gate | `-RequireLiveAttempt -RequireLiveEvidenceFields -RequireEnvironmentSnapshot -RequirePcapArtifactChecks` | 实机 evidence package checker | 组合检查命令确实尝试 live open、输出 evidence 字段、环境完整、pcap artifact checker 已执行。 |

## 风险与开放问题

- 字段策略依赖 CLI 输出字段名稳定；后续 CLI 字段重命名必须同步 checker 和研究记录。
- `-RequireLiveEvidenceFields` 仍只解析本仓库 CLI stdout，不替代 Wireshark/tshark、真实设备互操作、认证或外部 oracle。
- 对 capture-only 命令，现场没有匹配帧时策略会失败，这是预期；实机验证应调整 filter、timeout 或流量源后重跑。

## 实现目标

- `scripts/check-native-preflight-manifest.ps1`：新增 `-RequireLiveEvidenceFields`，按 command name/args 校验 stdout evidence 字段。
- `lockwire/README.mbt.md`：记录实机 evidence package 推荐 checker 命令。
- `TASKS.md`：归档 `D28N-NATIVE-PREFLIGHT-LIVE-EVIDENCE-FIELD-POLICY`，并回填 D1V 的 evidence field gate 边界。

## 来源

- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：D23N/D26N/D27N manifest checker policy 结构。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：`may_open_nic` command record 与 per-command stdout 日志路径。
- `lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：Npcap/raw-socket CLI evidence 字段名。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
