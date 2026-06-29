# CL7 PCAPNG Wireshark Bridge 研究

## 范围
- 任务：在 CL6 `isotrace-text-v1` artifact 之上实现真实 `pcapng` writer/reader、自定义块映射，并用本机 Wireshark/tshark 解析验证。
- 运行阶段：offline/synthetic `TraceLog` → pcapng export/import → tshark parse；不进入真实 NIC、live capture、协议 dissector oracle 或硬件 tap。
- 用户补充：本轮明确“有 wireshark”，因此解除 CL7 对 tshark/Wireshark 可用性的 Deferred blocker，优先处理该项。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| CL7 backlog | `TASKS.md` `CL7-PCAPNG-WIRESHARK-BRIDGE` | 要求在 CL6 sidecar 入口上实现二进制 `pcapng` writer/reader，并用 Wireshark/tshark 做解析验证。 | 采纳 | 本轮目标是解除 CL6 的 `pcapng_blocker`，让 trace artifact 可被生态工具读入。 |
| CL6 artifact | `lockwire/trace/artifact.mbt`、`docs/research/cl6-pcapng-conformance-artifact.md` | `TraceArtifact` 已稳定导出 `# lockwire-trace-artifact-v1` 文本、sidecar、digest 与 import parser；CL6 明确未做二进制 `pcapng`。 | 采纳 | CL7 不重新定义 metadata，而是把 CL6 文本 artifact 作为 custom block 载荷，确保无损恢复。 |
| 架构决策 | `docs/Isochronon-architecture.md` §5.7 | `lockwire/trace` 长期主格式为 `pcapng`，自定义块保存 VTime、时钟域等 sidecar 数据，Wireshark/tshark 作为外部 decode oracle。 | 部分采纳 | 本轮达成容器与工具解析，不声称协议级 dissector oracle 或真实采集。 |
| Lockwire 计划 | `docs/lockwire-plan.md` §8.3、§13.4 | trace schema 需要 VTime/domain/RNG/backend，S3 验收要求 `pcapng` 能被 Wireshark/tshark 解析且 sidecar 能恢复 VTime/domain。 | 采纳 | 使用 EPB 承载合成 Ethernet 帧，用 custom block 恢复 Lockwire 全量 sidecar。 |
| pcapng 规范草案 | IETF `draft-tuexen-opsawg-pcapng-05` | pcapng 由 Section Header Block、Interface Description Block、Enhanced Packet Block 和扩展 block 组成；Custom Block 可承载私有数据。 | 采纳 | 最小 writer 只实现本轮需要的 SHB/IDB/EPB/Custom Block，跳过 option 解析。 |
| linktype 参考 | IETF pcap linktype 草案 | LINKTYPE_ETHERNET 的数值为 1。 | 采纳 | 使用 Ethernet linktype 让 tshark 能按普通二层帧解析合成事件包。 |
| 本机工具 | `C:\Program Files\Wireshark\tshark.exe -v` | TShark 4.6.3 可用，Wireshark 安装路径存在。 | 采纳 | 可执行外部 parse validation；`tshark -G wtap_encaps` 在该版本不可用，改用真实文件读取。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| pcapng writer | 纯 MoonBit 写 SHB + Ethernet IDB + 每事件 EPB + Lockwire Custom Block。 | `TraceLog::to_pcapng(seed~)`、`TraceArtifact::to_pcapng()`。 | 不引入 OS/FFI，native/wasm-gc 都可生成同一类 artifact；tshark 只是外部验证工具。 |
| pcapng reader | 顺序扫描 block，校验 section/interface/trailing length，从 custom block 解 UTF-8 文本 artifact。 | `parse_trace_pcapng(bytes)`。 | Reader 恢复的是 CL6 artifact，不需要从 synthetic Ethernet payload 反推出 trace 语义。 |
| sidecar 映射 | Custom Block body 使用 `PEN=0`、`payload_len`、UTF-8 `TraceArtifact::to_text()`。 | `pcapng_route=pcapng-epb+custom-block-sidecar-v1`。 | 有长度字段可避免 4 字节 padding 歧义；PEN 后续可换成正式分配值。 |
| Wireshark 可读性 | EPB 使用 LINKTYPE_ETHERNET，EtherType `0x88B5`，payload 为 event golden line UTF-8。 | `pcapng_linktype_ethernet()`、CLI `cl7-pcapng-hex`。 | Wireshark/tshark 可作为容器/帧解析 oracle；Lockwire metadata 仍由 custom block 提供。 |
| 验证工具入口 | CLI 输出 pcapng hex，不直接写文件。 | `moon run --target wasm-gc lockwire\cmd\main -- cl7-pcapng-hex --seed 42`。 | 避免在库代码引入文件系统，同时方便 PowerShell/CI 转为 `.pcapng` 后交给 tshark。 |

