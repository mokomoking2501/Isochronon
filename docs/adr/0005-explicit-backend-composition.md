# ADR-0005：显式 Backend Composition

## Status

Accepted — 2026-07-30

## Context

implementation selection、provider manifest 和 runner assignment 是不同决定，但旧结构以 default registry、embedded manifest text、source package/symbol 和 runtime backend placeholder 相互暗示。它既增加歧义，也让工程文件有机会越过 composition root。

## Decision

composition root 构造一个不可变 `BackendComposition`，内含 implementation、manifest、assignment 三个 typed subcatalog，共享 positive generation 和 digest。`ProjectCompositionResolution` 只做 exact、closed-world、order-independent resolution。

provider manifest typed-first；canonical bytes/digest 由 value 派生。禁止全局 init、动态插件扫描、任意路径、source symbol、active-session re-resolution 和 production unsupported fallback。

## Consequences

- identity、revision、pin、digest 分离；
- commissioning action 与持续 runner 分离；
- 工程只声明 typed dependencies/requirements；
- declaration order 不影响 digest；
- duplicate、ambiguous、missing、unconsumed selected entry fail closed；
- E17 已有 deterministic selection 意图保留，但 text/source-symbol 模型需迁移。
