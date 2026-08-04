# AR7M4 MoonECAT `last_fun` 协议栈同步

日期：2026-08-04

## Scope

本任务先完成用户要求的前置动作：把 nested MoonECAT
`origin/last_fun` 最新端点 `7e7fba9` 合入当前
`isochronon-medium-sixpack`，再验证协议栈与 Isochronon workspace 的兼容性。
Nested merge commit 为 `9c2c5a4`。

本任务不执行 cyclic PDO 实机运行，不扩大 AR7V 的单从站 identity claim，也不把
EtherCAT 应用协议语义移动到 Lockwire。

## Existing Implementation Survey

| 层 | 同步结果 | 当前边界 |
| --- | --- | --- |
| EtherCAT DLPDU | 新增 `DatagramSession`/`DatagramIndexSource`，标准事务递增 index，legacy replay 固定零 index | MoonECAT-owned protocol session；Lockwire 只搬运 bytes |
| Mailbox/CoE | 新增 bounded `MailboxFrame`、通用 ERR、Channel U6、CoE service 1..8、独立 TX/RX Cnt 和 local `MailboxSession` | MoonECAT-owned application protocol |
| AP addressing | `auto_increment_address` 改为 16-bit 二补数；provider 多从站 fixture 同步解码 | 位置 `0/1/2` 对应 `0x0000/0xFFFF/0xFFFE` |
| Native transport | 上游 `hal/native`/NativeNic 变更未恢复 | Lockwire session + Isochronon composition owns NIC lifecycle |
| Capture artifacts | 上游根目录 3 个 pcapng + 1 个 NDJSON 未进入合并结果 | pcap/evidence 进入有界 artifact/CAS，不作为源码树临时文件 |

## Abstraction And Interface Proposal

下一阶段 PDO/SDO/DC 实机纵切必须以 MoonECAT stack-owned provider operation 为入口：

1. Isochronon 在运行前解析 exact project/profile/backend/target，消费 one-time permit；
2. Lockwire 打开 exact “以太网 2” Npcap session，并负责 clock、frame I/O、capture、
   cleanup；
3. MoonECAT provider 在同一 `DatagramSession` 中执行 ESI/SII/profile closure、ESM、
   mailbox、PDO、WKC、DC 等 EtherCAT 语义；
4. provider 返回 typed protocol facts/effects，独立 verifier 从 trace+pcap+tshark 生成
   scoped assessment/claim；
5. browser/workbench 只投影 application result，不另造第二套 runner 或协议模型。

`cmd/main/sdo_cycle_commands.mbt` 和 `nic_frame_trace.mbt` 当前仍是不可达 helper，
不得直接当作 live CLI。它们后续应迁入 provider operation，并去掉任意路径 evidence
写入，改用 composition 注入的 bounded evidence sink。

## Audit Result: PASS

- Nested fresh-eyes audit：Critical/High/Medium 0；Low 为 6 个保留 helper unused
  warning，已在 nested TASKS 登记后续迁移。
- `moon fmt MoonECAT`、targeted `moon info`、`moon check --target all`：PASS，0
  errors。
- workspace tests：wasm `3092/3092`、wasm-gc `3092/3092`、JS
  `3093/3093`、普通 PowerShell native `3255/3255`；native 未加载
  `vcvars64.bat`。
- nested `git diff --check`/`git diff --cached --check`：PASS；commit 为双 parent
  merge，第二 parent 精确是 `7e7fba9`。
- isolated `MOON_WORK=off moon check --target all` 尚不通过：registry
  `mokomoking2501/lockwire@0.1.0` 不含 `capture/pcapng`。这是 package publication
  blocker，不影响当前 workspace merge，但 M7 不得据此宣称发布闭环。

## Evidence Boundary

本轮未打开 NIC、未连接设备、未执行 cyclic PDO/SDO live operation、未测 WKC/DC
稳态、timing、reconnect、long-run、多从站或 true zero-copy，也未生成新的
pcap/tshark assessment/claim。这些仍由后续 MC1F/AR7 live slice 单独验收。
