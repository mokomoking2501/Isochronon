///|
/// One immutable compilation result for one project revision and composition.

///|
pub(all) enum ProjectRejectionCode {
  MissingRunPreset
  MissingObjectContract
  ObjectContractDigestMismatch
  MissingProtocol
  ProtocolIdentityMismatch
  ProtocolDigestMismatch
  ProtocolLintRejected
  ProtocolRoleRejected
  MissingProfile
  ProfilePinMismatch
  MissingProviderManifest
  ProviderManifestPinMismatch
  MissingBackend
  AmbiguousBackend
  LinkRequirementRejected
  RunBudgetRejected
  EvidenceLevelRejected
  MissingRunnerAssignment
  AmbiguousRunnerAssignment
  RunnerRegistrationRejected
  UnconsumedRunnerAssignment
} derive(Eq, Debug)

///|
pub fn ProjectRejectionCode::label(self : ProjectRejectionCode) -> String {
  match self {
    MissingRunPreset => "missing-run-preset"
    MissingObjectContract => "missing-object-contract"
    ObjectContractDigestMismatch => "object-contract-digest-mismatch"
    MissingProtocol => "missing-protocol"
    ProtocolIdentityMismatch => "protocol-identity-mismatch"
    ProtocolDigestMismatch => "protocol-digest-mismatch"
    ProtocolLintRejected => "protocol-lint-rejected"
    ProtocolRoleRejected => "protocol-role-rejected"
    MissingProfile => "missing-profile"
    ProfilePinMismatch => "profile-pin-mismatch"
    MissingProviderManifest => "missing-provider-manifest"
    ProviderManifestPinMismatch => "provider-manifest-pin-mismatch"
    MissingBackend => "missing-backend"
    AmbiguousBackend => "ambiguous-backend"
    LinkRequirementRejected => "link-requirement-rejected"
    RunBudgetRejected => "run-budget-rejected"
    EvidenceLevelRejected => "evidence-level-rejected"
    MissingRunnerAssignment => "missing-runner-assignment"
    AmbiguousRunnerAssignment => "ambiguous-runner-assignment"
    RunnerRegistrationRejected => "runner-registration-rejected"
    UnconsumedRunnerAssignment => "unconsumed-runner-assignment"
  }
}

///|
pub struct ProjectRejection {
  priv code : ProjectRejectionCode
  priv subject : String
  priv message : String
}

///|
fn ProjectRejection::new(
  code : ProjectRejectionCode,
  subject : String,
  message : String,
) -> ProjectRejection {
  { code, subject, message }
}

///|
pub fn ProjectRejection::code(self : ProjectRejection) -> ProjectRejectionCode {
  self.code
}

///|
pub fn ProjectRejection::subject(self : ProjectRejection) -> String {
  self.subject
}

///|
pub fn ProjectRejection::message(self : ProjectRejection) -> String {
  self.message
}

///|
pub(all) enum ResolvedDependencyKind {
  ObjectContractDependency
  ProtocolDependency
  ProfileDependency
  ProviderManifestDependency
} derive(Eq, Debug)

///|
pub fn ResolvedDependencyKind::label(self : ResolvedDependencyKind) -> String {
  match self {
    ObjectContractDependency => "object-contract"
    ProtocolDependency => "protocol"
    ProfileDependency => "profile"
    ProviderManifestDependency => "provider-manifest"
  }
}

///|
pub(all) enum ResolvedDependencyIdentity {
  ObjectContractIdentity(String)
  ProtocolIdentity(String)
  ProfileIdentity(String)
  ProviderManifestIdentity(@model.ProviderId, @model.ManifestId)
} derive(Eq, Debug)

///|
pub struct ResolvedDependency {
  priv requirement_id : String
  priv identity : ResolvedDependencyIdentity
  priv revision : Int
  priv digest : String
}

///|
fn ResolvedDependency::new(
  requirement_id : String,
  identity : ResolvedDependencyIdentity,
  revision : Int,
  digest : String,
) -> ResolvedDependency {
  { requirement_id, identity, revision, digest }
}

///|
pub fn ResolvedDependency::kind(
  self : ResolvedDependency,
) -> ResolvedDependencyKind {
  match self.identity {
    ObjectContractIdentity(_) => ObjectContractDependency
    ProtocolIdentity(_) => ProtocolDependency
    ProfileIdentity(_) => ProfileDependency
    ProviderManifestIdentity(_, _) => ProviderManifestDependency
  }
}

///|
pub fn ResolvedDependency::requirement_id(self : ResolvedDependency) -> String {
  self.requirement_id
}

///|
pub fn ResolvedDependency::identity(
  self : ResolvedDependency,
) -> ResolvedDependencyIdentity {
  self.identity
}

///|
pub fn ResolvedDependency::revision(self : ResolvedDependency) -> Int {
  self.revision
}

///|
pub fn ResolvedDependency::digest(self : ResolvedDependency) -> String {
  self.digest
}

