///|
test "mvp stage order is stable" {
  let stages = @core.mvp_stages()
  assert_eq(stages.length(), 8)
  assert_eq(@core.mvp_stage_label(stages[0]), "M0 Skeleton")
  assert_eq(@core.mvp_stage_label(stages[7]), "M7 Packaging")
}

///|
test "backend profile labels" {
  let profiles = @core.backend_profiles()
  assert_eq(profiles.length(), 5)
  assert_eq(@core.backend_profile_label(profiles[0]), "sim-native")
  assert_true(profiles[0].is_deterministic())
  assert_false(profiles[3].is_deterministic())
}

///|
test "frame lifecycle follows m1 state path" {
  let frame = @core.Frame::acquire(id=7)
    .filled(payload=b"abc")
    .sending()
    .sent()
    .receiving()
    .received()
    .released()
  assert_true(frame.state is Released)
  assert_eq(frame.payload.length(), 3)
}

///|
test "tx linearization key preserves fifo order" {
  let source = @core.EndpointId(1)
  let target = @core.EndpointId(2)
  let frame = @core.Frame::acquire(id=1).filled(payload=b"x")
  let (channel, seq1) = @core.Channel::new(id=@core.ChannelId(1)).reserve()
  let (_channel, seq2) = channel.reserve()
  let first = @core.TxEvent::make(
    id=1,
    vtime=@core.VTime::from_ns(10L),
    channel_id=@core.ChannelId(1),
    seq=seq1,
    source~,
    target~,
    frame~,
  )
  let second = @core.TxEvent::make(
    id=2,
    parent_id=1,
    vtime=@core.VTime::from_ns(10L),
    channel_id=@core.ChannelId(1),
    seq=seq2,
    source~,
    target~,
    frame~,
  )
  assert_true(@core.tx_event_precedes(first, second))
  assert_false(@core.tx_event_precedes(second, first))
}

///|
test "rx invariant check catches reversed fifo order" {
  let source = @core.EndpointId(1)
  let target = @core.EndpointId(2)
  let frame = @core.Frame::acquire(id=1).filled(payload=b"x")
  let first : @core.RxEvent = {
    id: 2,
    parent_id: 1,
    vtime: @core.VTime::from_ns(11L),
    channel_id: @core.ChannelId(1),
    seq: 1,
    source,
    target,
    frame,
  }
  let second : @core.RxEvent = {
    id: 3,
    parent_id: 2,
    vtime: @core.VTime::from_ns(12L),
    channel_id: @core.ChannelId(1),
    seq: 2,
    source,
    target,
    frame,
  }
  assert_true(@core.check_rx_invariants([first, second]))
  assert_false(@core.check_rx_invariants([second, first]))
}
