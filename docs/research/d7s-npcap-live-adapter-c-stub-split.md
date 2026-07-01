# D7S Npcap Live Adapter C Stub Split 研究

## 范围
- 来源文档：`TASKS.md`、`docs/research/d1-link-driver-layer.md`、`docs/research/d5s-native-stub-module-catalog.md`、`docs/research/d6s-native-ffi-shim-split.md`。
- 阶段：Lockwire native driver / C stub 拆分 / Npcap live adapter surface。
- 所需证据：`moon.pkg` native-stub 清单、`stub_catalog.mbt` 模块描述、native/fallback MoonBit FFI shim、Windows native 编译测试、fallback target 测试、`scripts/check-native-stub-catalog.ps1`。

## 开放问题
- Npcap live adapter handle table 是否复用 `stub_common.c` 现有 handle helper，还是为 pcap live handle 保持独立表。
- `capture_one` 的 timeout/no-packet 是否返回空 bytes 并记录 benign status，还是暴露显式 status code。
- 本轮是否只做 ABI surface 与 report，真实接口名、pcap/tshark、send/recv/live evidence 继续保留在 `D1V-LINK-DRIVER-NATIVE-FFI-SMOKE-LOCKED`。