///|
pub struct ResolvedLinkPlan {
  priv deployment_id : String
  priv task_binding_id : String
  priv link_requirement_id : String
  priv backend_id : @model.BackendId
}

///|
fn ResolvedLinkPlan::new(
  deployment_id : String,
  task_binding_id : String,
  link_requirement_id : String,
  backend_id : @model.BackendId,
) -> ResolvedLinkPlan {
  { deployment_id, task_binding_id, link_requirement_id, backend_id }
}

///|
pub fn ResolvedLinkPlan::deployment_id(self : ResolvedLinkPlan) -> String {
  self.deployment_id
}

///|
pub fn ResolvedLinkPlan::task_binding_id(self : ResolvedLinkPlan) -> String {
  self.task_binding_id
}

///|
pub fn ResolvedLinkPlan::link_requirement_id(self : ResolvedLinkPlan) -> String {
  self.link_requirement_id
}

///|
pub fn ResolvedLinkPlan::backend_id(
  self : ResolvedLinkPlan,
) -> @model.BackendId {
  self.backend_id
}

///|
pub struct RunnerAssignmentRequirement {
  priv deployment_id : String
  priv task_binding_id : String
  priv protocol_role_binding_id : String
  priv provider_id : @model.ProviderId
  priv backend_id : @model.BackendId
}

///|
fn RunnerAssignmentRequirement::new(
  deployment_id : String,
  task_binding_id : String,
  protocol_role_binding_id : String,
  provider_id : @model.ProviderId,
  backend_id : @model.BackendId,
) -> RunnerAssignmentRequirement {
  {
    deployment_id,
    task_binding_id,
    protocol_role_binding_id,
    provider_id,
    backend_id,
  }
}

///|
pub fn RunnerAssignmentRequirement::deployment_id(
  self : RunnerAssignmentRequirement,
) -> String {
  self.deployment_id
}

///|
pub fn RunnerAssignmentRequirement::task_binding_id(
  self : RunnerAssignmentRequirement,
) -> String {
  self.task_binding_id
}

///|
pub fn RunnerAssignmentRequirement::protocol_role_binding_id(
  self : RunnerAssignmentRequirement,
) -> String {
  self.protocol_role_binding_id
}

///|
pub fn RunnerAssignmentRequirement::provider_id(
  self : RunnerAssignmentRequirement,
) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn RunnerAssignmentRequirement::backend_id(
  self : RunnerAssignmentRequirement,
) -> @model.BackendId {
  self.backend_id
}

///|
pub struct ResolvedRunnerAssignment {
  priv deployment_id : String
  priv task_binding_id : String
  priv protocol_role_binding_id : String
  priv provider_id : @model.ProviderId
  priv runner_id : @model.RunnerId
  priv backend_id : @model.BackendId
}

///|
fn ResolvedRunnerAssignment::new(
  deployment_id : String,
  task_binding_id : String,
  protocol_role_binding_id : String,
  provider_id : @model.ProviderId,
  runner_id : @model.RunnerId,
  backend_id : @model.BackendId,
) -> ResolvedRunnerAssignment {
  {
    deployment_id,
    task_binding_id,
    protocol_role_binding_id,
    provider_id,
    runner_id,
    backend_id,
  }
}

///|
pub fn ResolvedRunnerAssignment::deployment_id(
  self : ResolvedRunnerAssignment,
) -> String {
  self.deployment_id
}

///|
pub fn ResolvedRunnerAssignment::task_binding_id(
  self : ResolvedRunnerAssignment,
) -> String {
  self.task_binding_id
}

///|
pub fn ResolvedRunnerAssignment::protocol_role_binding_id(
  self : ResolvedRunnerAssignment,
) -> String {
  self.protocol_role_binding_id
}

///|
pub fn ResolvedRunnerAssignment::provider_id(
  self : ResolvedRunnerAssignment,
) -> @model.ProviderId {
  self.provider_id
}

///|
pub fn ResolvedRunnerAssignment::runner_id(
  self : ResolvedRunnerAssignment,
) -> @model.RunnerId {
  self.runner_id
}

///|
pub fn ResolvedRunnerAssignment::backend_id(
  self : ResolvedRunnerAssignment,
) -> @model.BackendId {
  self.backend_id
}

///|
enum RunProfilePlanContentDomain {
  RunProfilePlanContent
}

///|
impl @isocontent.ContentDomain for RunProfilePlanContentDomain with fn separator(
  _self,
) {
  "isochronon.run-profile-plan"
}

///|
pub struct RunProfilePlan {
  priv revision_pin : @document.ProjectRevisionPin
  priv composition_pin : BackendCompositionPin
  priv preset_id : String
  priv mode : @model.RunMode
  priv target : @model.RunTarget
  priv backend_id : @model.BackendId
  priv deployment_ids : Array[String]
  priv task_binding_ids : Array[String]
  priv resolved_budget : @model.RunBudget
  priv required_evidence : @model.RequiredEvidenceLevel
  priv digest : @isocontent.ContentDigest[RunProfilePlanContentDomain]
}

