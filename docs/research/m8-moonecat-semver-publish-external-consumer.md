# M8 MoonECAT 0.2.0 发布与外部消费者验证研究

## 范围

- 任务：把 `mokomoking2501/MoonECAT` 从 `0.1.0` 升到用户指定的 `0.2.0`，尝试 Mooncakes 发布，并验证 registry 安装的非本地消费者。
- 运行阶段：release/package registry；不涉及 NIC、设备、pcap 或实时 EtherCAT I/O。
- 证据类别：用户提供的 SemVer 规则、本地 module metadata/源码/CLI、Mooncakes publish 响应、隔离 consumer 的 build/run 输出。
- 版本裁决：用户最终明确要求 `0.2.0`。在 `0.y.z` 开发阶段，公共 API 尚未被视作稳定；本任务把不兼容变更通过 `0.1.0 -> 0.2.0` 明确发布。

## 现有实现综述

| 来源 | 位置 | 具体现有行为 | 采纳/拒绝 | 原因 |
| --- | --- | --- | --- | --- |
| 模块元数据 | `MoonECAT/moon.mod` | module name 为 `mokomoking2501/MoonECAT`，版本仍为 `0.1.0`。 | 采纳 | `moon.mod version` 是发布版本的规范来源。 |
| 根 facade/version API | `MoonECAT/MoonECAT.mbt`、`MoonECAT_test.mbt`、`MoonECAT_wbtest.mbt` | `pub let version` 和两类测试均固定 `0.1.0`。 | 采纳 | root public API 和 CLI/consumer 观察到的版本必须与 metadata 一致。 |
| 运行时软件版本 | `MoonECAT/runtime/master_od.mbt` | master object dictionary 的 `moonecat_sw_version` 固定为 `0.1.0`。 | 采纳 | 该软件版本属于库公开运行时 identity，应与发行版本同步。 |
| workspace 依赖 | `fieldbus_core/moon.mod` | 实施前 dependency pin 为 `mokomoking2501/MoonECAT@0.1.0`；已同步为 `@0.2.0`。 | 采纳 | 发布后的 dependency graph 必须请求新版本。 |
| 发布能力 | `moon publish --help`、`moon whoami` | CLI 提供 `moon publish --dry-run`/`--frozen`；当前登录用户是 `mokomoking2501`。 | 采纳 | 先 dry-run 再实际 publish，可记录 registry 的真实接受或拒绝结果。 |
| workspace 解析 | `moon.work` | `./MoonECAT` 是 workspace member，内部 check 会优先解析本地 source。 | 拒绝作为外部证据 | 需要工作区外临时 module，使用 `MOON_WORK=off` 和 `moon add` 证明 registry resolution。 |

## 抽象与接口提案

| 关注点 | 建议抽象 | 调用面 | 适配本仓库的原因 |
| --- | --- | --- | --- |
| 版本 source of truth | `moon.mod version = "0.2.0"` 与受测试保护的 `@MoonECAT.version` 一致 | module metadata、root facade、CLI/consumer | 保持现有公开 `version` 值 API，不引入新的兼容层。 |
| 依赖升级 | `fieldbus_core` 明确 pin `mokomoking2501/MoonECAT@0.2.0` | MVS dependency graph | 外部消费者和本地 workspace 均表达同一个发布契约。 |
| 外部验证边界 | 临时独立 module + `MOON_WORK=off` + `moon add` | Mooncakes registry resolver | 避免 `moon.work` member masking 本地 source。 |
| 发布证据 | dry-run、actual publish、consumer check/run/tree 的原始结果 | TASKS release evidence | 发布失败也成为精确 blocker，而不是以本地测试替代。 |

## 风险与开放问题

- `MoonECAT/` 是独立 Git worktree；已有 `docs/NATIVE_BACKEND_PLAN.md` 与 `docs/NATIVE_FFI_SAFETY.md` 变更不得覆盖。
- `repository = ""` 和无 tag 可能被 Mooncakes 接受或拒绝；只能通过真实 publish response 确认。
- 发布是外部不可逆状态改变；用户已明确要求“尝试发布”，因此仅在 dry-run 和本地验证通过后执行一次实际 publish。
- 外部 registry、认证或网络失败时，必须保持任务 `Blocked`，并且不能声称 nonlocal install PASS。

## 实现目标

- `MoonECAT/moon.mod`：发布版本改为 `0.2.0`。
- `MoonECAT/MoonECAT.mbt`、`MoonECAT_test.mbt`、`MoonECAT_wbtest.mbt`、`runtime/master_od.mbt`：同步公开版本字符串与测试。
- `fieldbus_core/moon.mod`：依赖 pin 改为 `mokomoking2501/MoonECAT@0.2.0`。
- 临时目录：创建不属于 `moon.work` 的 consumer，registry 安装并使用 `@MoonECAT.version`。

## 执行证据（2026-07-12）

- 版本面已同步：`MoonECAT/moon.mod`、根 facade 及其测试、`runtime/master_od.mbt` 都是 `0.2.0`；`fieldbus_core/moon.mod` 请求 `mokomoking2501/MoonECAT@0.2.0`。
- `moon -C MoonECAT fmt --check`、`moon -C MoonECAT check --target all` 和 `moon info MoonECAT --target all` 均通过。VC x64 开发环境下的 `moon test --target native` 运行完整 workspace，结果为 `3643/3643`，包含 MoonECAT suite。
- `moon -C MoonECAT package --list --frozen` 通过并列出实际发布 zip 内容。`repository = ""` 只产生 warning，不阻断包校验。
- 提升权限后的 `moon -C MoonECAT publish --dry-run --frozen` 获得服务端 `202 Accepted`（`Dry run completed successfully`，未产生变更）；Moon CLI 随后输出 `Error: moon publish failed` 并以 exit 1 退出，故如实记录该 CLI 异常。实际 `moon -C MoonECAT publish --frozen` 返回 `Server status: 200 OK`，exit 0。
- 新建 `%TEMP%/moonecat-registry-smoke-...` consumer，整个解析过程设定 `MOON_WORK=off`。初次 sandbox registry 索引未更新，因此执行一次 `moon update` 后，以 `moon add mokomoking2501/MoonECAT@0.2.0` 下载该版本。
- consumer 的 `cmd/main` 同时 import `mokomoking2501/MoonECAT` 和 `mokomoking2501/MoonECAT/protocol`；`moon check cmd/main --target all` 通过，wasm-gc 与 VC x64 native `moon run cmd/main` 都输出 `0.2.0`。`moon tree` 固定解析 `mokomoking2501/MoonECAT@0.2.0`。
- consumer `.mooncakes/mokomoking2501/MoonECAT/moon.mod` 声明 `name = "mokomoking2501/MoonECAT"`、`version = "0.2.0"`；该目录是普通目录，无 link target，且不指向 `Isochronon/MoonECAT`，因此上述验证是 registry dependency 而非 workspace member。

## 来源

- 用户提供的 SemVer 规则，访问日期 2026-07-12：`0.y.z` 开发阶段和用户指定的 `0.2.0` 版本裁决。
- `MoonECAT/moon.mod`、`MoonECAT/MoonECAT.mbt`、`MoonECAT/runtime/master_od.mbt`、`fieldbus_core/moon.mod`，访问日期 2026-07-12：当前版本面与 dependency pin。
- `moon publish --help`、`moon whoami`，访问日期 2026-07-12：可用发布命令和当前登录身份。
- `moon.work`，访问日期 2026-07-12：本地 workspace 解析不能作为 registry consumer 证据的原因。
