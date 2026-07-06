///|
/// Live EtherCAT scan report produced by running MoonECAT generic scan over
/// a lockwire-backed Nic. On wasm-gc the open raises before any I/O, so the
/// report captures the no-live contract.
pub(all) struct MoonEcatLiveScanReport {
  backend : String
  interface_name : String
  live_opened : Bool
  local_mac_length : Int
  device_count : Int
  timed_out : Bool
  error_code : Int
  error_message : String
} derive(Eq, Debug)

///|
pub fn MoonEcatLiveScanReport::passes(self : MoonEcatLiveScanReport) -> Bool {
  self.backend != "" && self.interface_name != ""
}

///|
/// Runs an EtherCAT scan over a lockwire live transport and returns a
/// structured report. The caller picks the backend by passing the extenum
/// kind tag (e.g. @native.NpcapKind); this package stays backend-agnostic.
/// On wasm-gc the open raises EcError::LinkDown, so the report records the
/// no-live failure without touching a NIC.
pub fn moonecat_live_scan_report(
  kind : @live.LiveTransportKind,
  interface_name : String,
  allow_live : Bool,
  timeout_ns? : Int64 = 1_000_000_000L,
) -> MoonEcatLiveScanReport {
  let backend_label = @live.live_transport_kind_label(kind)
  try {
    let nic = LockwireNic::open_with_backend(kind, interface_name, allow_live~)
    let duration : @hal.Duration = @hal.Duration::Duration(timeout_ns)
    let report = @runtime.scan(nic, duration)
    nic.close()
    {
      backend: backend_label,
      interface_name,
      live_opened: nic.live_opened(),
      local_mac_length: nic.local_mac().length(),
      device_count: report.slave_count,
      timed_out: false,
      error_code: 0,
      error_message: "",
    }
  } catch {
    err =>
      {
        backend: backend_label,
        interface_name,
        live_opened: false,
        local_mac_length: 0,
        device_count: 0,
        timed_out: false,
        error_code: moonecat_ec_error_code(err),
        error_message: moonecat_ec_error_message(err),
      }
  }
}

///|
fn moonecat_ec_error_code(err : @hal.EcError) -> Int {
  match err {
    @hal.EcError::LinkDown => -1
    @hal.EcError::RecvTimeout => -2
    @hal.EcError::SendFailed(_) => -3
    @hal.EcError::RecvFailed(_) => -4
    @hal.EcError::ConfigMismatch(_) => -5
    _ => -99
  }
}

///|
fn moonecat_ec_error_message(err : @hal.EcError) -> String {
  match err {
    @hal.EcError::LinkDown => "link down"
    @hal.EcError::RecvTimeout => "receive timeout"
    @hal.EcError::SendFailed(msg) => "send failed: " + msg
    @hal.EcError::RecvFailed(msg) => "receive failed: " + msg
    @hal.EcError::ConfigMismatch(msg) => "config mismatch: " + msg
    _ => "ethercat error"
  }
}

///|
pub fn moonecat_live_scan_report_lines(
  report : MoonEcatLiveScanReport,
) -> Array[String] {
  [
    "schema=moonecat.live-scan.v1",
    "backend=" + report.backend,
    "interface=" + report.interface_name,
    "live_opened=" + report.live_opened.to_string(),
    "local_mac_length=" + report.local_mac_length.to_string(),
    "device_count=" + report.device_count.to_string(),
    "timed_out=" + report.timed_out.to_string(),
    "error_code=" + report.error_code.to_string(),
    "error_message=" + report.error_message,
  ]
}
