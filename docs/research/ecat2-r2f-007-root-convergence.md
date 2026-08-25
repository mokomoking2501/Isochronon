# ECAT2-R2F：007 Root Convergence

## 范围

- 输入：MoonECAT nested commit `af9051f`，完成 `ECAT-P2-007-DISTRIBUTED-CLOCKS`。
- root只同步public contract、显式FreeRun binding、exact digest、architecture/status/Class B matrix和
  task dependency；不在root解析ESI/ENI/DC register/WKC，不增加full-run project或provider executor。
- 本任务不打开NIC/capture、不连接设备，也不产生DC hardware/wire/external timing或clock conversion
  evidence。

## Nested Contract Delta

| Surface | 006E | 007 `af9051f` |
| --- | --- | --- |
| `EtherCatNetworkPlan` | v3 | v4，增加per-device selection和aggregate DC bounds |
| `moonecat.run-cyclic` | revision 3 | revision 4 |
| provider result | `moonecat.run-cyclic-result.v3` | `moonecat.run-cyclic-result.v4` |
| core result | `moonecat.main-device-run-result.v2` | `moonecat.main-device-run-result.v3` |
| assurance scopes | cyclic Tx/RxPDO/WKC | 另增加DC register configuration/lock |
| timing claim | false | 仍为false；只新增DC-register和host-link observation facts |

## Root Changes

四个root `MoonEcatDeviceConfig` construction显式传入FreeRun；binding v3因此产生新的current
closure digest：

- SafeOp asset bundle：`7ff118fe774fa0bbdfe5b8337119f5a73524c09dd22196f4d477e9267da62eca`；
- provider manifest：`51e941828233fa31063fd8ddaebecbac611d59a73df1fcca3f81a9ae52718b36`；
- project composition：`9f1cf8c03a9c7935151c9ca89e08ac915460f9040eaba0db56cc66628b85b499`。

这不是历史SafeOp r2 claim的升级或重签。现有project/manifest仍只选择
`moonecat.safeop-readonly-pdo` revision 2/result v2；root contract test固定它不能被run-cyclic r4
静默替换。R2仍等待008和full-run project/manifest/runnable/provider selection。

## Current Entry Recheck

current tracked MoonECAT tree不存在`runtime/`、`protocol/`、`hal/`或`cmd/main/` production package。
current architecture固定入口为IsoProject/composition拥有的running Lockwire `LinkSession` →
MoonECAT `LockwireEtherCatLinkAdapter` → final `main_device`。两类容易误读的命中已明确分类：

- `MoonECAT/cmd/eni_json`只做host offline ESI/full-ENI conversion，不打开NIC、不生成plan、不运行
  MainDevice；
- root `workbench_server/cmd/main`是localhost application host，不是MoonECAT provider CLI，也不spawn
  provider command。

`TASKS.md`和`docs/research/**`中的旧runtime/CLI路径只属于历史Done记录或归档，不是current入口。

## Audit

fresh-eyes audit/review首轮由workspace test发现3个stale exact assertion：run-cyclic仍断言r3/v3，
SafeOp asset/manifest/composition仍钉旧binding digest。全部按stack-owned public contract与current
closure重新固定，并增加两个DC register scope断言。current-entry、claim-boundary和owner scan未发现
第二runtime/CLI或root协议解析。最终`PASS`，Critical/High/Medium/Low未解决项均0。

## Validation

- `moon check --target all`：67个既有warning、0 error。
- workspace tests：wasm `1570/1570`、wasm-gc `1570/1570`、JS `1571/1571`、native
  `1605/1605`。
- `workbench_server/composition`四目标各`19/19`；`lockwire/test/package_boundary`四目标各
  `24/24`。
- nested targeted DC相关packages四目标各`83/83`；nested commit前`moon info`、public `.mbti`、
  formatter和`git diff --check`均通过。
- Hurl/lifecycle/bundle不适用：没有HTTP route、server lifecycle、frontend或artifact schema变化。
- 两处既有root用户code drift、nested `.github/skills`和untracked `cmd/main/`均未纳入。
