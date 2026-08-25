# ECAT2-R2D EtherCAT 全量资料二次架构复审研究

## Scope

- Task：在 `MoonECAT/References/` 扩充到完整规范、schema、样例和派生文本，并补入
  `MoonECAT/Reference_Project/` 多个 MainDevice 实现后，重新审查 Class B baseline、
  Configuration Function、ENI→runtime plan、package seam 和 nested task tree。
- Runtime stage：architecture/task planning only；不实现协议、不打开 `LinkSession`/NIC/capture，
  不读取或写入设备。
- Evidence class：local normative PDF/XSD/XML、OCR Markdown、reference implementation source、
  current code/public `.mbti`/task graph。规范裁决优先级固定为 PDF/XSD/XML，其次 OCR Markdown，
  reference implementation 只提供实现形状，不覆盖规范。

## Reference Corpus Classification

| 类别 | 本地资料 | 本次用途 | 不得推导 |
| --- | --- | --- | --- |
| Base normative | ETG.1000.1–.6、ETG.1020 V1.5.0、ETG.1500 D(R) 1.0.2 | DLL/AL/ESM、Class B v1.0.0 baseline | 资料存在不等于实现或 conformance |
| Engineering normative | ETG.2000 V1.0.18、ESI schema V1.21、ETG.2010 V1.0.3、ETG.2100 V1.0.3、ENI schema V1.7 与 sample configs | ESI/SCI/SII/ENI 角色、schema、command/order/process image | OCR 或 summary 不替代 schema validation |
| Optional product/profile | ETG.1030/.1、1510、1700 draft、5001/5003、5100/5120、6010/6100、8200 | optional capability dependency/catalog | 不进入 Base baseline |
| Qualification | ETG.7000/7010/7020/7030/7200/7300/9001/9003/9100 | in-house CTT、ETC、interoperability、marking 分层 | unit/live smoke 不等于 certificate |
| Informative | ETG.2200、Compendium、poster、ESC overview | 导航、实现风险和术语交叉检查 | 不覆盖 normative clause |
| Implementation references | SOEM `a7c74ce`、EtherCrab `c5af1e9`、GatorCAT `9fe226e`、IgH `2543cc55`、CherryECAT `22e89c1`、EtherCAT.NET `c64f0f9` | scanner/ENI/MainDevice、internal FSM、link seam 的可实现形状 | 任一实现的缺省或 bug 不成为产品规范 |
| Vendor/assets | VT、Renesas、ESI examples、ENI samples | multi-model、companion asset、command/cyclic fixtures | 单设备 fixture 不代表通用支持 |

`MoonECAT/References/` 当前约 1.85 GB、4702 files，包含大量逐页 JPG/JSON/OCR 派生物，
且被 nested `.gitignore` 排除。它是本地研究证据，不是运行时 catalog、发布输入或可执行依赖；
其中 `.exe`/`.zip` 不在本任务执行。

## Existing Implementation Survey

