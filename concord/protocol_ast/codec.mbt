///|
/// Strict canonical codec for persistent Global Protocol documents.

///|
const GLOBAL_PROTOCOL_SCHEMA : String = "isochronon.global-protocol"

///|
const GLOBAL_PROTOCOL_SCHEMA_VERSION : Int = 1

///|
pub(all) suberror ProtocolCodecError {
  InvalidJson(String)
  NonCanonicalJson
  UnsupportedSchema(String, Int)
  InvalidDocument(String)
} derive(Eq, Debug)

///|
pub(all) enum GlobalProtocolContentDomain {
  GlobalProtocolContent
}

///|
pub impl @isocontent.ContentDomain for GlobalProtocolContentDomain with fn separator(
  _self,
) {
  "isochronon.global-protocol"
}

///|
priv struct GlobalProtocolDocument {
  schema : String
  version : Int
  protocol_id : String
  body : ProtocolNodeDocument
} derive(ToJson, FromJson)

///|
priv enum ProtocolNodeDocument {
  EndDocument
  SendDocument(InteractionDocument, ProtocolNodeDocument)
  ChoiceDocument(String, Array[ProtocolBranchDocument])
  RecDocument(String, ProtocolNodeDocument)
  ContinueDocument(String)
  TimeoutDocument(String, ProtocolNodeDocument, ProtocolNodeDocument)
  FaultDocument(String, ProtocolNodeDocument, ProtocolNodeDocument)
  ParallelDocument(Array[ProtocolNodeDocument], ProtocolNodeDocument)
} derive(ToJson, FromJson)

///|
priv struct InteractionDocument {
  from : String
  to : String
  label : String
  contract_id : String
} derive(ToJson, FromJson)

///|
priv struct ProtocolBranchDocument {
  label : String
  body : ProtocolNodeDocument
} derive(ToJson, FromJson)

///|
pub fn GlobalProtocol::to_canonical_json(self : GlobalProtocol) -> String {
  ToJson::to_json(global_protocol_document(self)).stringify()
}

///|
pub fn GlobalProtocol::canonical_content(
  self : GlobalProtocol,
) -> @isocontent.CanonicalBytes[GlobalProtocolContentDomain] {
  try! @isocontent.CanonicalBytes::new(
    GlobalProtocolContent,
    schema_version=GLOBAL_PROTOCOL_SCHEMA_VERSION,
    @utf8.encode(self.to_canonical_json()),
  )
}

///|
pub fn GlobalProtocol::digest_hex(self : GlobalProtocol) -> String {
  self.canonical_content().digest().to_hex()
}

///|
pub fn global_protocol_from_canonical_json(
  text : String,
) -> GlobalProtocol raise ProtocolCodecError {
  let parsed = @json.parse(text[:]) catch {
    error => raise InvalidJson("\{Repr(error)}")
  }
  let document : GlobalProtocolDocument = @json.from_json(parsed) catch {
    error => raise InvalidJson("\{Repr(error)}")
  }
  if ToJson::to_json(document).stringify() != text {
    raise NonCanonicalJson
  }
  if document.schema != GLOBAL_PROTOCOL_SCHEMA ||
    document.version != GLOBAL_PROTOCOL_SCHEMA_VERSION {
    raise UnsupportedSchema(document.schema, document.version)
  }
  let decoded = GlobalProtocol::new(
    protocol_id=document.protocol_id,
    body=decode_protocol_node(document.body),
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
  if decoded.to_canonical_json() != text {
    raise NonCanonicalJson
  }
  decoded
}

///|
fn global_protocol_document(
  protocol : GlobalProtocol,
) -> GlobalProtocolDocument {
  {
    schema: GLOBAL_PROTOCOL_SCHEMA,
    version: GLOBAL_PROTOCOL_SCHEMA_VERSION,
    protocol_id: protocol.protocol_id(),
    body: protocol_node_document(protocol.body()),
  }
}

///|
fn protocol_node_document(node : ProtocolNode) -> ProtocolNodeDocument {
  match node {
    End => EndDocument
    Send(interaction, next) =>
      SendDocument(
        interaction_document(interaction),
        protocol_node_document(next),
      )
    Choice(selector, branches) =>
      ChoiceDocument(
        selector.label(),
        branches.map(branch => {
          (
            {
              label: branch.label(),
              body: protocol_node_document(branch.body()),
            } : ProtocolBranchDocument)
        }),
      )
    Rec(name, body) => RecDocument(name, protocol_node_document(body))
    Continue(name) => ContinueDocument(name)
    Timeout(after_ns, body, fallback) =>
      TimeoutDocument(
        after_ns.to_string(),
        protocol_node_document(body),
        protocol_node_document(fallback),
      )
    Fault(fault_id, body, recovery) =>
      FaultDocument(
        fault_id,
        protocol_node_document(body),
        protocol_node_document(recovery),
      )
    Parallel(branches, next) =>
      ParallelDocument(
        branches.map(protocol_node_document),
        protocol_node_document(next),
      )
  }
}

///|
fn interaction_document(interaction : Interaction) -> InteractionDocument {
  {
    from: interaction.from().label(),
    to: interaction.to().label(),
    label: interaction.label(),
    contract_id: interaction.contract_id().value(),
  }
}

///|
fn decode_protocol_node(
  document : ProtocolNodeDocument,
) -> ProtocolNode raise ProtocolCodecError {
  match document {
    EndDocument => End
    SendDocument(interaction, next) =>
      ProtocolNode::send(
        decode_interaction(interaction),
        decode_protocol_node(next),
      )
    ChoiceDocument(selector, branches) =>
      ProtocolNode::choice(
        decode_role(selector),
        branches.map(branch => {
          ProtocolBranch::new(
            label=branch.label,
            body=decode_protocol_node(branch.body),
          ) catch {
            error => raise InvalidDocument("\{Repr(error)}")
          }
        }),
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    RecDocument(name, body) =>
      ProtocolNode::rec(name, decode_protocol_node(body)) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    ContinueDocument(name) =>
      ProtocolNode::continue_rec(name) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    TimeoutDocument(after_ns, body, fallback) =>
      ProtocolNode::timeout(
        decode_int64(after_ns),
        decode_protocol_node(body),
        decode_protocol_node(fallback),
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    FaultDocument(fault_id, body, recovery) =>
      ProtocolNode::fault(
        fault_id,
        decode_protocol_node(body),
        decode_protocol_node(recovery),
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
    ParallelDocument(branches, next) =>
      ProtocolNode::parallel(
        branches.map(decode_protocol_node),
        decode_protocol_node(next),
      ) catch {
        error => raise InvalidDocument("\{Repr(error)}")
      }
  }
}

///|
fn decode_interaction(
  document : InteractionDocument,
) -> Interaction raise ProtocolCodecError {
  Interaction::new(
    from=decode_role(document.from),
    to=decode_role(document.to),
    label=document.label,
    contract_id=@isocontract.ContractId::new(document.contract_id) catch {
      error => raise InvalidDocument("\{Repr(error)}")
    },
  ) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn decode_role(value : String) -> Role raise ProtocolCodecError {
  role(name=value) catch {
    error => raise InvalidDocument("\{Repr(error)}")
  }
}

///|
fn decode_int64(value : String) -> Int64 raise ProtocolCodecError {
  @string.parse_int64(value) catch {
    _ => raise InvalidDocument("invalid int64 " + value)
  }
}
