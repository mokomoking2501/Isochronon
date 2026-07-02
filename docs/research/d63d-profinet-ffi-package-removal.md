# D63D PROFINET 旧 FFI 包删除研究

## 范围
- 任务：删除 `profinet_master/ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump` 三个旧 native FFI 包，并修正删除后暴露的 target gate。
- 运行阶段：协议栈清理 / provider harness seam / non-native fixture gate。
- 证据类别：本地代码审计、本地验证；不包含 live NIC、pcap/tshark、设备互操作或认证 evidence。

## 现有实现综述
| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| D63B4 命令迁移 | `profinet_master/cmd/main/moon.pkg`、`cmd/main/*` | `cmd/main` 的 live RT、recording、DCP helper 已转成 provider harness handoff 文本，不再 import 旧 `ffi/*` 包。 | 采纳 | 这让 CLI 层可以继续保留用户入口，但不在协议栈内打开 NIC。 |
| D63C 根 facade 迁移 | `profinet_master/moon.pkg`、`scan_native.mbt`、`gsd_native.mbt` | 根 `profinet_master` 包已移除 `ffi/rawnet` import，native scan/GSD live validation 变成 no-live handoff/default 空结果。 | 采纳 | 根 facade 不再是 rawnet owner，符合 protocol/runtime sans-I/O 边界。 |
| 旧 FFI 包 | `profinet_master/ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump` | 包目录只剩旧 native C ABI、MoonBit wrapper 与测试；当前 active import 已迁出。 | 拒绝保留 | 继续保留会让协议栈重新成为 live I/O owner，也会破坏 D1 已固化的 `protocol_import_free` 对称性。 |
| GSD 文件读取 | `profinet_master/gsd/file_native.mbt`、`profinet_master/gsd_native.mbt` | native target 能通过 C stub 读真实文件；non-native target 缺少 `read_text_file`/root GSD facade，导致 `--target all` 失败。 | 部分采纳 | 真实文件读取保留 native-only；non-native 只补 fixture-only fallback，避免协议层引入 live I/O。 |
| Lockwire/provider seam | `fieldbus_core/profinet_master_harness/harness.mbt` | D63A binding report 登记 rawnet/udpnet/pcapdump 到 Lockwire session/pcap writer 的映射。 | 采纳并收口 | D63D 后 descriptor 记录 `deleted:*` legacy surface，不再把已删除路径当 active code。 |

## 抽象与接口提案
| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 协议栈依赖方向 | 协议栈保持零 `lockwire` / `fieldbus_core` import | `profinet_master`、`MoonECAT` protocol/runtime 包 | 两边协议包的迁移面都很窄：MoonECAT 主要依赖 `pub(open)` trait，PROFINET 的 `dcp/rpc/frame/ar/io` 等已经接近 sans-I/O。 |
| 组合位置 | provider-owned harness descriptor | `fieldbus_core/profinet_master_harness` | `lockwire` 不认识具体协议栈，协议栈也不认识 `lockwire`；组合只发生在 harness seam。 |
| live CLI 代价 | live 命令迁到 harness entry | `list-ifaces`、`scan`、`rpc-b4*`、`pcap-baseline` | 代价是各栈 `cmd/main` 只留下 handoff，不再直接执行 live I/O；实际执行由 fieldbus/provider harness 交付。 |
| non-native GSD gate | fixture-only fallback | `profinet_master/gsd/file_fallback.mbt`、`gsd_file_fallback.mbt` | 让 `moon check --target all` 覆盖协议包，同时不把任意文件系统读取带进 Wasm/fixture target。 |
| 旧能力缺口 | 转为 Lockwire/provider wrapper requirement | `local_mac`、`last_rx`、`set_nonblock`、`sleep_until_micros`、Windows realtime affinity | 当前 active PROFINET package 不再调用这些符号；真正 live harness 若要恢复实时语义，应在 Lockwire native substrate 或 provider wrapper 闭合。 |

## 风险与开放问题
- 本轮没有打开 NIC，也没有产生 pcap/tshark、真实 PROFINET 设备、认证或 AR 会话 evidence。
- `@rawnet`、`@udpnet`、`@pcapdump` 仍作为 handoff `legacy_surface` 字符串保留，用于审计迁移来源；它们不是 active import。
- fixture-only GSD fallback 只接受仓库内既有 sample 路径片段，不能代表通用 Wasm 文件读取能力。
- `README.md` 在子仓库存在预先的 symlink/materialized typechange，本轮不纳入 D63D 提交。

## 实现目标
- `profinet_master/ffi/rawnet`、`ffi/udpnet`、`ffi/pcapdump`：删除旧 FFI 包文件。
- `profinet_master/moon.pkg`、`profinet_master/gsd/moon.pkg`：新增 non-native fallback target gate。
- `profinet_master/gsd_file_fallback.mbt`、`profinet_master/gsd/file_fallback.mbt`：补 fixture-only GSD fallback。
- `profinet_master/CLAUDE.md`：更新 agent 指导，明确 live I/O 由 provider harness/Lockwire 交付。
- `fieldbus_core/profinet_master_harness/harness.mbt`：把 legacy path 改成 `deleted:*` marker，避免 active code 继续指向已删除包。
- `TASKS.md`：把 D63D 从 Current 移入 Archived，并记录验证和 no-live 边界。

## 来源
- `TASKS.md`，访问日期 2026-07-02：D63D 验收条件、D63B/D63C 前置状态与 no-live 边界。
- `docs/research/d63a-profinet-lockwire-harness-descriptor.md`，访问日期 2026-07-02：旧 FFI surface 到 Lockwire/provider harness 的绑定审计。
- `docs/research/d63c-profinet-root-facade-native-detach.md`，访问日期 2026-07-02：根 facade 迁移和 `moon check --target all` 遗留 gate。
- `profinet_master/cmd/main/moon.pkg`，访问日期 2026-07-02：确认 `cmd/main` 已不 import `ffi/*`。
- `profinet_master/moon.pkg`、`profinet_master/gsd/moon.pkg`，访问日期 2026-07-02：确认 native/non-native target gate。
- `fieldbus_core/profinet_master_harness/harness.mbt`，访问日期 2026-07-02：确认 provider harness descriptor 的 deleted legacy marker。