| Source | Location | Concrete behavior | Adopt/Reject | Reason |
| --- | --- | --- | --- | --- |
| Class B applicability | ETG.1500 §4.1–4.5 | Class B 是资源不足以满足 Class A 的最小 MainDevice class；class 与 feature pack 必须带版本 | Refine | 框架可用 Class B v1.0.0 作最低 implementation baseline，但不能把所有 host/embedded release 预先分类为 Class B |
| feature 301 | ETG.1500 §5.5.1 | online configuration 与 ENI import 二选一；ENI 来自 Configuration Tool | Replace current selection | 已选择 full ENI import，不应再强制第二个 online configuration truth |
| boot compare | ETG.1500 §5.5.2/.3/.5 | MainDevice 仍须按配置读取 topology/identity/Explicit ID/EEPROM 并比较 | Adopt as observation | 它是 302/303/305 observation，不是 301 online configuration generation |
| configuration pipeline | ETG.1500 §4.1、ETG.2000 preface、ETG.2100 §1.2 | Configuration Function 从 ESI/SII/register/OD 形成 ENI；MainDevice driver 加载 ENI | Split | 当前 `ESI/SII/ENI/project -> plan` 把配置生成与运行 lowering 压成一层 |
| SCI | ETG.2000 §3.2 | SCI 与 ESI 共用 schema，但表示不可再编辑的 fixed SubDevice configuration；SCI 必须与 ESI 一起提供，且自身不引用 companion files | Adopt | 现有 glossary/task tree 完全遗漏，不能把 SCI 当 ESI alias 或 DeviceProfile |
| ESI companions | ETG.2000 §3.1 | ESI 可引用 module/dictionary/diagnosis files | Adopt bounded bundle | 单文本 asset 不覆盖规范；必须 exact embedded companion closure，禁止任意路径/fallback |
| SII | ETG.2010 §1.2–1.4 | SII 支持无 device-description 的 online configuration；Feature 305 只要求 MainDevice EEPROM read + state machine | Split | full SII configuration parser 属于 optional online Configuration Function；Base ENI path 仍需 EEPROM transport/identity observation，不需 runtime 解析全部 SII |
| ENI envelope | ENI schema V1.7 `/Config/Master/Info` | `Destination`、`Source`、optional `EtherType` 是 ENI 配置内容；缺失 EtherType 的规范 default 是 `0x88A4` | Adopt | plan 必须固定 effective envelope，并在 activation 对 resolved link MAC/type/MTU 要求 fail closed；不得静默改写 ENI |
| ENI command closure | ETG.2100 §6.4/§7/§9.1 + samples | global/per-device `InitCmds`、`BeforeSlave`、`Requires`、command-specific address、Data/DataLength、expected WKC `Cnt`、Retries、Validate/Timeout、Cyclic/ProcessImage 均影响执行 | Adopt | “command/address/data/WKC”摘要不够；Mailbox `Cnt` 与 ENI expected WKC 必须是不同 typed concepts |
| feature 1201 | ETG.1500 original PDF Table 1/§5.14 + ETG.2100 `CopyInfosType` | Slave-to-Slave Communication via MainDevice is Class B `shall`；ENI gives source/destination bit offsets and size；stack/application copy must complete within at most two cycles | Add missing Required row | OCR Markdown table dropped the feature ID/rule；current matrix/task tree had no owner or acceptance |
| protocol InitCmds | ETG.2100 §6.3 | CoE/SoE/AoE/EoE/FoE/VoE 可分别携带 transition-bound InitCmds | Adopt capability gate | Base 只执行 activated CoE closure；含未选择 optional protocol 的 ENI activation 必须拒绝，不可静默跳过 |
| feature 103 legacy code | `MoonECAT/protocol/esm_extensions.mbt`、`isochronon_provider/esm_runtime_operation.mbt` | legacy helper 在 `device_emulation=true` 时设置 Error Indication Ack，production cleanup 也无 device-emulation policy | Reject/current defect | 与 ETG.1500 §5.3.3 “at all 不应设置”相反；当前 feature 103 不能标完成，final plan/MainDevice 必须替换该 path |
| optional classification | ETG.1500 Table 1 | AoE 901 是 unconditional `should`；VLAN/AoE/VoE 等不是正式 ETG Feature Pack | Correct matrix | 可因 Base scope 记为 Not selected，但不能把 `should` 改写成 conditional optional requirement |
| GatorCAT | `Reference_Project/gatorcat/src/module/{Scanner,ENI,MainDevice}.zig` | Scanner、ENI、MainDevice 是不同模块，LinkLayer 有 real/sim adapters | Adopt shape | 证明 online configurator 和 ENI-driven MainDevice 可以并存而不共享配置真相 |
| EtherCrab/IgH | `ethercrab/src/{maindevice,eeprom,mailbox,pdu_loop}`、`ethercat/master/fsm_*` | EEPROM/mailbox/CoE/scan/ESM 是 MainDevice 内部可组合 FSM；public owner 仍是一个 MainDevice interface | Adopt | 006B–006E 是实现任务 slice，不应各自产生新的 public facade/package truth |
| current DAG | root module DAG + nested `moon.pkg` | `network_plan` 声称只依赖 engineering/profile，却需要 datagram/mailbox/CoE plan fragments | Replace | 会迫使 plan 复制 wire types；应由 lower deep module 拥有自身 immutable plan fragment，network plan 只聚合 |

