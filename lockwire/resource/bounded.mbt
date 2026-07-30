///|
pub fn package_id() -> String {
  "lockwire/resource"
}

///|
pub(all) suberror ResourceError {
  InvalidResource(String)
  InvalidLease(String)
} derive(Eq, Debug)

///|
pub(all) enum ResourceDecision[T] {
  ResourceGranted(T)
  ResourceWaiting(String)
  ResourceRejected(String)
}

///|
pub struct CapacityLease {
  priv owner : Array[Unit]
  priv pool_id : String
  priv lease_id : Int64
  priv amount : Int
}

///|
pub fn CapacityLease::lease_id(self : CapacityLease) -> Int64 {
  self.lease_id
}

///|
pub fn CapacityLease::amount(self : CapacityLease) -> Int {
  self.amount
}

///|
struct CapacityLeaseRecord {
  id : Int64
  amount : Int
  mut released : Bool
}

///|
pub struct CapacityPool {
  priv id : String
  priv owner : Array[Unit]
  priv capacity : Int
  priv mut used : Int
  priv mut next_lease_id : Int64
  priv leases : Array[CapacityLeaseRecord]
}

///|
pub fn CapacityPool::new(
  id~ : String,
  capacity~ : Int,
) -> CapacityPool raise ResourceError {
  if id == "" || capacity <= 0 {
    raise InvalidResource(
      "capacity pool requires identity and positive capacity",
    )
  }
  { id, owner: [], capacity, used: 0, next_lease_id: 1L, leases: [] }
}

///|
pub fn CapacityPool::available(self : CapacityPool) -> Int {
  self.capacity - self.used
}

///|
pub fn CapacityPool::request(
  self : CapacityPool,
  amount : Int,
) -> ResourceDecision[CapacityLease] {
  if amount <= 0 || amount > self.capacity {
    return ResourceRejected("amount is outside pool capacity")
  }
  if amount > self.available() {
    return ResourceWaiting("capacity unavailable")
  }
  let lease_id = self.next_lease_id
  self.next_lease_id += 1L
  self.used += amount
  self.leases.push({ id: lease_id, amount, released: false })
  ResourceGranted({ owner: self.owner, pool_id: self.id, lease_id, amount })
}

///|
pub fn CapacityPool::release(
  self : CapacityPool,
  lease : CapacityLease,
) -> Unit raise ResourceError {
  if !physical_equal(lease.owner, self.owner) || lease.pool_id != self.id {
    raise InvalidLease("capacity lease belongs to another pool")
  }
  for index, record in self.leases {
    if record.id == lease.lease_id {
      if record.released {
        raise InvalidLease("capacity lease already released")
      }
      self.leases[index].released = true
      self.used -= record.amount
      return
    }
  }
  raise InvalidLease("unknown capacity lease")
}

///|
pub(all) enum TokenDecision {
  TokensConsumed
  TokensWaitingUntil(Int64)
  TokensRejected(String)
} derive(Eq, Debug)

///|
pub struct TokenBucket {
  priv capacity : Int
  priv refill_tokens : Int
  priv refill_period_ns : Int64
  priv mut available : Int
  priv mut last_refill_ns : Int64
}

///|
pub fn TokenBucket::new(
  capacity~ : Int,
  refill_tokens~ : Int,
  refill_period_ns~ : Int64,
  started_at_ns? : Int64 = 0L,
) -> TokenBucket raise ResourceError {
  if capacity <= 0 || refill_tokens <= 0 || refill_period_ns <= 0L {
    raise InvalidResource("token bucket limits must be positive")
  }
  {
    capacity,
    refill_tokens,
    refill_period_ns,
    available: capacity,
    last_refill_ns: started_at_ns,
  }
}

///|
pub fn TokenBucket::consume(
  self : TokenBucket,
  amount : Int,
  now_ns : Int64,
) -> TokenDecision {
  if amount <= 0 || amount > self.capacity {
    return TokensRejected("amount is outside bucket capacity")
  }
  if now_ns < self.last_refill_ns {
    return TokensRejected("time regression")
  }
  self.refill(now_ns)
  if amount <= self.available {
    self.available -= amount
    TokensConsumed
  } else {
    let missing = amount - self.available
    let periods = (missing + self.refill_tokens - 1) / self.refill_tokens
    TokensWaitingUntil(
      self.last_refill_ns + periods.to_int64() * self.refill_period_ns,
    )
  }
}

///|
fn TokenBucket::refill(self : TokenBucket, now_ns : Int64) -> Unit {
  let periods = (now_ns - self.last_refill_ns) / self.refill_period_ns
  if periods <= 0L {
    return
  }
  let added = periods * self.refill_tokens.to_int64()
  let candidate = self.available.to_int64() + added
  self.available = if candidate > self.capacity.to_int64() {
    self.capacity
  } else {
    candidate.to_int()
  }
  self.last_refill_ns += periods * self.refill_period_ns
}

///|
pub(all) enum QueuePushResult {
  Enqueued
  QueueLost
} derive(Eq, Debug)

///|
pub struct BoundedQueue[T] {
  priv capacity : Int
  priv items : Array[T]
  priv mut loss_count : Int
}

///|
pub fn[T] BoundedQueue::new(
  capacity : Int,
) -> BoundedQueue[T] raise ResourceError {
  if capacity <= 0 {
    raise InvalidResource("bounded queue capacity must be positive")
  }
  { capacity, items: [], loss_count: 0 }
}

///|
pub fn[T] BoundedQueue::push(
  self : BoundedQueue[T],
  item : T,
) -> QueuePushResult {
  if self.items.length() >= self.capacity {
    self.loss_count += 1
    QueueLost
  } else {
    self.items.push(item)
    Enqueued
  }
}

///|
pub fn[T] BoundedQueue::pop(self : BoundedQueue[T]) -> T? {
  if self.items.is_empty() {
    None
  } else {
    Some(self.items.remove(0))
  }
}

///|
pub fn[T] BoundedQueue::length(self : BoundedQueue[T]) -> Int {
  self.items.length()
}

///|
pub fn[T] BoundedQueue::loss_count(self : BoundedQueue[T]) -> Int {
  self.loss_count
}
