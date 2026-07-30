///|
/// Concord root façade for persistent Global Protocol truth and projection.

///|
pub fn package_id() -> String {
  "concord"
}

///|
pub fn interface_version() -> Int {
  @protocol_ast.interface_version()
}

///|
pub using @protocol_ast {
  type GlobalProtocol,
  type GlobalProtocolContentDomain,
  type Interaction,
  type LocalBranch,
  type LocalDirection,
  type LocalInteraction,
  type LocalNode,
  type LocalProtocol,
  type ProtocolBranch,
  type ProtocolCodecError,
  type ProtocolError,
  type ProtocolIssueKind,
  type ProtocolLintIssue,
  type ProtocolLintReport,
  type ProtocolNode,
  type Role,
  axis_authority_protocol,
  global_protocol_from_canonical_json,
  role,
}