## Abstraction And Interface Proposal

| Concern | Proposed abstraction | Caller surface | Why it fits this repo |
| --- | --- | --- | --- |
| minimum target | `Class B v1.0.0 Baseline` | versioned requirement matrix | 是实现最低线，不冒充具体 release/device class 或 conformance |
| device-description intake | `engineering/device_description` owns `DeviceDescriptionBundle` with distinct ESI/SCI variants | candidate→preview→activate | 共用 parser/schema，保留 ESI 可编辑能力集合与 SCI fixed configuration 的语义差异 |
| optional online configuration | `engineering/configuration_tool` | exact device-description/SII/project intent → ENI candidate | 只在显式选择后实现；不进入 Base MainDevice runtime 或 Workbench observation |
| ENI document | `engineering/eni` | bounded schema-v1.7 candidate→preview→activate | 拥有文件格式、顺序、unknown/unconsumed validation，不执行网络 |
| runtime lowering | `network_plan` | activated ENI + selected profile/project/link requirements → immutable `EtherCatNetworkPlan` | Base feature 301 选择 ENI import；MainDevice 不解析 XML/ESI/SII |
| observation | `EtherCatNetworkObservation` | topology/identity/config/EEPROM facts + diff | 供 302/303/305 和 commissioning，绝不自动生成/替换 ProjectRevision/ENI/plan |
| plan fragments | lower owner types | `DatalinkCommandPlan`、`MailboxServicePlan`、`CoeInitPlan` | 避免 network plan 复制 wire/protocol DTO；module depth 和 locality 更高 |
| link compatibility | protocol-owned `EtherCatLinkRequirements` | exact source/destination/type/MTU/capability requirements | provider 把 resolved Lockwire binding 翻译后在 activation/pre-run 比较，MainDevice 不 import Lockwire |
| execution | one final `main_device` interface | prepare/start/step/stop over plan + already-running link port | 006B–006E 只是 internal state slices，不形成多套 public executor |

Target dependency direction:

```text
engineering/device_description (ESI | SCI bundle)      engineering/sii
              │                                              │
              └─> device_profile                              │

engineering/configuration_tool (optional) ────────────────> engineering/eni

coe ──> mailbox ──> datalink
foe/eoe/soe/aoe/voe optional delivery packages ──> mailbox

network_plan ──> engineering/eni + device_profile
                 + datalink + mailbox + coe
                 + typed project/link requirements

main_device/link_port
main_device ──> main_device/link_port + network_plan + datalink + mailbox + coe
isochronon_provider ──> network_plan + main_device + main_device/link_port + Lockwire
```

## Design Corrections

1. feature 301 选择 **ENI reading**；online configuration 不进入 Base。Workbench 的 Bus/Topology
   action 改称 network observation/inspection，不生成第二份配置。
2. `EtherCatNetworkPlan` 编译只从 activated ENI lowering；ESI/SCI/SII→ENI 是另一个可选
   Configuration Function。selected DeviceProfile/project/link facts只用于 validation/binding，
   不允许覆盖 ENI command truth。
3. `DeviceDescriptionBundle` exact 持有 root ESI/SCI 与 companion closure：ESI companions 必须声明、
   digest pin、全部消费；SCI 必须 fixed/self-contained、声明 exact matching ESI pin且自身不引用
   companion。host file adapter 只负责读 bytes，
   embedded 继续使用 canonical embedded assets/filesystem。
