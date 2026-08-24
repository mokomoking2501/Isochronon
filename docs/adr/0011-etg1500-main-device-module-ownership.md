# ADR-0011：ETG.1500 MainDevice 等级与模块所有权

## Status

Accepted, partially superseded by ADR-0012 — 2026-08-24

本 ADR 部分取代 ADR-0010 对 `Base Master Closed`、抽象 `Nic`、MoonECAT provider
implementation 和 cleanup/evidence 顺序的粗粒度决定；ADR-0010 的唯一 production path、
safe output、scoped assurance、无兼容层和 Lockwire/MoonECAT 领域边界继续有效。

ADR-0012 进一步把 Class B 改为 implementation baseline、feature 301 固定为 ENI reading，
并拆开 Configuration Function 的 ENI generation 与 Network Plan Compiler 的 runtime lowering；
这些具体决定以 ADR-0012 为准。

## Decision

1. 产品里程碑正式命名为 `Base MainDevice Closure`，以 ETG.1500 D(R) 1.0.2 中定义的
   **Master Class B v1.0.0** 为最低外部可核对目标，并用 feature-ID matrix 记录
   `required | selected | not-selected | optional-pack`。在 matrix、implementation、validation
   与适用 evidence 均闭合前只称 target，不声明 Class B conformance。
2. MoonECAT 分离 `EtherCAT Configuration Function`、`EtherCAT MainDevice Core` 和
   `Isochronon Provider Integration`。前者把 bounded activated ESI/SII/ENI/project intent 编译为
   immutable `EtherCatNetworkPlan`；MainDevice Core 只消费 plan 和 already-running link port；
   `isochronon_provider` 只拥有 operation/manifest/Lockwire adapter/result normalization/assurance decoder。
3. ETG.1000 DLL 与 AL package dependency 固定为 `coe -> mailbox -> datalink`。SII/FMMU 不进入
   `mailbox`，CoE/FoE/EoE/SoE/AoE/VoE 不进入 protocol-neutral mailbox package；optional protocol
   以独立 package 和 pre-run catalog selection 交付。
4. MoonECAT 的 injected I/O interface 不包含 `open_`、`close`、Clock、sleep、FileAccess、interface
   selector、backend catalog 或 buffer-pool lifecycle。Lockwire 拥有这些运行机制；MainDevice 只提交
   exact frame、按 absolute deadline poll/wait，并返回 typed protocol result。
5. ETG.2100 full ENI 是可激活的完整 engineering candidate；当前 identity/count
   `ConfigurationModel` 只能命名为 validation summary，不能作为 ENI import 或 runtime plan 证据。
   host Configuration Function 可解析 XML，embedded 只需读取 canonical precompiled plan。
6. breaking owner/API cleanup 必须发生在 Workbench final binding 和 V1–V3 hardware evidence 之前；
   否则改变 exact production path 的提交必须重新执行相关 live evidence。历史 artifact decoder 可以
   bounded 保留，旧 production executor 不保留。
7. ETG.1510 diagnosis、ETG.1700 CP 12/3/4 TSN、Motion/CiA 402、FoE/EoE/SoE、FSoE、
   EtherCAT P、EAP、redundancy/Hot Connect/device replacement 均为独立 optional product/feature
   track；但 catalog 必须解析规范条件依赖，例如选择 ETG.1510 client access 会使 ETG.8200
   Mailbox Gateway 成为该 selection closure 的 Required dependency。Lockwire 可拥有通用 IEEE 802.1AS/TSN runtime 与 measurement；MoonECAT
   `ethercat_tsn` pack 拥有 EtherCAT segment/stream adaptation 和 DC/gPTP interpretation。

## Consequences

- 当前 006A codec 迁入最终 `coe/` package 后再提交；随后在 006B 前插入 engineering、
  datalink/mailbox、link-port、MainDevice-core、legacy-runtime/optional-pack cutover slices。
- `device_profile -> runtime` 依赖倒置、`runtime.Runtime`/`EtherCatEsmSession` 双 executor、
  `hal.Nic.open_/close` 和 `isochronon_provider` 内 stack implementation 都是迁移对象，不再延后到
  hardware evidence 之后。
- ETG specification、unit/replay/simulation、live device evidence、interoperability 与 official
  conformance certificate 继续是不同证据类别。

## Rejected Alternatives

- **继续在 `mailbox/protocol/runtime/isochronon_provider` 上叠加 006B–006E**：会把新 Base CoE
  接到错误 seam，并要求未来再次迁移全部状态 owner。
- **把旧 `ConfigurationModel` 扩大宣传为 ENI import**：它没有完整 init/cyclic/process-image/
  mailbox policy，无法按 ETG.2100 boot/run network。
- **先取得硬件 evidence 再删除旧 executor/owner**：evidence 将绑定被删除的 path，不能证明最终产品。
- **以 Class A 为 Base closure**：Class A 要求的 EoE/FoE/SoE/DC 等集合与已裁决的 optional-pack
  产品策略冲突；Class B + explicit selected features 更精确。
