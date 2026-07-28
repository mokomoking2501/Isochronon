# Fieldbus Core

`mokomoking2501/fieldbus_core` is the local profile layer for protocol-neutral fieldbus semantics. W0 provides the CiA 402 profile as a pure MoonBit package before any protocol-specific adapter is published; W1A adds a local CANopen binding skeleton that reuses the same object contracts.

`moonecat_master_harness/` is the provider-owned delivery descriptor for a MoonECAT minimal master. It records the intended `@hal.Nic` / `@hal.ZeroCopyNic` / `@hal.Clock` bindings to Lockwire native link sessions and frame-pool/clock substrate without importing MoonECAT into Lockwire, and now owns the no-live handoff inventory for `list-if` / `scan` / `validate` / `run` / `run-zc` / diagnostic live CLI surfaces. Concrete MoonECAT adapter wrappers and live evidence remain provider-side work.

`profinet_master_harness/` is the matching provider-owned delivery descriptor for `profinet_master`. It records how the former `ffi/rawnet`, `ffi/udpnet`, and `ffi/pcapdump` surfaces bind to Lockwire native link sessions, UDP, pcap writer, and highres clock substrate. DCP/helper/RT/pcap/root-facade live CLI handoffs carry capability labels and manual evidence slots, while the protocol stack stays free of `lockwire` imports.

`profinet_load_profile/` owns the PROFINET/DCP/SNMP-specific offline load
fixture and ART/PI evidence boundary. It configures the protocol-neutral
`lockwire/sim` Fabric load runner; Lockwire no longer exports these provider
labels or certification fields.

The migration cost is intentionally concentrated in those live CLI handoffs: protocol/runtime packages stay sans-I/O and `lockwire`-free, while `fieldbus_core/*_harness` owns the provider delivery shape that can later connect driver, stack, trace, replay, and manual evidence.

`cmd/main` provides the no-live provider harness command entry:

```text
moon run fieldbus_core/cmd/main harness-handoffs --provider all
moon run fieldbus_core/cmd/main harness-handoffs --provider moonecat
moon run fieldbus_core/cmd/main harness-handoffs --provider profinet
moon run fieldbus_core/cmd/main harness-coverage
moon run fieldbus_core/cmd/main harness-run-plan --provider moonecat --handoff scan --target windows-npcap
moon run fieldbus_core/cmd/main harness-exec --provider moonecat --handoff scan --target windows-npcap --interface '\Device\NPF_{...}' --allow-live --confirm-interface '\Device\NPF_{...}'
moon run fieldbus_core/cmd/main harness-exec --provider profinet --handoff rpc-b4 --target windows-npcap --interface '\Device\NPF_{...}' --allow-live --confirm-interface '\Device\NPF_{...}' --provider-arg 192.168.0.10
moon run fieldbus_core/cmd/main harness-exec --provider profinet --handoff rpc-probe --target windows-npcap --interface '\Device\NPF_{...}' --allow-live --confirm-interface '\Device\NPF_{...}' --provider-arg 192.168.0.10
powershell -ExecutionPolicy Bypass -File scripts\provider-harness-exec.ps1 -Provider moonecat -Handoff scan
powershell -ExecutionPolicy Bypass -File scripts\provider-harness-exec.ps1 -Provider profinet -Handoff rpc-b4 -InterfaceName '\Device\NPF_{...}' -AllowLiveExecution -ConfirmInterfaceName '\Device\NPF_{...}' -ProviderArg 192.168.0.10
```

These commands print the handoff inventory, coverage matrix, run-plan authorization, and provider-owned CLI argv template. `harness-coverage` expands all 42 provider handoffs across `windows-npcap` and `linux-raw` into 84 cases, including the provider command template status and blocked PROFINET root facade entries. `harness-exec` may produce a command that can open a device when run by an external runner, but the Fieldbus Core command itself still does not open a NIC or execute provider live I/O. The generated argv is command-specific: raw/pcap commands carry `--if` or `--iface`, while UDP-only helpers such as `rpc-probe` keep the interface only as a Fieldbus Core authorization gate.

`scripts/provider-harness-exec.ps1` is the thin execute/collect wrapper for that CLI. It writes `provider-harness-exec-summary.json` plus stdout/stderr artifacts, and deliberately records the provider command as not executed; MoonBit tests own the summary and file fact policies.
The provider run-plan and exec runner stdout policies require an exact
machine-readable line set, so stale status or provider execution lines cannot be
mixed into an otherwise passing evidence stream.

`mokomoking2501/fieldbus_core/provider_handoff_evidence` also owns the no-live command
coverage gate for provider CLIs. It expands the MoonECAT/EtherCAT and PROFINET
handoff inventory across `windows-npcap` and `linux-raw`, checks which commands
produce external-runner argv templates, and keeps PROFINET root facade entries
blocked until they have provider-owned CLI surfaces.

The same coverage gate is part of the provider operator package policy. A
provider package only passes when manifest facts, run-plan/harness-exec runner
facts, and the full Windows/Linux CLI template matrix all pass. The manifest
handoff inventory must align with the coverage inventory, so a partial manifest
cannot borrow a passing full-matrix coverage report. This still does not execute
provider CLIs; it makes missing CLI coverage visible before the package is
handed to an operator.

```mbt check
///|
test "cia402 profile binding smoke" {
  assert_eq(cia402_coe_bindings().length(), 6)
  assert_eq(canopen_cia402_bindings().length(), 6)
}
```