///|
fn RunProfilePlan::new(
  revision_pin : @document.ProjectRevisionPin,
  composition_pin : BackendCompositionPin,
  preset : @model.RunPreset,
  backend_id : @model.BackendId,
  deployment_ids : Array[String],
  task_binding_ids : Array[String],
) -> RunProfilePlan {
  let sorted_deployments = sorted_inspection_strings(deployment_ids)
  let sorted_tasks = sorted_inspection_strings(task_binding_ids)
  let digest = run_profile_plan_digest(
    revision_pin, composition_pin, preset, backend_id, sorted_deployments, sorted_tasks,
  )
  {
    revision_pin,
    composition_pin,
    preset_id: preset.id(),
    mode: preset.mode(),
    target: preset.target(),
    backend_id,
    deployment_ids: sorted_deployments,
    task_binding_ids: sorted_tasks,
    resolved_budget: preset.budget(),
    required_evidence: preset.required_evidence(),
    digest,
  }
}

///|
pub fn RunProfilePlan::revision_pin(
  self : RunProfilePlan,
) -> @document.ProjectRevisionPin {
  self.revision_pin
}

///|
pub fn RunProfilePlan::composition_pin(
  self : RunProfilePlan,
) -> BackendCompositionPin {
  self.composition_pin
}

///|
pub fn RunProfilePlan::preset_id(self : RunProfilePlan) -> String {
  self.preset_id
}

///|
pub fn RunProfilePlan::mode(self : RunProfilePlan) -> @model.RunMode {
  self.mode
}

///|
pub fn RunProfilePlan::target(self : RunProfilePlan) -> @model.RunTarget {
  self.target
}

///|
pub fn RunProfilePlan::backend_id(self : RunProfilePlan) -> @model.BackendId {
  self.backend_id
}

///|
pub fn RunProfilePlan::deployment_ids(self : RunProfilePlan) -> Array[String] {
  self.deployment_ids.copy()
}

///|
pub fn RunProfilePlan::task_binding_ids(self : RunProfilePlan) -> Array[String] {
  self.task_binding_ids.copy()
}

///|
pub fn RunProfilePlan::resolved_budget(
  self : RunProfilePlan,
) -> @model.RunBudget {
  self.resolved_budget
}

///|
pub fn RunProfilePlan::required_evidence(
  self : RunProfilePlan,
) -> @model.RequiredEvidenceLevel {
  self.required_evidence
}

///|
pub fn RunProfilePlan::digest_hex(self : RunProfilePlan) -> String {
  self.digest.to_hex()
}

///|
enum ProjectInspectionContentDomain {
  ProjectInspectionContent
}

///|
impl @isocontent.ContentDomain for ProjectInspectionContentDomain with fn separator(
  _self,
) {
  "isochronon.project-inspection"
}

///|
pub struct ProjectInspection {
  priv revision_pin : @document.ProjectRevisionPin
  priv composition_pin : BackendCompositionPin
  priv selected_preset_id : String
  priv resolved_dependencies : Array[ResolvedDependency]
  priv resolved_links : Array[ResolvedLinkPlan]
  priv runner_requirements : Array[RunnerAssignmentRequirement]
  priv runner_assignments : Array[ResolvedRunnerAssignment]
  priv plan : RunProfilePlan?
  priv rejections : Array[ProjectRejection]
  priv digest : @isocontent.ContentDigest[ProjectInspectionContentDomain]
}

///|
pub fn ProjectInspection::revision_pin(
  self : ProjectInspection,
) -> @document.ProjectRevisionPin {
  self.revision_pin
}

///|
pub fn ProjectInspection::composition_pin(
  self : ProjectInspection,
) -> BackendCompositionPin {
  self.composition_pin
}

///|
pub fn ProjectInspection::selected_preset_id(
  self : ProjectInspection,
) -> String {
  self.selected_preset_id
}

///|
pub fn ProjectInspection::resolved_dependencies(
  self : ProjectInspection,
) -> Array[ResolvedDependency] {
  self.resolved_dependencies.copy()
}

///|
pub fn ProjectInspection::resolved_links(
  self : ProjectInspection,
) -> Array[ResolvedLinkPlan] {
  self.resolved_links.copy()
}

///|
pub fn ProjectInspection::runner_requirements(
  self : ProjectInspection,
) -> Array[RunnerAssignmentRequirement] {
  self.runner_requirements.copy()
}

///|
pub fn ProjectInspection::runner_assignments(
  self : ProjectInspection,
) -> Array[ResolvedRunnerAssignment] {
  self.runner_assignments.copy()
}

///|
pub fn ProjectInspection::plan(self : ProjectInspection) -> RunProfilePlan? {
  self.plan
}

///|
pub fn ProjectInspection::rejections(
  self : ProjectInspection,
) -> Array[ProjectRejection] {
  self.rejections.copy()
}

