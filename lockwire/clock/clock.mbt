///|
/// Clock package for P0-CLOCK-KERNEL.

///|
pub fn package_id() -> String {
  "lockwire/clock"
}

///|
pub(all) suberror ClockError {
  ClockDomainMismatch(String)
} derive(Eq, Debug)

///|
pub(all) enum DomainId {
  DomainId(String)
} derive(Eq, Debug)

///|
pub fn DomainId::new(name~ : String) -> DomainId {
  DomainId(name)
}

///|
pub fn DomainId::name(self : DomainId) -> String {
  match self {
    DomainId(name) => name
  }
}

///|
pub(all) enum SimTruth {
  SimTruth
} derive(Eq, Debug)

///|
pub(all) enum DcDomain {
  DcDomain
} derive(Eq, Debug)

///|
pub(all) enum WallDomain {
  WallDomain
} derive(Eq, Debug)

///|
pub struct Instant[D] {
  priv domain : DomainId
  priv ns : Int64
  priv phantom : D?
}

///|
pub fn[D] Instant::new(domain~ : DomainId, ns~ : Int64) -> Instant[D] {
  { domain, ns, phantom: None }
}

///|
pub fn[D] Instant::domain(self : Instant[D]) -> DomainId {
  ignore(self.phantom)
  self.domain
}

///|
pub fn[D] Instant::ns(self : Instant[D]) -> Int64 {
  self.ns
}

///|
pub fn[D] Instant::add(self : Instant[D], delta : @core.Duration) -> Instant[D] {
  Instant::new(domain=self.domain, ns=self.ns + delta.ns())
}

///|
pub fn[D] Instant::duration_since(
  self : Instant[D],
  earlier : Instant[D],
) -> @core.Duration {
  @core.Duration::from_ns(self.ns - earlier.ns)
}

///|
pub fn[D] Instant::equals(self : Instant[D], other : Instant[D]) -> Bool {
  self.domain == other.domain && self.ns == other.ns
}

///|
pub type SimInstant = Instant[SimTruth]

///|
pub(all) struct DomainInstant {
  domain : DomainId
  ns : Int64
} derive(Eq, Debug)

///|
pub fn DomainInstant::new(domain~ : DomainId, ns~ : Int64) -> DomainInstant {
  { domain, ns }
}

///|
pub fn[D] DomainInstant::from_typed(instant : Instant[D]) -> DomainInstant {
  { domain: instant.domain(), ns: instant.ns() }
}

///|
pub fn DomainInstant::domain(self : DomainInstant) -> DomainId {
  self.domain
}

///|
pub fn DomainInstant::ns(self : DomainInstant) -> Int64 {
  self.ns
}

///|
pub fn DomainInstant::add(
  self : DomainInstant,
  delta : @core.Duration,
) -> DomainInstant {
  { domain: self.domain, ns: self.ns + delta.ns() }
}

///|
pub(all) struct Uncertain[T] {
  value : T
  bound : @core.Duration
}

///|
pub struct ClockRelation[A, B] {
  priv source_domain : DomainId
  priv target_domain : DomainId
  priv offset : @core.Duration
  priv rate_ppb : Int64
  priv bound : @core.Duration
  priv asof : Instant[A]
  priv target_phantom : B?
}

///|
pub fn[A, B] ClockRelation::new(
  source_domain~ : DomainId,
  target_domain~ : DomainId,
  offset~ : @core.Duration,
  rate_ppb~ : Int64,
  bound~ : @core.Duration,
  asof~ : Instant[A],
) -> ClockRelation[A, B] raise ClockError {
  if asof.domain() != source_domain {
    raise ClockDomainMismatch(
      "relation as-of instant differs from source domain",
    )
  }
  {
    source_domain,
    target_domain,
    offset,
    rate_ppb,
    bound,
    asof,
    target_phantom: None,
  }
}

///|
pub fn[A, B] ClockRelation::source_domain(
  self : ClockRelation[A, B],
) -> DomainId {
  self.source_domain
}

///|
pub fn[A, B] ClockRelation::target_domain(
  self : ClockRelation[A, B],
) -> DomainId {
  ignore(self.target_phantom)
  self.target_domain
}

///|
pub fn[A, B] ClockRelation::bound(self : ClockRelation[A, B]) -> @core.Duration {
  self.bound
}

///|
pub fn[A, B] ClockRelation::convert(
  self : ClockRelation[A, B],
  instant : Instant[A],
) -> Uncertain[Instant[B]] raise ClockError {
  if instant.domain() != self.source_domain {
    raise ClockDomainMismatch("converted instant differs from source domain")
  }
  ignore(self.target_phantom)
  let elapsed = instant.duration_since(self.asof).ns()
  let drift = elapsed * self.rate_ppb / 1_000_000_000L
  let converted : Instant[B] = Instant::new(
    domain=self.target_domain,
    ns=instant.ns() + self.offset.ns() + drift,
  )
  { value: converted, bound: self.bound }
}

///|
pub(all) struct CrossStamp[A, B] {
  source : Instant[A]
  target : Instant[B]
  bound : @core.Duration
}

///|
pub(all) struct DomainCrossStamp {
  source : DomainInstant
  target : DomainInstant
  bound : @core.Duration
} derive(Eq, Debug)

///|
pub(open) trait MonotonicClock {
  fn now(Self) -> DomainInstant
  fn domain(Self) -> DomainId
  fn resolution(Self) -> @core.Duration
}

///|
pub(open) trait TimerDriver {
  fn sleep_until(Self, DomainInstant) -> Unit
}

///|
pub(open) trait CrossStamper {
  fn cross_stamp(Self) -> DomainCrossStamp
}

///|
pub fn ghost_domain_status() -> String {
  "instant-ghost-domain-supported; trait-domainid-fallback"
}
