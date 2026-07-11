///|
/// Typed resources for E5C5 host Npcap interface discovery.

///|
pub(all) struct WorkbenchNpcapInterface {
  name : String
  description : String
  display_label : String
  selectable : Bool
  observed : Bool
} derive(Eq, Debug, ToJson, FromJson)

///|
pub(all) struct WorkbenchInterfaceDiscoverySnapshot {
  schema : String
  status : String
  sequence : Int
  source : String
  adapter : String
  enumeration_attempted : Bool
  native_backend_present : Bool
  npcap_runtime_available : Bool
  interface_listing_supported : Bool
  owner_report_valid : Bool
  raw_interface_count : Int
  retained_interface_count : Int
  dropped_interface_count : Int
  invalid_interface_count : Int
  duplicate_interface_count : Int
  truncated_interface_count : Int
  listing_digest : Int
  last_error_code : Int
  last_error_message : String
  interfaces_observed : Bool
  server_opens_nic_now : Bool
  server_executes_live_io_now : Bool
  device_scan_performed : Bool
  capture_performed : Bool
  runtime_observation_verified : Bool
  live_evidence_claim : Bool
  interfaces : Array[WorkbenchNpcapInterface]
} derive(Eq, Debug, ToJson, FromJson)

///|
pub fn WorkbenchInterfaceDiscoverySnapshot::to_json_text(
  self : WorkbenchInterfaceDiscoverySnapshot,
) -> String {
  self.to_json().stringify()
}

///|
pub fn WorkbenchInterfaceDiscoverySnapshot::contains_exact(
  self : WorkbenchInterfaceDiscoverySnapshot,
  interface_name : String,
) -> Bool {
  self.interfaces.any(interface => interface.name == interface_name)
}

///|
pub fn WorkbenchInterfaceDiscoverySnapshot::passes_no_open_boundary(
  self : WorkbenchInterfaceDiscoverySnapshot,
) -> Bool {
  self.schema == @shared.Interfaces.response_schema() &&
  self.sequence > 0 &&
  self.source == "lockwire.native.npcap.interface-list" &&
  self.adapter == "windows-npcap" &&
  self.enumeration_attempted &&
  self.raw_interface_count >= 0 &&
  self.retained_interface_count == self.interfaces.length() &&
  self.retained_interface_count >= 0 &&
  self.retained_interface_count <= workbench_interface_capacity() &&
  self.dropped_interface_count >= 0 &&
  self.raw_interface_count ==
  self.retained_interface_count + self.dropped_interface_count &&
  self.invalid_interface_count >= 0 &&
  self.duplicate_interface_count >= 0 &&
  self.truncated_interface_count >= 0 &&
  self.dropped_interface_count ==
  self.invalid_interface_count +
  self.duplicate_interface_count +
  self.truncated_interface_count &&
  self.listing_digest >= 0 &&
  self.interfaces_observed == (self.retained_interface_count > 0) &&
  !self.server_opens_nic_now &&
  !self.server_executes_live_io_now &&
  !self.device_scan_performed &&
  !self.capture_performed &&
  !self.runtime_observation_verified &&
  !self.live_evidence_claim &&
  discovery_status_is_valid(self) &&
  interfaces_are_normalized(self.interfaces)
}

///|
fn discovery_status_is_valid(
  snapshot : WorkbenchInterfaceDiscoverySnapshot,
) -> Bool {
  match snapshot.status {
    "available" =>
      snapshot.owner_report_valid &&
      snapshot.native_backend_present &&
      snapshot.npcap_runtime_available &&
      snapshot.interface_listing_supported &&
      snapshot.last_error_code > 0 &&
      snapshot.retained_interface_count > 0
    "empty" =>
      snapshot.owner_report_valid &&
      snapshot.native_backend_present &&
      snapshot.npcap_runtime_available &&
      snapshot.interface_listing_supported &&
      snapshot.last_error_code > 0 &&
      snapshot.retained_interface_count == 0
    "unsupported" =>
      snapshot.owner_report_valid &&
      (
        !snapshot.native_backend_present ||
        !snapshot.npcap_runtime_available ||
        !snapshot.interface_listing_supported
      ) &&
      snapshot.retained_interface_count == 0
    "failed" =>
      snapshot.owner_report_valid &&
      snapshot.native_backend_present &&
      snapshot.npcap_runtime_available &&
      snapshot.interface_listing_supported &&
      snapshot.last_error_code <= 0 &&
      snapshot.retained_interface_count == 0
    "invalid-owner-report" =>
      !snapshot.owner_report_valid && snapshot.retained_interface_count == 0
    _ => false
  }
}

///|
fn interfaces_are_normalized(
  interfaces : ArrayView[WorkbenchNpcapInterface],
) -> Bool {
  let mut previous = ""
  for interface in interfaces {
    if !interface.selectable ||
      !interface.observed ||
      !valid_npcap_interface_name(interface.name) ||
      interface.name.trim().to_owned() != interface.name ||
      interface.description.trim().to_owned() != interface.description ||
      interface.display_label !=
      interface_display_label(interface.name, interface.description) ||
      (previous.length() > 0 && previous.compare(interface.name) >= 0) {
      return false
    }
    previous = interface.name
  }
  true
}