///|
pub fn ProjectInspection::passes(self : ProjectInspection) -> Bool {
  self.rejections.is_empty() && self.plan is Some(_)
}

///|
pub fn ProjectInspection::digest_hex(self : ProjectInspection) -> String {
  self.digest.to_hex()
}

///|
pub fn inspect_project(
  document : @model.ProjectDocument,
  revision : @document.ProjectRevision,
  catalog : ProjectCompilationCatalog,
  selected_preset_id : String,
) -> ProjectInspection {
  let revision_pin = @document.ProjectRevisionPin::new(document, revision)
  let composition_pin = catalog.pin()
  let resolved_dependencies : Array[ResolvedDependency] = []
  let rejections : Array[ProjectRejection] = []
  resolve_dependencies(document, catalog, resolved_dependencies, rejections)
  let preset = document.run_preset(selected_preset_id)
  let resolved_links : Array[ResolvedLinkPlan] = []
  let runner_requirements : Array[RunnerAssignmentRequirement] = []
  let runner_assignments : Array[ResolvedRunnerAssignment] = []
  let mut plan : RunProfilePlan? = None
  match preset {
    None =>
      push_rejection(
        rejections,
        MissingRunPreset,
        selected_preset_id,
        "selected run preset does not exist",
      )
    Some(selected) => {
      validate_protocols(document, catalog, rejections)
      let backend = resolve_backend(document, selected, catalog, rejections)
      match backend {
        Some(offer) => {
          let deployment_ids = selected.deployment_ids()
          let task_binding_ids : Array[String] = []
          for deployment_id in deployment_ids {
            match document.deployment(deployment_id) {
              Some(deployment) =>
                for binding in deployment.task_bindings() {
                  task_binding_ids.push(binding.id())
                  resolved_links.push(
                    ResolvedLinkPlan::new(
                      deployment.id(),
                      binding.id(),
                      binding.link_requirement_id(),
                      offer.backend_id(),
                    ),
                  )
                  resolve_runner_requirements(
                    revision_pin, document, selected, deployment, binding, offer,
                    catalog, runner_requirements, runner_assignments, rejections,
                  )
                }
              None => ()
            }
          }
          reject_unconsumed_runner_assignments(
            revision_pin, selected, catalog, runner_assignments, rejections,
          )
          if !has_run_resolution_rejection(rejections) {
            plan = Some(
              RunProfilePlan::new(
                revision_pin,
                composition_pin,
                selected,
                offer.backend_id(),
                deployment_ids,
                task_binding_ids,
              ),
            )
          }
        }
        None => ()
      }
    }
  }
  sort_resolved_dependencies(resolved_dependencies)
  sort_resolved_links(resolved_links)
  sort_runner_requirements(runner_requirements)
  sort_runner_assignments(runner_assignments)
  sort_rejections(rejections)
  let digest = project_inspection_digest(
    revision_pin, composition_pin, selected_preset_id, resolved_dependencies, resolved_links,
    runner_requirements, runner_assignments, plan, rejections,
  )
  {
    revision_pin,
    composition_pin,
    selected_preset_id,
    resolved_dependencies,
    resolved_links,
    runner_requirements,
    runner_assignments,
    plan,
    rejections,
    digest,
  }
}

