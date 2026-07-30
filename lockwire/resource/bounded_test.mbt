///|
test "CapacityPool waits and rejects instead of clamping" {
  let pool = @resource.CapacityPool::new(id="dma", capacity=2)
  guard pool.request(2) is @resource.ResourceGranted(lease) else {
    fail("expected granted capacity")
  }
  assert_eq(pool.available(), 0)
  assert_true(pool.request(1) is @resource.ResourceWaiting(_))
  assert_true(pool.request(3) is @resource.ResourceRejected(_))
  pool.release(lease)
  assert_eq(pool.available(), 2)
}

///|
test "CapacityPool rejects a same-id foreign lease" {
  let left = @resource.CapacityPool::new(id="dma", capacity=2)
  let right = @resource.CapacityPool::new(id="dma", capacity=2)
  guard left.request(1) is @resource.ResourceGranted(lease) else {
    fail("expected granted capacity")
  }
  try right.release(lease) catch {
    @resource.InvalidLease(_) => ()
    _ => fail("unexpected foreign capacity lease error")
  } noraise {
    _ => fail("expected foreign capacity lease rejection")
  }
  left.release(lease)
}

///|
test "TokenBucket and BoundedQueue expose wait and loss" {
  let bucket = @resource.TokenBucket::new(
    capacity=1,
    refill_tokens=1,
    refill_period_ns=10L,
  )
  assert_eq(bucket.consume(1, 0L), @resource.TokensConsumed)
  assert_eq(bucket.consume(1, 0L), @resource.TokensWaitingUntil(10L))
  assert_eq(bucket.consume(1, 10L), @resource.TokensConsumed)
  let slow = @resource.TokenBucket::new(
    capacity=10,
    refill_tokens=2,
    refill_period_ns=10L,
  )
  assert_eq(slow.consume(10, 0L), @resource.TokensConsumed)
  assert_eq(slow.consume(5, 0L), @resource.TokensWaitingUntil(30L))
  let queue : @resource.BoundedQueue[Int] = @resource.BoundedQueue::new(1)
  assert_eq(queue.push(1), @resource.Enqueued)
  assert_eq(queue.push(2), @resource.QueueLost)
  assert_eq(queue.loss_count(), 1)
}
