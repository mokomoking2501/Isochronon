///|
/// Concord root package.

///|
pub fn package_id() -> String {
  "concord"
}

///|
pub using @choreo_contract {
  type ChoreographyAlignmentIssue,
  type ChoreographyAlignmentIssueKind,
  type ChoreographyAlignmentReport,
  type ChoreographyContract,
  type ChoreographyStep,
  type LocationRoleBinding,
  axis_authority_choreography_contract,
}

///|
pub using @protocol_ast {
  type ConformanceFailure,
  type ConformanceFailureSource,
  type ConformanceReport,
  type GlobalProtocol,
  type LocalDirection,
  type LocalProtocol,
  type LocalStep,
  type ObserverBackend,
  type ProtocolLintIssue,
  type ProtocolLintReport,
  type ProtocolMessage,
  type ProtocolMonitor,
  type ProtocolMonitorReport,
  type ProtocolViolation,
  type RoleProtocolReport,
  type Role,
  axis_authority_protocol,
  role,
}
