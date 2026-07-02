# Fieldbus Core

`afate/fieldbus_core` is the local profile layer for protocol-neutral fieldbus semantics. W0 provides the CiA 402 profile as a pure MoonBit package before any protocol-specific adapter is published; W1A adds a local CANopen binding skeleton that reuses the same object contracts.

`moonecat_master_harness/` is the provider-owned delivery descriptor for a MoonECAT minimal master. It records the intended `@hal.Nic` / `@hal.ZeroCopyNic` / `@hal.Clock` bindings to Lockwire native link sessions and frame-pool/clock substrate without importing MoonECAT into Lockwire, and now owns the no-live handoff inventory for `list-if` / `scan` / `validate` / `run` / `run-zc` / diagnostic live CLI surfaces. Concrete MoonECAT adapter wrappers and live evidence remain provider-side work.

`profinet_master_harness/` is the matching provider-owned delivery descriptor for `profinet_master`. It records how the former `ffi/rawnet`, `ffi/udpnet`, and `ffi/pcapdump` surfaces bind to Lockwire native link sessions, UDP, pcap writer, and highres clock substrate. DCP/helper/RT/pcap/root-facade live CLI handoffs carry capability labels and manual evidence slots, while the protocol stack stays free of `lockwire` imports.

The migration cost is intentionally concentrated in those live CLI handoffs: protocol/runtime packages stay sans-I/O and `lockwire`-free, while `fieldbus_core/*_harness` owns the provider delivery shape that can later connect driver, stack, trace, replay, and manual evidence.

`cmd/main` provides the no-live provider harness command entry:

```text
moon run fieldbus_core/cmd/main -- harness-handoffs --provider all
moon run fieldbus_core/cmd/main -- harness-handoffs --provider moonecat
moon run fieldbus_core/cmd/main -- harness-handoffs --provider profinet
```

These commands only print the handoff inventory, required binding ids, harness entry names, and manual evidence slots. They do not open a NIC or execute provider live I/O.

```mbt check
///|
test "cia402 profile binding smoke" {
  assert_eq(cia402_coe_bindings().length(), 6)
  assert_eq(canopen_cia402_bindings().length(), 6)
}
```
