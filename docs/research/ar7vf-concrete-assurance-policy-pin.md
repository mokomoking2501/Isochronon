# AR7VF concrete assurance policy pin 纠偏研究

## 触发事实

AR7V 已生成两个签名有效的 atomic claims，但 `default_verification_runnable()`
继承的 policy ref 是 `policy.offline.default` / revision `1` / digest `aaaa...`。
仓库不存在能够重建该 digest 的 `AssurancePolicy`，所以
`derive_assurance_grant()` 必然拒绝这些 claims。签名有效不等于可被 production
policy 消费，AR7C 不得绕过 concrete policy digest。

## 现有模型的循环

当前 `ClaimRequirement` 直接保存完整 `AssuranceScope`，其中 subject 是 runnable
digest；但 runnable digest 又固定 plan 中的 policy digest。若 policy digest包含
runnable subject，就形成：

```text
policy digest -> requirement subject(runnable digest)
              -> runnable digest -> policy digest
```

因此 concrete policy 无法在 runnable 冻结前构造。测试中的任意固定 subject 没有暴露
这个循环，真实 grant 路径才会触发。

## 纠偏设计

- claim 继续原子绑定 exact `subject + operation + environment`；
- `ClaimRequirement` 改为 runnable-independent 的
  `claim operation + claim environment + verifier`；
- `AssurancePolicy` 另行固定它允许进入的 exact production
  `admission operation + admission environment`；
- derive grant 时把每项 requirement 与当前 `runnable_digest` 合成 exact claim scope；
- policy 可要求不同 atomic operations，例如 link-I/O claim 与 identity claim；
- identity policy 的 admission operation 固定为
  `moonecat.inspect-bus-identity`，所以它不能授权 cyclic exchange；
- composition/deployment 持有唯一 concrete policy，Project/Runnable 只保存其 ref；
- 旧 `aaaa...` claims 保留为历史 artifact，但不再是 AR7C 输入。必须用新 runnable、
  fresh permit 和同一 fixed hardware target 重跑 AR7V 纵切。

## 验收

- 无 runnable/policy digest 循环；policy、requirements、digest 与声明顺序无关并
  defensive copy；
- multi-scope link + identity claims 可为 identity admission 派生 grant；
- wrong subject/admission operation/environment、missing/extra/duplicate claim、
  revocation/supersession、expiry 继续 fail closed；
- verifier/trust identity 仍由 deployment 固定，调用方不能覆盖；
- 新硬件 run 产生 concrete-policy bundle、两个 Passed assessments 和两个 claims；
- 旧 claims 明确标记为不可被 AR7C 消费，不改写历史 artifact。

## 边界

本纠偏仍只重验固定 Windows/Npcap/MoonECAT 单从站 identity slice。它不建立
ProductionRun application，不派生 grant，不执行 cyclic PDO，也不扩大 timing、
zero-copy、multi-slave、Linux/embedded、认证或 key-custody 结论；这些分别由 AR7C
及后续 evidence tasks 承担。

## 实现与硬件重验结果

`AssurancePolicy` canonical schema 已 breaking 升至 v2。`ClaimRequirement` 不再
持有 subject；policy 另存 exact admission operation/environment，grant 派生时才以
请求的 runnable digest 合成每个完整 claim scope。wrong runnable、wrong admission、
missing/duplicate/unconsumed claim 均 fail closed；supersession 只能消费明确签名链中的
旧 claim。

deployment-owned concrete policy 为：

- policy id：`policy.moonecat.windows-npcap.identity`
- revision：`1`
- digest：`7658529c90a8d2c295c70da0be36d07ec978639517b6a145840fd33a7faf34c4`
- admission：`moonecat.inspect-bus-identity` / `windows-npcap.i226v-2`
- required claims：`lockwire.windows-npcap.link-io` 与
  `moonecat.inspect-bus-identity`，均由
  `verifier.moonecat.windows-npcap.v1` 验证
- grant TTL：60 秒；本任务只固定该值，不生成 production grant

重建后的 verifier image SHA-256 为
`82f02b4d9833912da7731ccd8f9bd96d5510824146c3ffb98f20fdf064fefe7d`。
2026-08-04 在“以太网 2”固定 target 上用 fresh permit 重验通过：

```text
session=ar7v-67621984000000
bundle=cfc37e9864e9a6403004fcac65a389ec7cb9858f1defc6523c224164f639c43a
runnable=60058b150f509193285ae52084e544ddf377b769e9b0cca4e5dfef610488611a
link-assessment=4c480a3c9dd6b056212047caa9e50bde770e80e9a30287ef52e3cdb082434166
identity-assessment=ec4c280333187cdd623792858f885b8bb8ffd59b1676174c128995daec89891c
link-claim=ad30865d7a90748f2faf09f1618185850186f1c06f3bb8b1e01017436a037b81
identity-claim=cd9b7fd72b474965cfa272374428bd9b4ecfd11a5599adb73c08df90a9203987
```

CAS 重开确认两份 claim 的 subject 都是上述 exact runnable，policy ref 都是上述
concrete policy；scope operation 分别是 link 与 identity，environment 都是固定 target。
本次仍为 24 packets / 12 transactions，trace/pcap/tshark mapping 保持
`c3bca6aed6f45db4b405b7bdb7fb552920f87c530bd6d2d2951e5497f3fb4c4f`。
旧 `policy.offline.default` / `aaaa...` artifacts 未改写，明确只作历史记录，不能作为
AR7C 输入。
