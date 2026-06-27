///|
/// Concord root package.

///|
pub fn package_id() -> String {
  "concord"
}

///|
pub using @protocol_ast {
  type GlobalProtocol,
  type LocalDirection,
  type LocalProtocol,
  type LocalStep,
  type ProtocolLintIssue,
  type ProtocolLintReport,
  type ProtocolMessage,
  type ProtocolMonitor,
  type ProtocolMonitorReport,
  type ProtocolViolation,
  type Role,
  axis_authority_protocol,
  role,
}
