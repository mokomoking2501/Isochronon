# AR7M10 Lockwire Trace Hot-path Index

## 现场触发

AR7M7V fresh session `ar7m7-115526328000000`、bundle
`4c63002a1b614d58b2560b50f5ff3a217700382a3bbaa0e6910fb6e8c8212a76` 在扩展为 30 s
后仍为 `Incomplete`。它已越过 identity、PDO Configuration/Assignment、online readback、
process mapping 与 SafeOp，并产生 115 个有效 cyclic LRD response；最终因 operation absolute
deadline 到期，cleanup 不能再发送 PreOp transition。

trace `93de1cff0eab12af127fcfc3292344b8c76295e9146bd6090655e3167a2f5e9f` 共
3584 events、358 次 backend-accepted TX。第一个 cyclic TX 为 event 2436，时间
`115540618701000 ns`；第二个为 event 2446，时间 `115540732424000 ns`，间隔约 114 ms；
最后一个 cyclic TX 为 event 3576，时间 `115556236806000 ns`，后段单周期已增长到约
159 ms。该增长不是 4 ms pacing，也不是 WKC/设备响应失败。

## 根因

`lockwire/trace/RunTrace` 在每次热路径记录中做两类全历史扫描：

1. `record_blob()` 对 `self.blobs` 线性查重；live frame 通常具有新 index/payload digest，
   因而每帧都会扫描不断增长的 blob array；
2. `append()` 的 parent 校验调用 `contains_event_id()` 线性扫描全部历史 event，blob
   existence 又调用同一个线性 `blob()` 查找。

一次 EtherCAT transaction 会记录多个事件和 TX/RX blob，因此总成本随 trace 长度呈
O(n²) 增长。现场时间序列与该源码路径一致。

## 设计

- `RunTrace` 增加 private `HashSet[Int64]` event ID index 与 private
  `HashMap[String, Int]` blob digest→array index；canonical 顺序仍只由原 `events`/`blobs`
  arrays 决定。
- parent、missing blob、duplicate digest bytes mismatch 的 fail-closed 语义不变；index
  只加速存在性/定位，不能成为新的 artifact truth。
- `from_canonical_bytes()` 继续通过 `RunTrace::new`、`record_blob`、`append` 重建并验证
  indices，不信任 serialized auxiliary index。
- 增加最大配置量级 16384 events/4096 unique blobs regression，并覆盖 non-contiguous
  increasing event ID、missing parent/blob、idempotent duplicate blob 与 canonical roundtrip。

本任务不调整 SafeOp cycle、deadline、capture 或协议语义，不打开 NIC；完成后 AR7M7V 使用
fresh permit/evidence graph 重跑实机。

独立 verifier 同样消费 immutable trace lookup/checker，因此必须在本任务重建，并把 fixed
deployment SHA-256 更新为
`4937000f927a7a6ffa24f3e83522ec1ab09f17e7ce734765bcb983aa8e2ad4e6`；否则下一次 live
environment gate 会正确拒绝旧 binary。

## 实现结果

- mutable `RunTrace` 用 private `HashSet[Int64]` 验证 parent，用 private
  `HashMap[String, Int]` 定位/deduplicate blob；原 ordered arrays 仍是 canonical artifact
  的唯一顺序来源。
- immutable `RunTraceArtifact` 持有从已验证 mutable trace defensive-copy 的 private blob
  index，`TraceChecker` 使用本地 hash set 验证 prior parent；indices 不序列化，也不能由
  外部 canonical payload 注入。
- `from_canonical_bytes()` 仍逐 blob/event 通过原公开不变量重建，最后要求重新编码 bytes
  与输入完全一致；missing parent/blob、non-increasing ID、duplicate blob mismatch、loss
  summary 与 canonical byte 校验均未弱化。
- 最大边界 regression 构造 4096 unique blobs、16384 non-contiguous increasing events，
  验证 duplicate idempotence、parent/blob lookup、artifact checker 和 canonical reopen。
  初版只优化 mutable writer 时 native test 超过 120 s；补齐 immutable lookup/checker 后，
  该 regression 四目标随完整 trace package 在约 15.5 s 内通过。

## Audit 与验证

fresh-eyes audit/review 为 `PASS`，Critical/High/Medium/Low 均为 0。审查确认 hash index
只缓存原有真值，不进入 canonical digest/public API；mutation 顺序为“全部校验→array
append→index append”，失败不会留下 index-only 状态；artifact index 与 blob array 一起
defensive copy；canonical reopen 重建而不信任辅助索引；package boundary 未扩大。

验证结果：

- `moon check --target all`：`PASS`，59 个既有 warning、0 error；
- `moon test --target all`：wasm/wasm-gc `3131/3131`、JS `3132/3132`、native
  `3294/3294`；
- `lockwire/trace`、`lockwire/runtime`、`workbench_server/ar7v`、
  `workbench_server/ar7v_deployment` 四目标分别 `6/6`、`15/15`、`3/3`、`3/3`；
- `lockwire/test/package_boundary` 四目标各 `23/23`；
- `moon fmt lockwire/trace`、`moon info`、public `.mbti`（无 API diff）、fixed verifier
  SHA-256 与 `git diff --check` 均为 `PASS`。

Hurl/lifecycle 不适用：未改变 HTTP/server/frontend route。本任务没有打开 NIC；现场 fresh
重跑继续由 AR7M7V 验收。
