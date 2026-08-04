# AR7M5 root MoonECAT exact ESI SafeOp asset

## 范围

本任务只在 root composition 注册 MoonECAT-owned SafeOp asset bundle。root 固定
resource/profile/binding/policy/filter/scope identity，但不解析 PDO/SDO/WKC、ESM、
mailbox、SM/FMMU 或 CiA 402 字节，也不读取 ESI 路径、不构造 permit、不打开 NIC。

## Existing Implementation Survey

- 历史 `default_moonecat_asset_xml` 是 identity-only fixture，必须继续服务已接受的
  AR7V historical graph；直接替换会破坏可重开证据，且仍无法支撑 SafeOp。
- nested `ECAT-P1-004` 已提供 `DeviceProfileProjectionAsset`；审计新增的
  `ECAT-P1-005`/commit `0553e89` 在 MoonECAT 内持有用户 ESI 的 3637-byte
  canonical projection、source/projection SHA-256 和 exact typed factory。
- nested `ECAT-P1-001/003` 已提供 stack-owned SafeOp operation、4 ms/1000 policy、
  capture filter、result schema 及独立 PDO/WKC assurance scopes。

## Design

新增 `MoonEcatSafeOpAssetBundle`，closed-world 固定：

- 用户 ESI source/projection asset；
- exact activated profile 与 physical-position-0 binding；
- station `0x1001`、SafeOp startup、4 ms engineering config；
- provider verification policy、capture filter、operation/result schema；
- `moonecat.safeop-readonly-pdo` 与 `moonecat.safeop-wkc` 两个 atomic scopes。

bundle digest 由上述公开 MoonECAT pins 组成。root 只调用
`vt_ex_ca20_20250705_projection_asset()` 并登记返回的 typed asset；canonical JSON 与
协议字段不再出现在 root source。历史 identity composition、project、runnable 和
fixed evidence graph 均不修改。

## 后续边界

下一独立任务再把 bundle 接入新的 exact ProjectRevisionRecord/runnable 与 SafeOp
provider manifest；再下一任务才加入 MoonECAT-owned external capture verifier。只有
fresh re-observation、exact RunPermit、capture/tool pins 全部完成后才允许实机执行。
