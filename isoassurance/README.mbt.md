# mokomoking2501/isoassurance

Pure, protocol-neutral scoped assurance contracts for Isochronon.

The module owns canonical policy, assessment, Ed25519-v1 claim verification,
signed revocation/supersession, deterministic grants, and
VerificationRun/ProductionRun assurance admission. It does not own protocols,
capture, filesystems, projects, NICs, tool processes, signing keys, or private
key storage.

An accepted disposition can revoke or supersede only a claim owned by the same
verifier identity. Supersession names one exact, newer replacement claim; it
cannot silently select an unrelated later claim.

`AssuranceGrant` answers whether a ProductionRun satisfies one exact policy.
It never authorizes external effects; the separate application-level
`RunPermit` does that.

Policy schema v2 separates runnable-independent claim requirements
(`operation + environment + verifier`) from the exact admission operation and
environment. Grant derivation composes every requirement with the requested
runnable digest, rejects claims for another runnable, and rejects unconsumed
claim or disposition input. This avoids a policy-digest/runnable-digest cycle
while keeping each signed claim bound to one exact scope.