4. runtime plan 额外固定 Ethernet envelope、global-before/device/global-after per-transition command order、
   `BeforeSlave`/`Requires`、command/address union、Data/DataLength、expected WKC、retry/validate/deadline、
   protocol InitCmd capability、Cyclic/ProcessImage、feature 1201 CopyInfo graph 和 selected single-task restriction。
5. `network_plan` 聚合 lower module-owned plan fragments；不得再复制 datalink/mailbox/CoE DTO。
6. Base v1 不实现 online configurator、多 task、AoE、VLAN、VoE 等；parse/preserve 不等于 activate，
   unsupported selected content fail closed。
7. legacy feature 103/current maturity claim 立即降级；最终 MainDevice 在 plan flag 为 device-emulation
   时任何 path 都禁止 Error Indication Ack，mixed topology/fault/cleanup 回归由 P8 验收。
8. feature 1201 copy 只在完整有效 input snapshot 后写入下一 output image，最长两 cycle；destination
   slice 必须单一 owner，并接受与普通 RxPDO 相同的 safe-image/effect/permit gate，不能借 ENI 绕过输出授权。

## Risks And Open Questions

- Framework baseline 与 release classification 必须分开。Windows/embedded release 以后分别选择
  Class A/B/自定义 capability claim，均需 exact version、applicable test 和环境身份。
- ENI `Source` MAC 与 resolved interface current/permanent identity 可能不同；activation 必须返回
  typed mismatch 或生成新 ENI/revision，不能在 MainDevice 发送前静默替换 bytes。
- full ENI parser 可以保留 optional fields，但 activation 只能消费 selected capability closure；
  未消费 entry 失败，不能把“能 parse”宣传为“能 execute”。
- full SII parser 对未来 online configuration 很重要，但不应成为 ENI-driven Base runtime 的依赖；
  Feature 305 的 EEPROM transport state machine仍是 Base Required。
- feature 1201 是 mandatory output-producing path；若 CopyInfo destination 与 application-owned output
  slice 重叠、source 无效或 WKC 未通过，plan/运行必须 fail closed，不能发布半份 copy。
- OCR Markdown 可能存在符号/表格错误；wire fixture 和 schema assertion 必须回到 PDF/XSD/XML。

## Implementation Targets

- `docs/adr/0012-ethercat-configuration-pipeline-and-class-baseline.md`：记录 hard-to-reverse pipeline/baseline decision。
- `CONTEXT.md`：增加 Class B Baseline、Device Description Bundle、Network Plan Compiler、Network Observation。
- `docs/architecture/ethercat-and-moonecat.md`：修正 301、两段配置链、SCI、plan command/envelope closure。
- `docs/architecture/ethercat-main-device-class-b-matrix.md`：逐项修正 product selection 与 exact nested owner。
- `docs/architecture/module-dag.md`：让 network plan 聚合 lower-owned plan fragments。
- `docs/architecture/decision-ledger.md`、`docs/migration/architecture-reset.md`、
  `docs/status/current-capabilities.md`、`TASKS.md`：记录 delta、当前缺陷和 root/nested 顺序。
- nested `MoonECAT/TASKS.md` 与独立 research：重排 P1–P7，006A 保持下一 code task。

## Sources

