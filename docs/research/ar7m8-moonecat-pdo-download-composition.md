# AR7M8 MoonECAT PDO 下载组合研究

## 问题证据

AR7M7V 在固定“以太网 2”/VT EX CA20 上连续两次停在 `MappingInspection`。设备在线 assignment 为 `0x1c12 -> 0x1602`、`0x1c13 -> 0x1a02`，而 activated ESI 声明 `0x1600/0x1a00`。expected/observed mapping digest 在两次 fresh run 间稳定，说明不能通过放宽 exact gate 或重跑解决。

## Owner 与组合边界

TwinCAT 把 `PDO Assignment` 和 `PDO Configuration` 作为独立 startup 下载选项。对应协议语义已经由 MoonECAT `ECAT-P1-008` 实现：选择属于 `MoonEcatDeviceConfig`，命令筛选、CoE 写入、PreOp 顺序和 online readback 均属于 stack owner。

Isochronon root 只做 composition selection：当前 exact VT EX CA20 SafeOp asset bundle 显式选择两项都开。root 不持有 PDO index/entry、SDO payload、CoE state machine，也不把选项塞入 Lockwire `RunConfiguration`。选择经 provider binding digest 传播到 bundle、ProjectRevisionRecord、RunnableRevision 和 verification target；运行开始后没有 mutable 开关。

## 裁决

1. 仅 `exact_vt_ex_ca20_safeop_asset_bundle` 使用 `MoonEcatDeviceConfig::with_pdo_download(... assignment_and_configuration())`。
2. identity composition、测试 multi-device config 和其他默认调用继续使用 `MoonEcatDeviceConfig::new`，即 preserve device mapping。
3. composition test 必须检查 exact selection 和全部 provenance digest 更新；target planning 必须能从 activated ESI 证明所需双向命令存在，不等到 NIC 打开后才发现配置无效。
4. 本任务不运行现场设备；实机 SDO frame、readback、SafeOp cycle、WKC、assessment/claim 仍由后续 AR7M7V 独立提交证明。

## 参考

- <https://infosys.beckhoff.com/content/1033/tc3_io_intro/1344982411.html>
- `MoonECAT/docs/research/ecat-p1-008-optional-pdo-download.md`
- `docs/research/ar7m7v-moonecat-safeop-hardware-evidence.md`
