# isoconformance

`mokomoking2501/isoconformance` is a pure checker. Provider adapters normalize
wire observations into typed object, interaction and timeout-action facts. The
checker binds those facts to exact Lockwire `RunTrace` provenance and returns a
typed `Pass`, `Fail`, or `Incomplete` verdict. A message fact must have an exact
object fact for the same event, contract and producer role. Timeout actions are
matched to temporal violations by trigger event and contract. One trace event
may prove multiple distinct object facts; duplicate object, interaction or
timeout-action facts fail closed.

It never executes a provider, opens a link, injects a fault, or infers semantics
from `RunEvent.detail` or payload bytes.
