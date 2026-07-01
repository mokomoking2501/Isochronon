# D40N Native No-live Readiness Gate 研究

## 范围
- 任务：把已有 native preflight runner 与 manifest checker 组合成一键 no-live readiness gate。
- 运行阶段：native no-live preflight；插网卡前本地证据包。
- 证据类别：本地脚本、CLI 输出、manifest/checker 日志。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| preflight runner | `scripts/native-live-preflight.ps1` | 可运行 `udp-loopback-smoke`、`npcap-list-ifaces`、Npcap send/roundtrip/capture no-live dry-run，并生成 `preflight-manifest.json` 与 stdout/stderr logs。 | 采纳 | 已经是插网卡前 evidence package 的生成入口。 |
| manifest checker | `scripts/check-native-preflight-manifest.ps1` | 可强制 `-RequireNoLiveAttempt`、`-RequireEnvironmentSnapshot`、`-RequireUdpLoopbackSmoke`、`-RequireNpcapInterfaceDiscovery`、`-RequireNpcapNoLiveDryRuns`。 | 采纳 | 正好覆盖 no-live readiness gate 需要的本地安全阀与环境证明。 |
| README 命令 | `lockwire/README.mbt.md` Quick Start | 目前列出 runner 与 checker 两步命令。 | 扩展 | 用户需要“随时连网卡验证”的入口；两步命令容易漏 checker policy。 |
| D1V locked evidence | `TASKS.md` Locked Validation Backlog | 真实 raw frame、pcap/tshark、权限实跑、设备互操作与认证仍为 Blocked。 | 保留 | D40N 不打开 NIC，也不能替代真实 live evidence。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 一键入口 | `scripts/native-readiness-gate.ps1` | PowerShell script | 避免用户手动拼 runner/checker 参数；保留 manifest/log 证据包。 |
| 默认策略 | no-live native Npcap readiness | `-Adapter npcap`、`-Target native` | 当前 Windows 开发环境的主要实机准备路径是 Npcap；raw socket 权限实跑仍属于 D1V。 |
| 输出报告 | `readiness-summary.json` 与 stdout summary | `_build/lockwire-native-readiness` | 给后续实机前检查一个固定可归档入口。 |
| 安全边界 | 禁止默认 live attempt | checker `-RequireNoLiveAttempt` | 保证 readiness gate 不会因为缺接口名而误打开 NIC。 |

## 风险与开放问题
- native target 仍需要调用方先加载 MSVC 环境，例如 `vcvars64.bat`；脚本不负责安装或加载工具链。
- Npcap discovery 依赖本机 Npcap runtime；若机器未安装 Npcap，readiness gate 应失败，而不是降级为通过。
- raw socket Linux 权限、真实 pcap/TShark、设备互操作与认证仍由 `D1V` locked validation 约束。

## 实现目标
- `scripts/native-readiness-gate.ps1`：调用 runner 与 checker，生成 summary。
- `lockwire/README.mbt.md`：把 Quick Start 的 no-live 两步命令补成一键 readiness gate。
- `TASKS.md`：D40N 完成后归档，保留 D1V blocker。

## 来源
- `scripts/native-live-preflight.ps1`，访问日期 2026-07-02：preflight evidence package 生成入口。
- `scripts/check-native-preflight-manifest.ps1`，访问日期 2026-07-02：manifest policy checker。
- `lockwire/README.mbt.md`，访问日期 2026-07-02：当前手动命令面。
- `TASKS.md`，访问日期 2026-07-02：D1V locked validation 边界。
