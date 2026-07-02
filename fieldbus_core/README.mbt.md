# Fieldbus Core

`afate/fieldbus_core` is the local profile layer for protocol-neutral fieldbus semantics. W0 provides the CiA 402 profile as a pure MoonBit package before any protocol-specific adapter is published; W1A adds a local CANopen binding skeleton that reuses the same object contracts.

`moonecat_master_harness/` is the provider-owned delivery descriptor for a MoonECAT minimal master. It now records the intended `@hal.Nic` / `@hal.ZeroCopyNic` / `@hal.Clock` bindings to Lockwire native link sessions and frame-pool/clock substrate without importing MoonECAT into Lockwire. The concrete MoonECAT adapter wrapper and native-FFI deletion remain provider-side work.

`profinet_master_harness/` is the matching provider-owned delivery descriptor for `profinet_master`. It records how the existing `ffi/rawnet`, `ffi/udpnet`, and `ffi/pcapdump` surfaces should bind to Lockwire native link sessions, UDP, pcap writer, and highres clock substrate. The live CLI commands still need to move from `profinet_master/cmd/main` into a harness entry before the old FFI packages can be deleted.

```mbt check
///|
test "cia402 profile binding smoke" {
  assert_eq(cia402_coe_bindings().length(), 6)
  assert_eq(canopen_cia402_bindings().length(), 6)
}
```
