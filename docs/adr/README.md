# Architecture Decision Records

| ADR | Status | 作用 |
| --- | --- | --- |
| [0001](0001-lockwire-link-session-seam.md) | Accepted, partially superseded | 历史 Frame-first Link Session seam；目标 Run Epoch/provider harness/transcript 部分由 0004/0005/0006 取代 |
| [0002](0002-single-activated-project-revision.md) | Accepted | 单一 ProjectInspection/ActivatedProjectRevision |
| [0003](0003-module-ownership-and-fieldbus-core-removal.md) | Accepted | 模块 owner、isoconformance、删除 fieldbus_core |
| [0004](0004-lockwire-runtime-backend-and-trace.md) | Accepted | LinkBackend、SimulationKernel、RunTrace、删除旧运行抽象 |
| [0005](0005-explicit-backend-composition.md) | Accepted | immutable BackendComposition 和 typed-first provider manifest |
| [0006](0006-run-artifact-evidence-and-permit.md) | Accepted, partially superseded | 单一 RunArtifactBundle、三个持久端口、evidence/permit 分离；全局等级和 permit 命名由 0009 取代 |
| [0007](0007-headless-application-and-workbench.md) | Accepted | headless application、Workbench adapter、四 read models |
| [0008](0008-lockwire-ethernet-gptp.md) | Accepted | Lockwire 可选 IEEE 802.1AS/gPTP 子系统 |
| [0009](0009-scoped-assurance-and-live-authorization.md) | Accepted | scoped assurance、Verification/Production run 与一次性 RunPermit |
| [0010](0010-ethercat-master-product-closure.md) | Accepted, partially superseded | EtherCAT product closure、唯一 production path 与 scoped evidence；class/module/order 细化由 0011 取代 |
| [0011](0011-etg1500-main-device-module-ownership.md) | Accepted, partially superseded | ETG.1500 baseline、MainDevice/provider ownership、cleanup-before-evidence；配置流水线由 0012 细化 |
| [0012](0012-ethercat-configuration-pipeline-and-class-baseline.md) | Accepted | Class B baseline、ENI-reading branch、ESI/SCI→ENI 与 ENI→Network Plan 两段配置流水线 |

后续 ADR 不改写历史 ADR；被取代的具体决定在新 ADR 中明确指出。
