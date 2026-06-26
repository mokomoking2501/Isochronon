///|
/// Lockwire root package.
///
/// The Isochronon repository is a MoonBit workspace. Lockwire is the first
/// member module and the first implemented artifact in the framework.

///|
pub let project_name : String = "Lockwire"

///|
pub let framework_name : String = "Isochronon"

///|
pub fn m0_scope() -> String {
  "MoonBit workspace member skeleton for Lockwire MVP packages"
}

///|
pub fn package_ids() -> Array[String] {
  [
    @core.package_id(),
    @clock.package_id(),
    @sim.package_id(),
    @scenario.package_id(),
    @trace.package_id(),
    @fault.package_id(),
    @resource.package_id(),
    @observe.package_id(),
  ]
}

///|
pub using @core {
  type BackendProfile,
  type MvpStage,
  backend_profile_label,
  backend_profiles,
  mvp_stage_label,
  mvp_stages,
}
