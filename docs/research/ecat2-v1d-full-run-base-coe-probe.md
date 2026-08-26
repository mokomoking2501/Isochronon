# ECAT2-V1D full-run Base CoE probe调研与实现

日期：2026-08-26

## 问题与边界

V1C4 independent verifier要求`moonecat.base-coe`同时具有capture侧CoE projection和本次
application-owned成功结果，但R3B1原program只执行8个safe PDO cycle，provider artifact中的
`application_coe_results`为空。selected profile、mailbox capability、startup InitCmd或任意“无abort”
结果都不能证明本次exact application probe成功。

裁决保持既有owner边界：index、subindex、expected value、request/deadline/result bound与成功条件属于
MoonECAT；root只选择opaque descriptor，把digest编入composition/program并调用final provider seam；
Lockwire、generic VerificationRun、Workbench API和CiA 402 profile均不吸收CoE payload语义。

## 现有实现与采用方案

| 层 | 当前事实 | V1D处理 |
| --- | --- | --- |
| MoonECAT owner | nested `c7d793d`提供`ProviderBaseCoeReadProbe`、exact 8-cycle executor与strict matcher | 直接消费，不在root复制`0x1018:01`或LE32 value |
| asset/composition | `MoonEcatFullRunAssetBundle`原只固定template与operation | 显式持有opaque probe；asset、manifest v3和composition canonical digest都固定probe |
| program | 原program允许contract bound内任意positive cycle count | breaking升canonical schema 2，只接受provider completion budget的exact 8 cycles并公开probe digest provenance |
| execution | 原adapter调用`run_bounded_safe_cycles` | 改为`run_bounded_safe_cycles_with_base_coe_probe`，同一session/output authority/safe PDO/cleanup lifecycle不变 |
| verifier | 原root helper只接受任意completed SDO/SDO Info kind且无error字段 | 删除generic shape判定，只调用descriptor的`matches_success_artifact`并绑定exact network-plan digest |

provider manifest从`moonecat.run-cyclic.manifest.v2`/revision 2 breaking升为v3/revision 3；project
revision、runnable、composition与program digest相应变化。实验阶段不保留compat alias或旧manifest入口。

fresh-eyes审计又发现V1C4 verifier曾用最终`session_id`代替原始fresh nonce重建program；nonce参与
schema 2 digest，因此合法bundle必然被重建成另一program。现将canonical `MoonEcatFullRunProgram`
作为第13项固定owner evidence写入CAS，strict reopen后核对program digest与derived session；固定graph
相应从12/13升为13/14，assessment artifact closure从13/14升为14/15。verifier不再从session反推nonce，
并覆盖producer正向reopen及digest/session/canonical bytes篡改。

## 回归与审计重点

- asset probe必须与single binding的device node、physical position和profile digest一致；
- program 7/9/1001 cycles都在session/permit前拒绝，8 cycles固定probe digest；不同nonce仍产生不同
  session/config/permit closure；
- 四mode no-live fixture实际产生provider artifact，并由同一个opaque matcher确认唯一success结果；
- verifier不再拥有application CoE result kind白名单，也不能用startup mailbox traffic替代probe；
- canonical Program必须从CAS重开并与manifest、receipt、oracle request及bundle session一致；
- root非文档源码不得出现probe index/subindex/value常量；
- verifier release必须重建、复制到fixed deployment path，并与source/pin三方hash一致。

## Validation

- nested MoonECAT commit `c7d793d`：provider四target各`59/59`、simulation各`6/6`、CoE各
  `34/34`；standalone consumer为`1022/1022/1022/1044`；nested fresh-eyes audit `PASS`。
- root targeted：composition四target各`46/46`；verifier native`10/10`；composition/verifier/
  fixture/deployment聚合native`66/66`；full-run fixture四target各`7/7`。
- root workspace：`moon check --target all`为149个既有warning、0 error；`moon test --target all`
  为wasm`1627/1627`、wasm-gc`1627/1627`、JS`1628/1628`、native`1679/1679`。
- workspace外provider composition consumer为`1615/1615/1615/1667`；package boundary四target
  各`25/25`，oracle为99 packages、222 sources、54 required interfaces、0 violation。
- `moon fmt --check`、`moon info`及public `.mbti` review、root CoE payload/retired helper/stale manifest
  scan、`git diff --check`均`PASS`。
- verifier release二次build无额外work；source/deployment/pin SHA-256均为
  `fccfb1dbd845a58bfad506bdb97b86c698c45d372258d56afd6410cd97ef3c0e`。
- 9095 lifecycle通过9-request Hurl、typed client、deterministic frontend bundle；gzip 107971 bytes，
  SHA-256 `33b9aefa2a50cb306a69b7cb3bc153a9d8f3da755d56d7f28103171bb7bf79e0`，server stop
  gate `PASS`。9094新版no-live server由Edge extension只读确认new project/runnable/composition/plan
  digest、Verify可见/可用、EtherCAT StartRun仍blocked、console warning/error 0；未点击action。
- fresh-eyes audit先发现并修复1项High：verifier不得把derived session当原nonce；最终复审`PASS`，
  Critical/High/Medium/Low未解决项均为0。

当前实现与fixture均不打开NIC、dumpcap或设备；Simulation/Replay/Fault/native-contract仍固定
`live/runtime/physical-output/wire-timing/external-evidence=false`，不会产生Passed assessment或claim。

## Sources

- `MoonECAT/docs/research/ecat-p2-013-provider-base-coe-probe.md`与nested `c7d793d`，访问日期
  2026-08-26：provider descriptor、executor、matcher、fixture和owner边界。
- `workbench_server/composition/moonecat_full_run_{asset,project,operation}.mbt`，访问日期
  2026-08-26：root asset/composition/program/session/permit closure。
- `workbench_server/cmd/ar7v_verifier/full_run.mbt`，访问日期2026-08-26：independent nine-scope
  assessment与Base CoE gate。
- `TASKS.md` `ECAT2-V1C4`、`ECAT2-V1D`、`ECAT2-V1V`，访问日期2026-08-26。
