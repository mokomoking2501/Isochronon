///|
/// Simulation package for M1-CORE-P2P.

///|
pub fn package_id() -> String {
  "lockwire/sim"
}

///|
pub(all) struct BenchmarkSample {
  events_per_run : Int
  nominal_events_per_second : Int
  copies_per_frame : Int
} derive(Eq, Debug)

///|
pub(all) struct SimRun {
  seed : Int
  events : Array[@core.RxEvent]
  digest : @core.SimDigest
  benchmark : BenchmarkSample
} derive(Eq, Debug)

///|
pub(all) struct P2pLink {
  a : @core.EndpointId
  b : @core.EndpointId
  delay : @core.Duration
} derive(Eq, Debug)

///|
pub fn P2pLink::new(
  a~ : @core.EndpointId,
  b~ : @core.EndpointId,
  delay~ : @core.Duration,
) -> P2pLink {
  { a, b, delay }
}

///|
fn P2pLink::deliver_bound(
  self : P2pLink,
  ev : @core.TxEvent,
) -> Array[@core.RxEvent] {
  let rx : @core.RxEvent = {
    id: ev.id + 1000,
    parent_id: ev.id,
    vtime: ev.vtime.add(self.delay),
    channel_id: ev.channel_id,
    seq: ev.seq,
    source: ev.source,
    target: ev.target,
    frame: ev.frame.sending().sent().receiving().received(),
  }
  [rx]
}

///|
pub impl @core.Medium for P2pLink with fn submit(self, ev) {
  if (ev.source == self.a && ev.target == self.b) ||
    (ev.source == self.b && ev.target == self.a) {
    self.deliver_bound(ev)
  } else {
    raise @core.TransportError::UnboundEndpoint(ev.target)
  }
}

///|
pub impl @core.Medium for P2pLink with fn lookahead(self) {
  self.delay
}

///|
pub impl @core.PointToPointMedium for P2pLink with fn bind(_self, _a, _b) {
  ()
}

///|
pub fn run_p2p_demo(seed~ : Int) -> SimRun {
  let left = @core.EndpointId(1)
  let right = @core.EndpointId(2)
  let link = P2pLink::new(a=left, b=right, delay=@core.Duration::from_ns(5L))
  let frame_a = @core.Frame::acquire(id=1).filled(payload=b"a")
  let frame_b = @core.Frame::acquire(id=2).filled(payload=b"b")
  let first = @core.TxEvent::make(
    id=1,
    vtime=@core.VTime::from_ns(0L),
    channel_id=@core.ChannelId(1),
    seq=1,
    source=left,
    target=right,
    frame=frame_a,
  )
  let second = @core.TxEvent::make(
    id=2,
    vtime=@core.VTime::from_ns(0L),
    channel_id=@core.ChannelId(2),
    seq=1,
    source=right,
    target=left,
    frame=frame_b,
  )
  let ordered = if seed % 2 == 0 { [first, second] } else { [second, first] }
  let mut digest = @core.SimDigest::empty(seed~).step_rng()
  let events : Array[@core.RxEvent] = []
  for tx in ordered {
    let rx_events = link.deliver_bound(tx)
    for rx in rx_events {
      events.push(rx)
      digest = digest
        .mix(rx.id)
        .mix(rx.parent_id)
        .mix(rx.channel_id.value())
        .mix(rx.seq)
    }
  }
  {
    seed,
    events,
    digest,
    benchmark: {
      events_per_run: events.length(),
      nominal_events_per_second: events.length(),
      copies_per_frame: 0,
    },
  }
}

///|
pub fn same_seed_digest_stable(seed~ : Int) -> Bool {
  run_p2p_demo(seed~).digest == run_p2p_demo(seed~).digest
}
