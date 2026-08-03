# AR7B2 PCAPNG Capture 与 Correlation 研究

## 范围与证据边界

本任务建立 pure/no-live `lockwire/capture/pcapng`、固定 host process port contract、bounded capture artifact 和 trace/pcap/mapping correlation。它不启动 `dumpcap`/`tshark`，不打开 NIC，不解析 EtherCAT/PROFINET 等协议语义，不把 pcapng 提升为 run truth，也不产生 live、device、timing 或 claim evidence。

固定首版预算为一个 target interface、最长 10 seconds、最多 4096 packet、最多 16 MiB、full snaplen 262144 octets。parser 只有在完整 SHB 与 exact target IDB 到达后报告 ready；final artifact 还必须证明完整消费、无 truncation、无 overflow 和可观察的零 drop facts。

## Existing Implementation Survey

### 当前 owner 与可复用接口

- `docs/architecture/real-backend-and-assurance.md` 已固定 A16-A19：capture 是独立 cooperative lease/dumpcap child，pcapng 是 CAS evidence blob，packet correlation 使用 canonical frame bytes、global ordinal 和显式 trace relation，跨 clock domain 不做减法或排序。
- `lockwire/trace/run_trace.mbt` 已是唯一 run truth；`TxAcceptedByBackend` 与 `RxPolled` 都钉住 exact frame blob，可作为 correlation 的 required I/O event 集合。`RunTraceArtifact` 已提供 defensive blob/event projection 与 typed digest。
- `isoproject/storage` 已有唯一 `ArtifactStore` 与 `EvidenceBlobNode`；capture package 只需产生 content-addressed payload，不得新增第二个 artifact store。
- `lockwire/test/pcap` 只检查 classic pcap v2.4；它没有 pcapng section/interface/EPB/ISB、stream readiness、direction 或 mapping contract，不能扩成 production owner。
- 历史 CL7 `pcapng` 研究面向 synthetic trace container/custom block；architecture reset 后当前 `lockwire/trace` 已不含该 writer/reader。AR7B2 必须读取外部 dumpcap pcapng，而不是恢复 synthetic packet 路线。
- 既有 `scripts/check-native-pcap-*`、`lockwire/test/tshark` 和 native pcap writer 是外部 checker/旧 live handoff；它们不能成为 production parser、process execution 或 evidence truth。

### 官方格式与工具事实

