# Isochronon

Isochronon 是把工程意图、对象语义、多角色协议、可替换运行底座、provider 和可审计工件闭合为一次可复现执行的整体架构。

本文件只定义规范领域语言。目标结构见 `docs/architecture/`；当前能力见 `docs/status/current-capabilities.md`。

## Language

**Isochronon**:
整体架构与方法，负责把项目、契约、运行、provider 和证据组织成一致生命周期。
_Avoid_: 单个 runtime、总线框架、Workbench 产品名

**Lockwire**:
协议无关的运行底座，负责帧/字节传输、时间推进与测量、事件排序、故障注入、场景执行、记录回放和 backend 替换。
_Avoid_: 协议语义、设备模型、工程模型、Object Contract、MPST

**Object Contract**:
单个逻辑对象的 typed value schema、约束、authority、freshness、timeout、validity 和 lifecycle。
_Avoid_: wire address、payload digest、TraceEvent matcher、provider manifest

**Global Protocol**:
Concord 中多角色 conversation/control flow 的持久唯一真相，可投影为 Local Protocol。
_Avoid_: moonchor runtime state、线性日志、对象值定义

**Conformance**:
把 normalized RunTrace facts 与 Object Contract、Global/Local Protocol 比较后得到 typed verdict 的纯判定。
_Avoid_: 在线 observer backend、runtime gate、授权

**IsoProject**:
工程领域及其 headless application，拥有 document、revision、inspection、activation、plan 和持久端口，但不拥有具体 provider 或 composition root。
_Avoid_: Workbench UI、provider registry、runtime backend

**Project Document**:
工程意图的 versioned canonical persistent representation。
_Avoid_: Activated Project Revision、UI state、任意工程目录

**Project Revision**:
一个不可变 Project Document 版本。
_Avoid_: Project Identity、activation generation、mutable draft

**Project Inspection**:
对一个 project revision 和 backend composition 进行一次纯编译得到的完整检查结果，供所有 project read model 投影。
_Avoid_: 多 endpoint 分别 lint、运行结果、active project

**Activated Project Revision**:
一次成功激活的不可变工程真相，固定 Project Revision、Backend Composition、Run Profile Plan、binding、manifest、link 和 runner requirements。
_Avoid_: Project Document、运行 session、UI selection

**Run Profile Plan**:
selected Run Preset 对 Activated Project Revision 的不可变执行计划。
_Avoid_: 第二份工程配置、Runner Assignment、backend registry

**Runner Assignment**:
把已解析的 application/task/protocol role 和 Run Profile Plan 指派给一个 provider-owned Runner Adapter 的冻结结果。
_Avoid_: Project Document、provider manifest、热切换

**Backend Composition**:
composition root 在运行前冻结的 implementation、manifest 和 assignment subcatalog 集合，具有统一 generation 和 digest。
_Avoid_: 全局 registry、动态插件目录、Project Document

**Project Composition Resolution**:
Project dependencies/requirements 与 Backend Composition 精确匹配后的不可变结果。
_Avoid_: source scan、best-effort fallback、active-session re-resolution

**Runner Adapter**:
provider-owned execution adapter，使同一协议核心可经协议中立 session 边界运行于 sim、replay、fault 和 native backend。
_Avoid_: Commissioning Action、Link Backend、Workbench endpoint

**Commissioning Action**:
一次性、显式授权的 provider action，例如 scan、identify 或参数整定。
_Avoid_: 持续 Runner Adapter、Host Discovery、隐式 live probe

**Host Discovery Action**:
读取主机接口、权限与设施事实的动作。
_Avoid_: 设备发现、provider connect、live evidence

**Link Backend**:
Lockwire 的 lease-oriented 生产 I/O seam，拥有 open、TX/RX lease、drain 和 close lifecycle。
_Avoid_: Medium Model、协议连接、provider runner

**Link Session**:
一个 endpoint 在一次 Execution Session 中对 Link Backend 的协议中立使用边界。
_Avoid_: 全网拓扑、Project Session、协议状态机

**Medium Model**:
离线 simulation 中决定传播、交换、仲裁、排队和 topology outcome 的模型。
_Avoid_: 生产 I/O trait、Link Backend family、真实网络

**Simulation Kernel**:
拥有 Virtual Clock、deterministic event queue、event ID 和 seeded choice 的离线执行内核。
_Avoid_: OS reactor、native scheduler、protocol state machine

**Execution Session**:
一次运行唯一的 mutable aggregate 和 journal owner，按不可逆生命周期推进并产生 terminal outcome。
_Avoid_: Project Revision、Link Session、可恢复 live process

**Run Trace**:
一次运行中按 canonical event order 记录的唯一事实 journal。
_Avoid_: transcript 子集、普通日志、timeline projection

**Run Trace Artifact**:
固化后的 trace header、event、blob、terminal、completeness/loss 和 digest。
_Avoid_: mutable journal、Run Artifact Bundle、pcap

**Run Artifact Bundle**:
一次 terminal execution 的唯一 canonical 工件，包含 trace、outcome、verdict、provider contribution 和 provenance。
_Avoid_: report projection、evidence 自证明、多个平行 bundle

**Evidence Entry**:
引用 subject、claim、producer、artifact 和 evidence level 的 typed 可审计事实。
_Avoid_: permission、capability、UI badge

**Operation Permit**:
绑定 exact action、revision、provider/backend/runner、target、effect 和 expiry 的短期授权。
_Avoid_: 配置开关、历史 evidence、全局 allow-live

**Content Digest**:
对 versioned canonical bytes 按明确 domain 计算的密码学内容标识。
_Avoid_: Simulation Fingerprint、identity、缺失 sentinel

**Simulation Fingerprint**:
描述 deterministic simulation 输入与语义选择的可比较指纹。
_Avoid_: 安全内容摘要、artifact identity、随机 seed 本身

**Identity**:
回答“它是谁”的稳定 typed 标识。
_Avoid_: Revision、Pin、Digest

**Revision**:
回答“该持久对象的哪个不可变版本”的 typed 标识。
_Avoid_: Identity、composition generation、mutable counter

**Pin**:
一次下游决定对 identity/revision/digest/generation 的精确引用。
_Avoid_: 名称、可重新解析 selector、sentinel
