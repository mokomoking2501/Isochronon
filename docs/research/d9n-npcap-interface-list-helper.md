# D9N Npcap Interface List Helper 研究

## 范围

- 任务：`D9N-NPCAP-INTERFACE-LIST-HELPER`。
- 运行阶段：Lockwire native driver / Windows Npcap interface discovery / manual live validation preparation。
- 证据类别：本地 `lockwire/driver/native`、本地 CLI、D3N runtime probe/listing、D8N manual live smoke。
- 目标：把 D3N 已有的 `name<TAB>description\n` interface listing 包成结构化 `NativeNpcapInterfaceInfo` / report，并提供 CLI `npcap-list-ifaces`，让 D8N 的 `--iface NAME` 有本地可复制来源。
- 非目标：不打开 adapter，不 capture/send，不生成 pcap/tshark evidence，不关闭 D1V blocker。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| Npcap C listing | `lockwire/driver/native/stub_npcap_windows_listing.c` | 返回 `name<TAB>description\n` 文本；底层只调用 `pcap_findalldevs` / `pcap_freealldevs`。 | 采纳 | 已满足安全发现接口，不需要新增 C ABI。 |
| MoonBit probe | `native_npcap_runtime_probe()`、`native_npcap_list_interfaces_text()` | 当前只输出原始文本和 count/digest，没有结构化列表。 | 扩展 | D8N 手动 smoke 需要稳定地复制 interface name。 |
| CLI | `lockwire/cmd/main/main.mbt` | 已有 `npcap-live-smoke --iface NAME`，但没有 listing 命令。 | 扩展 | CLI 是最短人工验证路径，应该先列接口再复制 `name`。 |
| PROFINET UI 经验 | 既有记忆中 `list-ifaces` / `pcap-name<TAB>description` 经验 | 人工选择 NIC 时应展示 pcap name 与 description，不伪造默认接口。 | 采纳 | 避免在 Lockwire 中猜测“默认网卡”。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 结构化接口 | `NativeNpcapInterfaceInfo { name, description }` | `lockwire/driver/native` public API | 保留 C 返回的 pcap interface name，description 只作人工辅助。 |
| 列表报告 | `NativeNpcapInterfaceListReport` | tests / CLI / README | 汇总 native backend、runtime availability、interface count、digest、live evidence=false。 |
| 文本 parser | `native_npcap_parse_interfaces_text(text)` | package-local tests | 允许 wasm/fallback 下用 fixture 测 parser，不依赖真实 Npcap。 |
| CLI | `npcap-list-ifaces` | `lockwire/cmd/main` | 输出 `index<TAB>name<TAB>description`，可直接复制 name 给 D8N。 |

## 风险与开放问题

- `pcap_findalldevs` 仍依赖 Windows Npcap runtime；无 Npcap 时必须返回空 report，而不是失败整个 CLI。
- description 可能为空或包含特殊字符；CLI 只做 tab-separated 文本，不承诺机器可逆格式。
- interface name 可能包含 Windows `\Device\NPF_{...}`，必须原样保留。
- 该任务只解决“选择接口名”，不证明真实 capture/send 或 pcap/tshark。

## 实现目标

- `lockwire/driver/native/native.mbt`：新增 `NativeNpcapInterfaceInfo`、`NativeNpcapInterfaceListReport`、`native_npcap_parse_interfaces_text()`、`native_npcap_interface_list_report()`。
- `lockwire/driver/native/native_test.mbt`：覆盖 parser fixture 与 fallback/no-live 边界。
- `lockwire/driver/native/native_wbtest.mbt`：覆盖 native report 与 no live boundary。
- `lockwire/Lockwire.mbt`、`Lockwire_test.mbt`：root facade re-export 与 smoke。
- `lockwire/cmd/main/main.mbt`：新增 `npcap-list-ifaces` CLI。
- `lockwire/README.mbt.md`、`TASKS.md`：记录使用方式、验收和 D1V blocker。

## 来源

- `TASKS.md`，访问日期 2026-07-01：D1V / D8N 当前边界。
- `docs/research/d3n-npcap-runtime-probe.md`，访问日期 2026-07-01：Npcap runtime probe 与 interface listing 证据。
- `docs/research/d8n-npcap-manual-live-smoke.md`，访问日期 2026-07-01：手动 smoke 需要显式 interface name。
- `lockwire/driver/native/stub_npcap_windows_listing.c`，访问日期 2026-07-01：`name<TAB>description\n` C listing 格式。
- `lockwire/driver/native/native.mbt`、`lockwire/cmd/main/main.mbt`，访问日期 2026-07-01：当前 native report 和 CLI surface。
