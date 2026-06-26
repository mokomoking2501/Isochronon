///|
/// Lockwire core package skeleton.
///
/// M0 keeps only stable planning vocabulary here. Runtime contracts such as
/// Frame, Endpoint, Medium, Channel, and Reactor are implemented by later tasks.

///|
pub fn package_id() -> String {
  "lockwire/core"
}

///|
pub(all) enum MvpStage {
  M0Skeleton
  M1CoreP2p
  M2ScenarioEvent
  M3TraceReplay
  M4FaultResource
  M5NativeWasmDiff
  M6SegmentToy
  M7Packaging
} derive(Debug, Eq)

///|
pub fn mvp_stages() -> Array[MvpStage] {
  [
    M0Skeleton,
    M1CoreP2p,
    M2ScenarioEvent,
    M3TraceReplay,
    M4FaultResource,
    M5NativeWasmDiff,
    M6SegmentToy,
    M7Packaging,
  ]
}

///|
pub fn mvp_stage_label(stage : MvpStage) -> String {
  match stage {
    M0Skeleton => "M0 Skeleton"
    M1CoreP2p => "M1 Core+P2P"
    M2ScenarioEvent => "M2 Scenario/Event"
    M3TraceReplay => "M3 Trace+Replay"
    M4FaultResource => "M4 Fault+Resource"
    M5NativeWasmDiff => "M5 Native/Wasm Diff"
    M6SegmentToy => "M6 Segment Toy"
    M7Packaging => "M7 Packaging"
  }
}

///|
pub(all) enum BackendProfile {
  SimNative
  SimWasm
  Replay
  RealLinux
  RealEmbedded
} derive(Debug, Eq)

///|
pub fn backend_profiles() -> Array[BackendProfile] {
  [SimNative, SimWasm, Replay, RealLinux, RealEmbedded]
}

///|
pub fn backend_profile_label(profile : BackendProfile) -> String {
  match profile {
    SimNative => "sim-native"
    SimWasm => "sim-wasm"
    Replay => "replay"
    RealLinux => "real-linux"
    RealEmbedded => "real-embedded"
  }
}

///|
pub fn BackendProfile::is_deterministic(profile : BackendProfile) -> Bool {
  match profile {
    SimNative => true
    SimWasm => true
    Replay => true
    RealLinux => false
    RealEmbedded => false
  }
}