///|
fn resolve_dependencies(
  document : @model.ProjectDocument,
  catalog : ProjectCompilationCatalog,
  resolved : Array[ResolvedDependency],
  rejections : Array[ProjectRejection],
) -> Unit {
  let dependencies = document.dependencies()
  for requirement in dependencies.object_contracts() {
    let matches = catalog
      .object_contracts()
      .filter(registration => registration.requirement_id() == requirement.id())
    if matches.is_empty() {
      push_rejection(
        rejections,
        MissingObjectContract,
        requirement.id(),
        "object contract registration is missing",
      )
    } else {
      let registration = matches[0]
      let actual = registration.contracts().digest_hex()
      if actual != requirement.contract_set_digest() {
        push_rejection(
          rejections,
          ObjectContractDigestMismatch,
          requirement.id(),
          "object contract digest does not match project pin",
        )
      } else {
        resolved.push(
          ResolvedDependency::new(
            requirement.id(),
            ObjectContractIdentity(requirement.id()),
            1,
            actual,
          ),
        )
      }
    }
  }
  for requirement in dependencies.protocols() {
    let matches = catalog
      .protocols()
      .filter(registration => registration.requirement_id() == requirement.id())
    if matches.is_empty() {
      push_rejection(
        rejections,
        MissingProtocol,
        requirement.id(),
        "global protocol registration is missing",
      )
    } else {
      let registration = matches[0]
      let protocol = registration.protocol()
      if protocol.protocol_id() != requirement.protocol_id() {
        push_rejection(
          rejections,
          ProtocolIdentityMismatch,
          requirement.id(),
          "global protocol identity does not match project pin",
        )
      } else if protocol.digest_hex() != requirement.protocol_digest() {
        push_rejection(
          rejections,
          ProtocolDigestMismatch,
          requirement.id(),
          "global protocol digest does not match project pin",
        )
      } else {
        resolved.push(
          ResolvedDependency::new(
            requirement.id(),
            ProtocolIdentity(protocol.protocol_id()),
            1,
            protocol.digest_hex(),
          ),
        )
      }
    }
  }
  for requirement in dependencies.profiles() {
    let matches = catalog
      .profiles()
      .filter(profile => profile.profile_id() == requirement.profile_id())
    if matches.is_empty() {
      push_rejection(
        rejections,
        MissingProfile,
        requirement.id(),
        "profile registration is missing",
      )
    } else {
      let offer = matches[0]
      if offer.revision() != requirement.revision() ||
        offer.digest() != requirement.profile_digest() {
        push_rejection(
          rejections,
          ProfilePinMismatch,
          requirement.id(),
          "profile revision or digest does not match project pin",
        )
      } else {
        resolved.push(
          ResolvedDependency::new(
            requirement.id(),
            ProfileIdentity(offer.profile_id()),
            offer.revision(),
            offer.digest(),
          ),
        )
      }
    }
  }
  for requirement in dependencies.providers() {
    let matches = catalog
      .provider_manifests()
      .filter(manifest => {
        manifest.provider_id() == requirement.provider_id() &&
        manifest.manifest_id() == requirement.manifest_id()
      })
    if matches.is_empty() {
      push_rejection(
        rejections,
        MissingProviderManifest,
        requirement.id(),
        "provider manifest registration is missing",
      )
    } else {
      let offer = matches[0]
      if offer.revision() != requirement.manifest_revision() ||
        offer.digest() != requirement.manifest_digest() {
        push_rejection(
          rejections,
          ProviderManifestPinMismatch,
          requirement.id(),
          "provider manifest revision or digest does not match project pin",
        )
      } else {
        resolved.push(
          ResolvedDependency::new(
            requirement.id(),
            ProviderManifestIdentity(offer.provider_id(), offer.manifest_id()),
            offer.revision(),
            offer.digest(),
          ),
        )
      }
    }
  }
}

///|
fn validate_protocols(
  document : @model.ProjectDocument,
  catalog : ProjectCompilationCatalog,
  rejections : Array[ProjectRejection],
) -> Unit {
  for requirement in document.dependencies().protocols() {
    for registration in catalog.protocols() {
      if registration.requirement_id() == requirement.id() &&
        registration.protocol().digest_hex() == requirement.protocol_digest() {
        let roles = registration.protocol().roles().map(role => role.label())
        for binding in document.protocol_role_bindings() {
          if binding.protocol_requirement_id() == requirement.id() &&
            !roles.contains(binding.role()) {
            push_rejection(
              rejections,
              ProtocolRoleRejected,
              binding.id(),
              "protocol role is not present in selected GlobalProtocol",
            )
          }
        }
      }
    }
  }
  for application in document.applications() {
    for protocol_requirement_id in application.protocol_requirement_ids() {
      let protocol_matches = catalog
        .protocols()
        .filter(registration => {
          registration.requirement_id() == protocol_requirement_id &&
          document
          .dependencies()
          .protocols()
          .any(requirement => {
            requirement.id() == protocol_requirement_id &&
            requirement.protocol_id() == registration.protocol().protocol_id() &&
            requirement.protocol_digest() ==
            registration.protocol().digest_hex()
          })
        })
      if protocol_matches.length() != 1 {
        continue
      }
      let contracts : Array[@isocontract.ObjectContract] = []
      for
        contract_requirement_id in application.object_contract_requirement_ids() {
        let contract_matches = catalog
          .object_contracts()
          .filter(registration => {
            registration.requirement_id() == contract_requirement_id &&
            document
            .dependencies()
            .object_contracts()
            .any(requirement => {
              requirement.id() == contract_requirement_id &&
              requirement.contract_set_digest() ==
              registration.contracts().digest_hex()
            })
          })
        if contract_matches.length() == 1 {
          for contract in contract_matches[0].contracts().contracts() {
            contracts.push(contract)
          }
        }
      }
      if contracts.is_empty() {
        push_rejection(
          rejections,
          ProtocolLintRejected,
          application.id() + ":" + protocol_requirement_id,
          "application protocol has no selected object contract set",
        )
        continue
      }
      let contract_set = @isocontract.ContractSet::new(contracts) catch {
        _ => {
          push_rejection(
            rejections,
            ProtocolLintRejected,
            application.id() + ":" + protocol_requirement_id,
            "application object contract selection is not a valid contract set",
          )
          continue
        }
      }
      let report = protocol_matches[0].protocol().lint(contract_set)
      if !report.passes() {
        push_rejection(
          rejections,
          ProtocolLintRejected,
          application.id() + ":" + protocol_requirement_id,
          "global protocol lint rejected the application contract selection",
        )
      }
    }
  }
}

