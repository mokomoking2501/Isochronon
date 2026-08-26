# ECAT2-V1V0 fresh link preflight刷新

日期：2026-08-26

## 目标

V1D完成后不沿用V1C4的旧`Disconnected`结论，重新观察用户指定的“以太网 2”及fixed
Windows/Npcap/tool identity。该步骤只允许no-open preflight；只有产生`Ready` target后，V1V才可继续
机械安全manifest、external physical oracle、permit/capture/provider/verifier链。

## Fresh Evidence

执行：

```powershell
moon run workbench_server/cmd/fixed_npcap_preflight --target native
```

结果为exit 1、唯一issue `link-offline`，artifact digest为
`4cb6f0bb94643024ad9edbee6655928375ced7ea92bc029c2c3e8c5ab492c861`。其exact facts为：

- target `windows-npcap.i226v-2`；NPF GUID
  `{82A62AE6-53AD-431E-8283-4E7F3F2CE4B3}`、ifIndex 10、current/permanent MAC
  `c8:ff:bf:03:53:af`；
- loader verified、27-entry resolved listing包含exact interface；wpcap/Packet/dumpcap/tshark path、version、
  SHA-256全部匹配fixed pins；
- Windows row仍为`media_connect_state=2`、`link_up=false`、TX/RX `0`，因此binding/catalog digest为空；
- `adapter_opened=false`、`capture_started=false`、`frames_transmitted=false`、`live_evidence=false`；
- 执行前后`dumpcap`/`tshark` process roster均为空。

随后读取Windows authoritative adapter row：名称“以太网 2”，Intel I226-V #2，driver `e2fn.sys`
2.1.5.7，`Status=Disconnected`、`LinkSpeed=0 bps`。静态IPv4配置仍存在，但IP地址不构成物理carrier。
另一块“以太网”ifIndex 13为Up/1 Gbps；它不是project与用户裁决固定的target，不能自动fallback或改写
ProjectRevision。

ignored evidence目录：`_build/ecat2-v1v0-preflight-refresh/`：

- `preflight.stdout.json` SHA-256
  `d24d28ea4119326aa9c88fc065d31b29c373a318e3b9ffef75890d10bba8bbc4`；
- `run-record.json` SHA-256
  `23a8c8f5d04c45f6032e7d0ab4b37defb2f6bbe8f58ba1b596d61e0f0ea624f3`；
- `windows-adapter-row.json` SHA-256
  `e8bc44d6de9c47ef26386c4032cf0a204d96cae75af2d39a9405c624cc786012`。

## 判定

V1V在任何NIC open之前正确停止。当前直接阻塞是exact“以太网 2”没有物理carrier；需要外部状态变化，
即核对网线、从站供电和物理端口，直到Windows对ifIndex 10报告Up并以fixed 100 Mbps满足target。
链路恢复后仍不能直接执行：还必须提供本次fresh机械安全confirmation/evidence与authenticated
`IndependentPhysicalSensor`或hardwired oracle deployment。Transport-only file oracle、浏览器按钮、静态IP、
另一块Up网卡或历史claim均不能替代。

## Validation

- fixed target/CLI native tests：`3/3`；`--help`确认never opens adapter/capture/tool/frame；
- 两次fresh CLI都只得到`link-offline`，第二次已落盘；
- Windows adapter row与preflight facts一致；process roster before/after均0；
- fresh-eyes audit独立复算三份ignored evidence hash，核对stdout/run-record/Windows row、fixed
  100 Mbps gate与ifIndex13 no-fallback边界，最终`PASS`，Critical/High/Medium/Low未解决项均为0；
- fixed target/CLI source roots定向`moon fmt --check`与`git diff --check`均`PASS`；全工作区
  `moon fmt --check`仍被nested `MoonECAT`任务外既有格式漂移阻断，本任务未改写这些文件。

本任务不修改runtime或协议代码，不打开Npcap handle、不启动capture/tool、不发送frame、不连接设备、不创建
permit/manifest/assessment/claim，也不提升live/output/timing evidence。

## Sources

- `TASKS.md` `ECAT2-V1V-OP-PDO-SDO-HARDWARE-EVIDENCE`，访问日期2026-08-26。
- `docs/research/ecat2-v1b-fixed-npcap-live-target-preflight.md`，访问日期2026-08-26。
- `workbench_server/fixed_npcap_target`与`workbench_server/cmd/fixed_npcap_preflight`，执行日期
  2026-08-26。
- Windows `Get-NetAdapter`、`Get-NetIPAddress` authoritative row，观察日期2026-08-26。
