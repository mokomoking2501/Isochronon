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