///|
fn resolve_backend(
  document : @model.ProjectDocument,
  preset : @model.RunPreset,
  catalog : ProjectCompilationCatalog,
  rejections : Array[ProjectRejection],
) -> BackendOffer? {
  let mode_target = catalog
    .backends()
    .filter(backend => {
      backend.mode() == preset.mode() && backend.target() == preset.target()
    })
  if mode_target.is_empty() {
    push_rejection(
      rejections,
      MissingBackend,
      preset.id(),
      "no backend matches selected mode and target",
    )
    return None
  }
  let selected_links : Array[@model.LinkRequirement] = []
  for deployment_id in preset.deployment_ids() {
    match document.deployment(deployment_id) {
      Some(deployment) =>
        for binding in deployment.task_bindings() {
          match document.link_requirement(binding.link_requirement_id()) {
            Some(requirement) => selected_links.push(requirement)
            None => ()
          }
        }
      None => ()
    }
  }
  let link_matches = mode_target.filter(backend => {
    selected_links.all(requirement => backend.supports_link(requirement))
  })
  if link_matches.is_empty() {
    push_rejection(
      rejections,
      LinkRequirementRejected,
      preset.id(),
      "no backend satisfies all selected link requirements",
    )
    return None
  }
  let budget_matches = link_matches.filter(backend => {
    backend.supports_budget(preset.budget())
  })
  if budget_matches.is_empty() {
    push_rejection(
      rejections,
      RunBudgetRejected,
      preset.id(),
      "backend cannot satisfy requested run budget without clamping",
    )
    return None
  }
  let evidence_matches = budget_matches.filter(backend => {
    backend.evidence().rank() >= preset.required_evidence().rank()
  })
  if evidence_matches.is_empty() {
    push_rejection(
      rejections,
      EvidenceLevelRejected,
      preset.id(),
      "backend evidence level does not satisfy selected preset",
    )
    return None
  }
  if evidence_matches.length() > 1 {
    push_rejection(
      rejections,
      AmbiguousBackend,
      preset.id(),
      "multiple backends satisfy selected preset",
    )
    return None
  }
  Some(evidence_matches[0])
}

///|
fn resolve_runner_requirements(
  revision_pin : @document.ProjectRevisionPin,
  document : @model.ProjectDocument,
  preset : @model.RunPreset,
  deployment : @model.ApplicationDeployment,
  task_binding : @model.TaskBinding,
  backend : BackendOffer,
  catalog : ProjectCompilationCatalog,
  requirements : Array[RunnerAssignmentRequirement],
  resolved : Array[ResolvedRunnerAssignment],
  rejections : Array[ProjectRejection],
) -> Unit {
  for role_binding_id in task_binding.protocol_role_binding_ids() {
    match document.protocol_role_binding(role_binding_id) {
      Some(role_binding) => {
        let providers = document
          .dependencies()
          .providers()
          .filter(requirement => {
            requirement.id() == role_binding.provider_requirement_id()
          })
        if providers.length() == 1 {
          let provider = providers[0].provider_id()
          requirements.push(
            RunnerAssignmentRequirement::new(
              deployment.id(),
              task_binding.id(),
              role_binding.id(),
              provider,
              backend.backend_id(),
            ),
          )
          let assignments = catalog
            .runner_assignments()
            .filter(assignment => {
              revision_pin_equals(assignment.revision_pin(), revision_pin) &&
              assignment.preset_id() == preset.id() &&
              assignment.deployment_id() == deployment.id() &&
              assignment.task_binding_id() == task_binding.id() &&
              assignment.protocol_role_binding_id() == role_binding.id() &&
              assignment.backend_id() == backend.backend_id()
            })
          if assignments.is_empty() {
            push_rejection(
              rejections,
              MissingRunnerAssignment,
              role_binding.id(),
              "no exact pre-run runner assignment satisfies this role",
            )
          } else if assignments.length() > 1 {
            push_rejection(
              rejections,
              AmbiguousRunnerAssignment,
              role_binding.id(),
              "multiple exact pre-run runner assignments satisfy this role",
            )
          } else {
            let assignment = assignments[0]
            let runners = catalog
              .runners()
              .filter(runner => runner.runner_id() == assignment.runner_id())
            if runners.length() != 1 ||
              !runners[0].supports(
                provider,
                backend.backend_id(),
                preset.mode(),
                preset.target(),
              ) {
              push_rejection(
                rejections,
                RunnerRegistrationRejected,
                role_binding.id(),
                "assigned runner registration cannot satisfy provider/backend/mode/target",
              )
            } else {
              resolved.push(
                ResolvedRunnerAssignment::new(
                  deployment.id(),
                  task_binding.id(),
                  role_binding.id(),
                  provider,
                  assignment.runner_id(),
                  backend.backend_id(),
                ),
              )
            }
          }
        }
      }
      None => ()
    }
  }
}