- `MoonECAT/References/ETG1500_V1i0i2_D_R_MasterClasses/ETG1500_V1i0i2_D_R_MasterClasses_origin.pdf`, accessed 2026-08-24：原始 Table 1/§5.14 确认 feature 1201 Class B shall；本机无 Poppler，使用 `pypdf` 直接提取原 PDF text 核对，未完成 page-render visual QA。
- `MoonECAT/References/ETG1500_V1i0i2_D_R_MasterClasses/...md`, accessed 2026-08-24：Class、Configuration Tool、features 101–1301 OCR navigation。
- `MoonECAT/References/ETG2000_S_R_V1i0i18_ESI-Specification/...md`, accessed 2026-08-24：ESI companions、SCI、Configuration Tool→ENI。
- `MoonECAT/References/ETG2010_S_R_V1i0i3_EtherCATSubDeviceInformationInterface/...md`, accessed 2026-08-24：SII purpose/categories。
- `MoonECAT/References/ETG2100_S_R_V1i0i3_EtherCATNetworkInformation/...md`, accessed 2026-08-24：ENI MainDevice/Slave/InitCmd/Cyclic/ProcessImage semantics。
- `MoonECAT/References/ENI_Schema_V1i7/EtherCATConfig.xsd`, accessed 2026-08-24：machine-readable ENI structure。
- `MoonECAT/References/ENI_Sample_ConfigFiles/`, accessed 2026-08-24：global/per-device/CoE init、mailbox polling、cyclic/process-image fixtures。
- `MoonECAT/References/ETG1020_v1i5i0_S_R_ProtocolEnhancements/...md`, accessed 2026-08-24：Explicit Device Identification/error handling。
- `MoonECAT/References/ETG7010_V1i2i4_EtherCATConformanceGuide/...md`, accessed 2026-08-24：CTT/ETC/interoperability/certificate separation。
- `MoonECAT/Reference_Project/{SOEM,ethercrab,gatorcat,ethercat,CherryECAT,EtherCAT.NET}`, accessed 2026-08-24：implementation structure at commits recorded above。
- current `MoonECAT/protocol/esm_extensions.mbt`、`isochronon_provider/esm_runtime_operation.mbt`、
  `network_plan*` and public `.mbti`, accessed 2026-08-24：current defect/owner/API evidence。
- nested MoonECAT commit `8e3dda6`, accessed 2026-08-24：000D 已把二审结论落实为 P1–P7，
  006A 恢复为唯一 Open；full SII optional 和 feature 1201 owner 已通过 fresh-eyes audit。

## Audit

fresh-eyes audit 期间发现并修复：

- matrix 104/303/305 仍把 SII/full SII 错交给已经明确不含 SII 的 P1，201 仍把 P5
  Network Plan Compiler误称 final core；
- module DAG 的 device-description role 仍混入 SII/ENI model/candidate owner；
- EB04 没有摘要 exact matching-ESI pin 和 SCI no-companion rule。

修正后 final matrix、DAG、ADR/ledger、root/nested task 和 current status 一致。最终 fresh-eyes
audit `PASS`，Critical/High/Medium/Low 均为 0；无剩余 task-fit、normative semantics、package/
dependency、capability/live claim 或 backfill 阻塞问题。

## Validation

- 12-file targeted `moon fmt --check`：PASS。
- ETG.1500 original PDF 用 installed `pypdf` 直接提取原 PDF text，确认 Table 1 feature 1201
  对 Class B 为 `shall`、§5.14 transfer time 最长两 communication cycle；本机无 Poppler，
  因此未执行 page-render visual QA，未把 OCR 或 extraction 宣称为视觉核验。
- Class B 40 个 feature ID均有独立 row；101/103/104/201/301/302/303/305/901/1201、
  SCI matching ESI、effective EtherType `0x88A4`、P1–P7/EB01–EB09 markers：PASS。
- root unique Open 在 backfill 前为 R2D、backfill 后为 0；nested HEAD `8e3dda6` 且 unique
  Open 为 006A：PASS。
- selected local source path、relative Markdown links、stale online-scan/direct-to-plan/P1..P6/
  reversed-dependency wording、docs-only selected file scope、`git diff --check`：PASS。
- docs-only：`moon check/test/info`、Hurl/lifecycle 不适用；未改 code/API/`.mbti`，未打开
  NIC/capture/device，未产生 live/timing/Class B/conformance claim。root user-dirty code、nested
  006A worktree和 `profinet_master` 均未纳入。