- IETF pcapng 草案规定文件从 SHB 开始，block 前后都带相同 total length；EPB 引用先前 IDB，captured length 不含 32-bit padding，original length 可大于 captured length：[pcapng physical layout 与 EPB](https://www.ietf.org/archive/id/draft-tuexen-opsawg-pcapng-04.html#section-3.4)。
- IDB `if_name` 是不带 NUL 的 UTF-8 interface name，`if_tsresol` 缺省为 10^-6；EPB `epb_flags` bit 0-1 为 Unknown/Inbound/Outbound，`epb_dropcount` 是 per-interface lost counter；ISB `isb_ifdrop`/`isb_osdrop` 是累计 drop facts：[IDB options](https://www.ietf.org/archive/id/draft-tuexen-opsawg-pcapng-04.html#section-4.2)、[EPB options](https://www.ietf.org/archive/id/draft-tuexen-opsawg-pcapng-04.html#section-4.3)、[ISB](https://www.ietf.org/archive/id/draft-tuexen-opsawg-pcapng-04.html#section-4.6)。
- dumpcap 官方入口支持 exact `-i`、单参数 `-f`、`-F pcapng`、`-s 0`（full 262144）、`-a duration/packets` 和 `-w -` stdout；`-Q` 只保留 error stderr：[dumpcap manual](https://www.wireshark.org/docs/man-pages/dumpcap.html)。
- tshark 可用 `-r -` 从 stdin 读取 pcapng，并以 `-T fields`/重复 `-e` 输出固定字段；`-w` 输出 raw capture，不是 decoded text：[tshark manual](https://www.wireshark.org/docs/man-pages/tshark.html)。
- 当前 dumpcap 在 capture 结束时读取 `pcap_stats`，把 `ps_drop + dumpcap dropped + flushed` 合并为 `isb_ifdrop`，调用的 writecap ISB 接口只接收 `isb_ifrecv`/`isb_ifdrop`，不接收 `isb_osdrop`：[dumpcap source](https://gitlab.com/wireshark/wireshark/-/blob/master/dumpcap.c)、[writecap pcapio interface](https://gitlab.com/wireshark/wireshark/-/blob/master/writecap/pcapio.h)。因此本 target 要求 `isb_ifdrop` 必须存在且为零；`isb_osdrop` 若出现也必须为零，不能反过来要求 dumpcap 永远产生它。

## Abstraction And Interface Proposal

### 1. Capture policy、stream readiness 与 artifact

- `PcapngCapturePolicy` 固定 target IDB name、Ethernet linktype、262144 snaplen、10 seconds、4096 packets、16 MiB、required zero-drop statistics；所有数组/bytes defensive copy。
- `PcapngStreamParser::push` 只累积有界 stdout bytes，并对完整 block prefix 做严格验证；完整 SHB + exact one target IDB 后 `is_ready=true`，partial block 只等待更多 bytes，结构错误立即 fail closed。
- `finish()` 完整消费所有 bytes，解析单 section/单 IDB、EPB 与 ISB；拒绝 block length/trailer/endianness/version/interface/options/padding 错误、SPB/多 section/多 interface、packet/byte/duration overflow、captured != original、nonzero/missing aggregate `isb_ifdrop`；optional `isb_osdrop` 出现时也必须为零。
- `PcapngCaptureArtifact` 保存原始 pcapng defensive bytes、domain-separated digest、interface facts、ordered packet facts 和 completeness summary；它可直接作为现有 `EvidenceBlobNode` payload，但不拥有 store。

### 2. Packet facts 与 clock boundary

- 每个 `PcapngPacket` 固定 global ordinal、interface id、timestamp high/low words、timestamp resolution、captured/original length、optional direction、canonical frame bytes/digest 和 drop counter fact。
- pcap timestamp domain 与 `RunTraceArtifact.header.clock_domain` 保持分离。correlator 不读取 timestamp 做 event ordering/delta；只有同一 IDB 内的 parser 可用 timestamp resolution 检查 capture duration budget。
- direction 只是支持事实；缺失保持 `Unknown`。known Inbound 只能支持 RX，known Outbound 只能支持 TX；不因 Npcap 常见 Unknown 而拒绝。

### 3. 显式 correlation 与 replay derivation

- `CaptureTraceMappingEntry(trace_event_id, capture_ordinal, relation)` 显式消除重复相同 frame 的自动匹配歧义；required I/O events 固定为 `TxAcceptedByBackend` 与 `RxPolled`，frame bytes 必须 exact match。
- 每个 required I/O event 必须恰好映射一次，每个 capture packet 必须至少被一个 relation 消费；重复 event mapping、越界 ordinal、bytes/direction mismatch、extra packet/event 或空映射都拒绝。一个 packet 可由不同 relation 同时支持 TX accepted 与 stack-owned local-echo，但相同 `(event, ordinal, relation)` 不可重复。
- `CaptureReplayArtifact` 只由 trace digest + capture blob digest + canonical mapping 派生，保留三者 defensive canonical payload；它不是从 pcap 单独生成的 replay authority。

### 4. Host process ports

- `HostProcessPort` 只接受 fixed path/version/SHA-256 及 canonical identity digest 的 `HostToolIdentity`、typed argv、bounded stdin/stdout/stderr 与 absolute deadline；没有 shell command string、环境继承、project path 或动态 executable lookup。AR7B2 只定义 port，实际 adapter 对 executable bytes/version 的核验留给 AR7B3 composition。
- `DumpcapCapturePlan` 构造固定 argv：exact interface、controlled `--ifname`、provider-owned BPF 单一 argv、pcapng、`-s 0`、10-second/4096-packet autostop、quiet errors-only、stdout `-w -`。16 MiB 由 stream parser 再次硬限制。
- `TsharkOraclePlan` 以 capture bytes 作 stdin，argv 固定 `-n -r - -T fields` 和 bounded field roster；本任务只验证 request/result contract，不执行工具，stack-owned raw decoder/assurance comparison 留给 AR7M2/AR7B3。

## 验证计划

- little/big endian SHB+IDB+EPB+ISB fixtures；partial streaming readiness；direction Unknown/In/Out；defensive copy 与声明顺序无关 digest。
- bad magic/version/block length/trailer/option/padding/UTF-8、SPB/multi-section/interface、missing target IDB/statistics、drop/truncation/extra bytes、packet/byte/duration overflow。
- exact correlation、重复相同 frame 的 explicit ordinal、extra/missing/reordered/duplicate/ambiguous mapping、direction mismatch、cross-clock no-comparison 与 replay triple pin。
- dumpcap/tshark typed argv、tool digest、stdout/stderr/stdin bounds 和 no-shell negative tests；all-target unit、external/root facade、package-boundary、audit 与 workspace regression。

## 实现结果

- 新增 `lockwire/capture/pcapng`，公开 bounded stream parser、capture policy/artifact、packet/interface facts、explicit correlation、triple-pin replay artifact、provider capture filter asset、host tool/process contract 与固定 dumpcap/tshark plan；root `lockwire` facade 和 external consumer 已接入。
- parser 支持 little/big endian SHB/IDB/EPB/ISB，固定单 section/单 exact interface、Ethernet link type、262144 snaplen、10 seconds、4096 packets、16 MiB、8192 blocks；完整校验 length/trailer/options/zero padding/UTF-8/timestamp/order/drop/truncation，并 defensive copy bytes/arrays。
- `isb_ifdrop` 是 dumpcap 可提供的必需聚合 drop fact；缺失、未知最大值或非零都拒绝。`isb_osdrop` 保持 optional，但出现非零仍拒绝，避免把 pcapng optional 字段误当成 dumpcap 必然输出。
- `ProviderCaptureFilterAsset` 固定 provider/operation/asset/BPF canonical digest；`HostToolIdentity` 固定 Windows absolute path、declared version、SHA-256 与 domain-separated identity digest。`HostProcessPort` 只有 bounded typed argv/stdin/stdout/stderr/deadline，不包含 shell、PATH lookup 或环境继承。
- correlation 只消费 `TxAcceptedByBackend`/`RxPolled` 的 exact trace blob 与显式 capture ordinal/relation；每个 required event 恰好映射一次、每个 packet 至少消费一次，拒绝 missing/extra/duplicate/ambiguous/frame/direction/order mismatch。capture/runtime clock 只记录 domain label，cross-clock comparison count 固定为零。
- 本任务没有 process adapter，没有读取或执行本机 dumpcap/tshark，没有打开 NIC、收发 frame、连接设备，也没有产生 live/device/timing/interoperability 或 claim evidence。

## Audit And Validation

- Fresh-eyes audit 最终结论：`PASS`；Critical/High/Medium/Low 均为 0。审计中先发现并修复两个 Medium 问题：错误强制 dumpcap 不会写出的 `isb_osdrop`，以及 host tool identity 缺少 version/canonical provenance。修复后重新检查 parser integer/buffer/block/option/padding bounds、process no-shell/path constraints、provider-neutral boundary、all-entry consumption、clock separation、single run truth 与 replay triple pin。
- `moon test lockwire/capture/pcapng --target all`：wasm/wasm-gc/JS/native 各 `21/21`。
- `moon test lockwire --target all`：四目标各 `4/4`；`moon test lockwire/test/package_boundary --target all`：四目标各 `22/22`。
- external `compat/lockwire_runtime_consumer`：wasm/wasm-gc/JS 各 `731/731`，native `752/752`；公开 facade 的 capture/process contract 编译并执行 fixture。
- workspace `moon check --target all`：`PASS`，nested 既有 `52 warnings`、`0 errors`；workspace `moon test --target all`：wasm `2996/2996`、wasm-gc `2996/2996`、JS `2997/2997`、native `3142/3142`。
- `moon fmt`（修改 package）、`moon info`、public `pkg.generated.mbti`、protocol-semantics/source scan 与 `git diff --check` 均通过。验证全程未启动 host process 或 live adapter。