///|
fn reject_unconsumed_runner_assignments(
  revision_pin : @document.ProjectRevisionPin,
  preset : @model.RunPreset,
  catalog : ProjectCompilationCatalog,
  resolved : ArrayView[ResolvedRunnerAssignment],
  rejections : Array[ProjectRejection],
) -> Unit {
  for assignment in catalog.runner_assignments() {
    if revision_pin_equals(assignment.revision_pin(), revision_pin) &&
      assignment.preset_id() == preset.id() {
      let consumed = resolved.any(item => {
        item.deployment_id() == assignment.deployment_id() &&
        item.task_binding_id() == assignment.task_binding_id() &&
        item.protocol_role_binding_id() == assignment.protocol_role_binding_id() &&
        item.runner_id() == assignment.runner_id() &&
        item.backend_id() == assignment.backend_id()
      })
      if !consumed {
        push_rejection(
          rejections,
          UnconsumedRunnerAssignment,
          assignment.protocol_role_binding_id(),
          "selected runner assignment was not consumed by the compiled project",
        )
      }
    }
  }
}

///|
fn revision_pin_equals(
  left : @document.ProjectRevisionPin,
  right : @document.ProjectRevisionPin,
) -> Bool {
  left.project_id() == right.project_id() &&
  left.revision().value() == right.revision().value() &&
  left.document_digest().to_hex() == right.document_digest().to_hex()
}

///|
fn has_run_resolution_rejection(
  rejections : ArrayView[ProjectRejection],
) -> Bool {
  rejections.any(rejection => {
    match rejection.code() {
      MissingBackend
      | AmbiguousBackend
      | LinkRequirementRejected
      | RunBudgetRejected
      | EvidenceLevelRejected
      | MissingRunnerAssignment
      | AmbiguousRunnerAssignment
      | RunnerRegistrationRejected
      | UnconsumedRunnerAssignment => true
      _ => false
    }
  })
}

///|
fn run_profile_plan_digest(
  revision_pin : @document.ProjectRevisionPin,
  composition_pin : BackendCompositionPin,
  preset : @model.RunPreset,
  backend_id : @model.BackendId,
  deployments : ArrayView[String],
  tasks : ArrayView[String],
) -> @isocontent.ContentDigest[RunProfilePlanContentDomain] {
  let builder = StringBuilder::new()
  write_inspection_field(builder, revision_pin.project_id().value())
  write_inspection_field(builder, revision_pin.revision().value().to_string())
  write_inspection_field(builder, revision_pin.document_digest().to_hex())
  write_inspection_field(builder, composition_pin.generation().to_string())
  write_inspection_field(builder, composition_pin.digest_hex())
  write_inspection_field(builder, preset.id())
  write_inspection_field(builder, preset.mode().label())
  write_inspection_field(builder, preset.target().label())
  write_inspection_field(builder, backend_id.value())
  for deployment in deployments {
    write_inspection_field(
      builder,
      inspection_record("deployment", [deployment]),
    )
  }
  for task in tasks {
    write_inspection_field(builder, inspection_record("task", [task]))
  }
  write_budget_fields(builder, preset.budget())
  write_inspection_field(builder, preset.required_evidence().label())
  inspection_content(RunProfilePlanContent, builder.to_string()).digest()
}

///|
fn project_inspection_digest(
  revision_pin : @document.ProjectRevisionPin,
  composition_pin : BackendCompositionPin,
  selected_preset_id : String,
  dependencies : ArrayView[ResolvedDependency],
  links : ArrayView[ResolvedLinkPlan],
  runner_requirements : ArrayView[RunnerAssignmentRequirement],
  runner_assignments : ArrayView[ResolvedRunnerAssignment],
  plan : RunProfilePlan?,
  rejections : ArrayView[ProjectRejection],
) -> @isocontent.ContentDigest[ProjectInspectionContentDomain] {
  let builder = StringBuilder::new()
  write_inspection_field(builder, revision_pin.project_id().value())
  write_inspection_field(builder, revision_pin.revision().value().to_string())
  write_inspection_field(builder, revision_pin.document_digest().to_hex())
  write_inspection_field(builder, composition_pin.generation().to_string())
  write_inspection_field(builder, composition_pin.digest_hex())
  write_inspection_field(builder, selected_preset_id)
  for dependency in dependencies {
    write_inspection_field(builder, resolved_dependency_canonical(dependency))
  }
  for link in links {
    write_inspection_field(builder, resolved_link_canonical(link))
  }
  for requirement in runner_requirements {
    write_inspection_field(builder, runner_requirement_canonical(requirement))
  }
  for assignment in runner_assignments {
    write_inspection_field(
      builder,
      resolved_runner_assignment_canonical(assignment),
    )
  }
  match plan {
    Some(value) =>
      write_inspection_field(
        builder,
        inspection_record("plan", [value.digest_hex()]),
      )
    None => write_inspection_field(builder, inspection_record("plan", ["none"]))
  }
  for rejection in rejections {
    write_inspection_field(builder, rejection_canonical(rejection))
  }
  inspection_content(ProjectInspectionContent, builder.to_string()).digest()
}