## 风险与开放问题
- 本轮只验证 pcapng 容器、Ethernet frame 和 Lockwire custom block 可读，不声称 EtherCAT/CANopen/PROFINET 等协议 dissector 已通过。
- Custom Block 的 Private Enterprise Number 暂用 `0`，后续若需要对外发布应申请或配置正式 PEN。
- EPB timestamp 以微秒写入，完整 `VTime`、`raw_ns`、clock domain 仍以 custom block 中的 CL6 artifact 为准。
- 当前 reader 不做 pcapng option 全量解析，也不解析外部真实 pcapng 的协议 payload；它只承诺读回 Lockwire 自己写出的 custom block。
- `TraceArtifactSidecar.pcapng_blocker` 在本轮变为 `None`，但外部 oracle fixture/live capture 仍由 W1B/W5 等后置任务承接。

## 实现目标
- `lockwire/trace/pcapng.mbt`：新增纯 MoonBit pcapng writer/reader、Custom Block parser、Ethernet synthetic packet builder。
- `lockwire/trace/artifact.mbt`：把 sidecar route 更新为 `pcapng-epb+custom-block-sidecar-v1`，清除 CL6 blocker。
- `lockwire/trace/trace_test.mbt`：覆盖 pcapng round trip、自定义块恢复、坏 pcapng 负例。
- `lockwire/cmd/main`：新增 `cl7-pcapng-hex`，作为外部 tshark 验证入口。
- `lockwire/Lockwire.mbt` 与 generated `.mbti`：re-export pcapng public API 并审计 public surface。
- `fieldbus_core/cia402_scenario_loop` 测试：更新对 `pcapng_blocker=None` 的期望。
- `README.mbt.md`、`lockwire/README.mbt.md`、`TASKS.md`：回填 CL7 能力和边界。

## 验证记录
- 本机工具：`C:\Program Files\Wireshark\tshark.exe -v` 返回 TShark 4.6.3。
- writer 文件验证：
  - 命令：`moon run --target wasm-gc lockwire\cmd\main -- cl7-pcapng-hex --seed 42` 生成 MoonBit writer 输出。
  - PowerShell 将十六进制转为 `%TEMP%\isochronon-cl7-writer.pcapng`。
  - 命令：`tshark -r %TEMP%\isochronon-cl7-writer.pcapng -T fields -e frame.number -e frame.len`。
  - 结果：tshark 解析出 `1 195`、`2 195`、`3 700`；前两帧来自 synthetic Ethernet EPB，第三帧来自 Custom Block。

## 来源
- `TASKS.md`，访问日期 2026-06-29：CL7 Deferred blocker 与验收边界。
- `docs/Isochronon-architecture.md` §5.7，访问日期 2026-06-29：trace 主格式和 Wireshark/tshark oracle 决策。
- `docs/lockwire-plan.md` §8.3、§13.4，访问日期 2026-06-29：trace schema、sidecar 与 pcapng 验收。
- `docs/research/cl6-pcapng-conformance-artifact.md`，访问日期 2026-06-29：CL6 artifact 与 blocker 边界。
- `lockwire/trace/artifact.mbt`、`lockwire/trace/trace.mbt`，访问日期 2026-06-29：现有 `TraceArtifact`、`TraceLog`、digest 与 golden line schema。
- IETF pcapng 草案，访问日期 2026-06-29：<https://www.ietf.org/archive/id/draft-tuexen-opsawg-pcapng-05.html>。
- IETF pcap linktype 草案，访问日期 2026-06-29：<https://datatracker.ietf.org/doc/html/draft-richardson-opsawg-pcaplinktype-00>。
