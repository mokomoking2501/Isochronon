# K2-PLUGIN-CALL-CHAIN-SMOKE 插件化调用链验证研究

## 范围

- 任务：验证架构中 `virtual package`、`implement` / `overrides` 与 `extenum` 组合是否能承载外部协议资产插件化依赖链。
- 运行阶段：offline/static/smoke；本轮不接真实 MoonECAT runtime、PROFINET live、真实 NIC 或认证工具。
- 证据类别：本地 MoonBit 工具链、本地临时探针、本仓库最小验证包、架构文档。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 架构机制映射 | `docs/Isochronon-architecture.md` §5.1/§5.2/§5.4 | virtual package 用于编译期世界选择，trait object 用于运行期装饰器，extenum 用于开放词汇表。 | 采纳 | 用户明确指出这些机制就是为外部资产插件化准备的，不能把本地资产目录简单视作不可依赖。 |
| 本地标准库 virtual package | `%USERPROFILE%/.moon/lib/core/abort/moon.pkg`、`pkg.mbti` | 当前工具链使用 `options("virtual": { "has-default": true })`，virtual 接口文件为 `pkg.mbti`，接口项不写 `pub`。 | 采纳 | 修正架构文档旧 `moon.pkg.json` 示意，后续 slot 包按当前工具链语法实现。 |
| 临时探针 | `tmp_plugin_probe`，已删除源码，保留命令结论 | `implement` 包不能被普通包直接 import；最终入口包和测试包必须显式声明 `overrides`；extenum 扩展 constructor 属于扩展包命名空间；extenum 不能 `derive(Debug/Eq)`。 | 采纳 | 这些是调用链设计的硬约束，已经影响正式包拆分。 |
| 本轮验证包 | `lockwire/plugin_vocab`、`plugin_slot`、`plugin_mock`、`plugin_mock_vocab`、`plugin_smoke`、`plugin_smoke_cmd` | 核心开放词汇、virtual slot、slot implementation、companion vocabulary、consumer smoke、run smoke 已分层。 | 采纳 | 用最小包验证外部资产插件化依赖方向，不把 MoonECAT 直接塞进核心包。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 核心开放词汇 | `plugin_vocab` 风格包拥有 `extenum` 和中立 descriptor | `mokomoking2501/lockwire/plugin_vocab` | 核心可以识别内建构造子并用 `_` 跳过未知插件词汇，保持开放扩展。 |
| 编译期世界选择 | `plugin_slot` virtual package | `mokomoking2501/lockwire/plugin_slot/pkg.mbti` | 协议资产 implementation 由最终入口通过 `overrides` 选择，核心不绑定具体外部仓库。 |
| Provider implementation | `plugin_mock` 风格 `implement` 包 | `options("implement": ".../plugin_slot")` | implementation 包不能直接 import，强制它只作为 world provider 被选择，避免被普通代码偷用成硬依赖。 |
| Companion vocabulary | `plugin_mock_vocab` 风格普通包 | consumer/adapter 可 import | 插件扩展的 `extenum`、artifact helper、evidence helper 放在 companion 包，而不是 virtual implementation 包。 |
| Consumer smoke | `plugin_smoke` + `plugin_smoke_cmd` | `overrides` + run/test | 入口包必须显式选择 provider；验证命令能暴露缺失 override 或非法 direct import。 |

## 工具链结论

- `moon.pkg` 当前写法：virtual slot 用 `options("virtual": { "has-default": false })`；implementation 用 `options("implement": "mokomoking2501/lockwire/plugin_slot")`；入口或测试包用 `options("overrides": [ "mokomoking2501/lockwire/plugin_mock" ])`。
- virtual package 接口文件使用 `pkg.mbti`，需要 `package "..."` 头；接口项按 `.mbti` 语法写 `fn ...`，不写 `pub fn ...`。
- `implement` 包不能被普通包 import；需要可 import 的扩展 evidence 时，拆 companion package。
- `overrides` 不从被依赖包向最终入口自动继承；运行入口、测试入口或 smoke 包都要显式声明。
- `extenum` 不能派生 `Debug` / `Eq`；核心消费者必须用 wildcard 兜底未知扩展，不能把开放词汇当封闭状态空间。
- 当前 `moonc v0.10.1+a46be2066` 下，virtual 接口直接返回 extenum 扩展值曾触发 link 阶段 ICE；本轮采用“slot 返回普通 descriptor，companion 包提供 extenum evidence”的稳定形状。

## 风险与开放问题

- K2 只验证插件调用链形状，不验证真实 MoonECAT runtime evidence、真实 NIC、WKC/DC 或 pcap/tshark。
- 后续 MC1A 若把 provider 放进 `MoonECAT/` 分支，应保持同样分层：slot implementation 只给 `overrides`，可 import 的 evidence helper 放 companion 包。
- 架构中的 virtual package 示例需要从旧 `moon.pkg.json` 示意更新为当前 `moon.pkg` 语法。

## 实现目标

- `lockwire/plugin_vocab`：核心开放词汇和 `PluginAssetDescriptor`。
- `lockwire/plugin_slot`：virtual package slot 和 `pkg.mbti` 接口。
- `lockwire/plugin_mock`：示例 slot implementation。
- `lockwire/plugin_mock_vocab`：示例 companion vocabulary/evidence 包。
- `lockwire/plugin_smoke`：消费 slot 和 companion vocabulary，生成 `PluginCallChainReport`。
- `lockwire/plugin_smoke_cmd`：显式 `overrides`，用 `moon run` 验证最终入口调用链。
- `TASKS.md`、`docs/research/mc1-moonecat-medium-sixpack-feasibility.md`、`docs/research/protocol-stack-readiness-audit.md`、`docs/Isochronon-architecture.md`：回填插件化依赖方向。

## 来源

- `docs/Isochronon-architecture.md` §5.1/§5.2/§5.4，访问日期 2026-06-29：virtual package、两级注入、extenum 边界。
- `%USERPROFILE%/.moon/lib/core/abort/moon.pkg`、`%USERPROFILE%/.moon/lib/core/abort/pkg.mbti`，访问日期 2026-06-29：本地工具链 virtual package 语法。
- `moon 0.1.20260618`、`moonc v0.10.1+a46be2066`，访问日期 2026-06-29：本轮验证工具链版本。
- `lockwire/plugin_*`，访问日期 2026-06-29：本轮新增最小插件调用链验证包。