///|
fn resolved_dependency_canonical(value : ResolvedDependency) -> String {
  let fields = [value.kind().label(), value.requirement_id()]
  match value.identity() {
    ObjectContractIdentity(identity)
    | ProtocolIdentity(identity)
    | ProfileIdentity(identity) => fields.push(identity)
    ProviderManifestIdentity(provider_id, manifest_id) => {
      fields.push(provider_id.value())
      fields.push(manifest_id.value())
    }
  }
  fields.push(value.revision().to_string())
  fields.push(value.digest())
  inspection_record("dependency", fields)
}

///|
fn resolved_link_canonical(value : ResolvedLinkPlan) -> String {
  inspection_record("link", [
    value.deployment_id(),
    value.task_binding_id(),
    value.link_requirement_id(),
    value.backend_id().value(),
  ])
}

///|
fn runner_requirement_canonical(value : RunnerAssignmentRequirement) -> String {
  inspection_record("runner-requirement", [
    value.deployment_id(),
    value.task_binding_id(),
    value.protocol_role_binding_id(),
    value.provider_id().value(),
    value.backend_id().value(),
  ])
}

///|
fn resolved_runner_assignment_canonical(
  value : ResolvedRunnerAssignment,
) -> String {
  inspection_record("runner-assignment", [
    value.deployment_id(),
    value.task_binding_id(),
    value.protocol_role_binding_id(),
    value.provider_id().value(),
    value.runner_id().value(),
    value.backend_id().value(),
  ])
}

///|
fn rejection_canonical(value : ProjectRejection) -> String {
  inspection_record("rejection", [
    value.code().label(),
    value.subject(),
    value.message(),
  ])
}

///|
fn inspection_record(kind : String, fields : ArrayView[String]) -> String {
  let builder = StringBuilder::new()
  write_inspection_field(builder, kind)
  write_inspection_field(builder, fields.length().to_string())
  for field in fields {
    write_inspection_field(builder, field)
  }
  builder.to_string()
}

///|
fn[D : @isocontent.ContentDomain] inspection_content(
  domain : D,
  text : String,
) -> @isocontent.CanonicalBytes[D] {
  try! @isocontent.CanonicalBytes::new(
    domain,
    schema_version=1,
    @utf8.encode(text),
  )
}

///|
fn write_budget_fields(
  builder : StringBuilder,
  budget : @model.RunBudget,
) -> Unit {
  write_inspection_field(builder, budget.max_trace_events().to_string())
  write_inspection_field(builder, budget.max_frames().to_string())
  write_inspection_field(builder, budget.max_frame_octets().to_string())
  write_inspection_field(builder, budget.max_duration_ns().to_string())
}

///|
fn write_inspection_field(builder : StringBuilder, value : String) -> Unit {
  builder.write_string(value.length().to_string())
  builder.write_char(':')
  builder.write_string(value)
  builder.write_char(';')
}

///|
fn push_rejection(
  values : Array[ProjectRejection],
  code : ProjectRejectionCode,
  subject : String,
  message : String,
) -> Unit {
  values.push(ProjectRejection::new(code, subject, message))
}

///|
fn sort_resolved_dependencies(values : Array[ResolvedDependency]) -> Unit {
  values.sort_by((left, right) => {
    compare_inspection_text(
      resolved_dependency_canonical(left),
      resolved_dependency_canonical(right),
    )
  })
}

///|
fn sort_resolved_links(values : Array[ResolvedLinkPlan]) -> Unit {
  values.sort_by((left, right) => {
    compare_inspection_text(
      resolved_link_canonical(left),
      resolved_link_canonical(right),
    )
  })
}

///|
fn sort_runner_requirements(
  values : Array[RunnerAssignmentRequirement],
) -> Unit {
  values.sort_by((left, right) => {
    compare_inspection_text(
      runner_requirement_canonical(left),
      runner_requirement_canonical(right),
    )
  })
}

///|
fn sort_runner_assignments(values : Array[ResolvedRunnerAssignment]) -> Unit {
  values.sort_by((left, right) => {
    compare_inspection_text(
      resolved_runner_assignment_canonical(left),
      resolved_runner_assignment_canonical(right),
    )
  })
}

///|
fn sort_rejections(values : Array[ProjectRejection]) -> Unit {
  values.sort_by((left, right) => {
    compare_inspection_text(
      rejection_canonical(left),
      rejection_canonical(right),
    )
  })
}

///|
fn sorted_inspection_strings(values : Array[String]) -> Array[String] {
  let copy = values.copy()
  copy.sort_by(compare_inspection_text)
  copy
}

///|
fn compare_inspection_text(left : String, right : String) -> Int {
  if left < right {
    1
  } else if left > right {
    -1
  } else {
    0
  }
}
