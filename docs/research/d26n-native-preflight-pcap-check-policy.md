# D26N 原生预检 pcap checker policy 研究

## 范围

- 任务：`D26N-NATIVE-PREFLIGHT-PCAP-CHECK-POLICY`。
- 运行阶段：Lockwire native preflight manifest 二次审计。
- 证据类别：本地脚本 / manifest policy / pcap checker command 结构；不包含 live NIC、tshark 或设备互操作证据。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D23N manifest checker | `scripts/check-native-preflight-manifest.ps1` | 校验 schema、counts、command status、exit code、stdout/stderr bytes、SHA256 与 no-live/live-attempt policy。 | 扩展 | 继续作为 evidence package 的唯一二次审计入口。 |
| D25N preflight gate | `scripts/native-live-preflight.ps1` | `-CheckPcapArtifacts` 会把 pcap checker 作为 `may_open_nic=false` command record 加入 manifest，并写 `pcap_artifact_check_requested`。 | 采纳 | manifest checker 需要能显式要求该 gate 已出现在证据包里。 |
| D24N pcap checker | `scripts/check-native-pcap-artifact.ps1` | checker 命令要求 `-PcapPath`，可用 `-RequireEtherType` 对齐 synthetic frame/filter。 | 采纳 | policy 检查 command shape，不重新解析 pcap 文件。 |
| D1V blocker | `TASKS.md` `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` | 真实 raw frame、pcap/tshark、权限实跑和设备互操作仍 locked。 | 部分采纳 | D26 只证明 manifest 对 pcap checker gate 可审计，不升级为 live evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 强制 pcap checker gate | `-RequirePcapArtifactChecks` | `scripts/check-native-preflight-manifest.ps1` | 实机归档后可要求 manifest 确实包含 pcap checker command。 |
| 命令安全边界 | checker command `may_open_nic=false` | manifest `commands` | pcap checker 只读本地文件，不应被计入 live open attempt。 |
| 命令形状 | command includes `check-native-pcap-artifact.ps1`、`-PcapPath`、`-RequireEtherType` | manifest `command` / `args` | 防止误把普通命令当成 artifact checker gate。 |
| 默认兼容 | 不传 `-RequirePcapArtifactChecks` 时保持旧行为 | no-live CI / 旧 manifest | D21-D24 已有 no-live manifest，不应因新增字段而失效。 |

## 风险与开放问题

- `-RequirePcapArtifactChecks` 对 no-live manifest 会失败，这是预期；no-live 路径没有 artifact，也不应伪造 checker 通过。
- policy 只检查 manifest 中的 checker command 形状与日志 hash；pcap 文件结构仍由 D24 checker 的 stdout/stderr 结果提供。
- 该检查不替代 Wireshark/tshark、真实设备、Linux raw socket 权限或认证 evidence。

## 实现目标

- `scripts/check-native-preflight-manifest.ps1`：新增 `-RequirePcapArtifactChecks` policy。
- `lockwire/README.mbt.md`：记录 live/manual 证据包可同时要求 live attempt 与 pcap checker gate。
- `TASKS.md`：归档 `D26N-NATIVE-PREFLIGHT-PCAP-CHECK-POLICY`，并回填 D1V 的证据包 policy 边界。

## 来源

- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-01：D23N manifest checker。
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-01：D25N `-CheckPcapArtifacts` command record。
- `scripts/check-native-pcap-artifact.ps1`，访问日期 2026-07-01：D24N pcap checker 参数形状。
- `TASKS.md`，访问日期 2026-07-01：`D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED` 的真实验证 blocker。
