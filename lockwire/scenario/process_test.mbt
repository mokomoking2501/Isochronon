///|
test "ScenarioProcess exposes explicit waiting and terminal states" {
  let domain = @clock.DomainId::new(name="sim")
  let process = @scenario.ScenarioProcess::new(name="wait-until-ten", poll_fn=fn(
    now,
  ) {
    if now.ns() < 10L {
      @scenario.ProcessWaiting(
        @scenario.WaitUntil(@clock.DomainInstant::new(domain~, ns=10L)),
      )
    } else {
      @scenario.ProcessReady("done")
    }
  })
  assert_true(
    process.poll(@clock.DomainInstant::new(domain~, ns=0L))
    is @scenario.ProcessWaiting(_),
  )
  assert_eq(
    process.poll(@clock.DomainInstant::new(domain~, ns=10L)),
    @scenario.ProcessReady("done"),
  )
  assert_true(process.is_terminal())
}

///|
test "ScenarioProcess rejects clock-domain changes" {
  let process : @scenario.ScenarioProcess[Unit] = @scenario.ScenarioProcess::new(
    name="domain-bound",
    poll_fn=fn(_now) {
      @scenario.ProcessWaiting(@scenario.WaitForEvent("resume"))
    },
  )
  assert_true(
    process.poll(
      @clock.DomainInstant::new(domain=@clock.DomainId::new(name="sim"), ns=0L),
    )
    is @scenario.ProcessWaiting(_),
  )
  assert_eq(
    process.poll(
      @clock.DomainInstant::new(domain=@clock.DomainId::new(name="wall"), ns=1L),
    ),
    @scenario.ProcessFailed("scenario poll clock domain changed"),
  )
}
