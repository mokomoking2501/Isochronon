///|
test "embedded registration requires explicit board facilities" {
  let facilities = @embedded.EmbeddedBackendFacilities::new(construct_fn=fn(
    _generation,
  ) {
    @runtime.BackendDriver::new(
      open_fn=fn() { () },
      delay_fn=fn(_duration) { () },
      submit_fn=fn(_payload) { () },
      poll_fn=fn() { None },
      drain_fn=fn() { () },
      close_fn=fn() { () },
      now_fn=fn() {
        @clock.DomainInstant::new(
          domain=@clock.DomainId::new(name="embedded-test"),
          ns=0L,
        )
      },
    )
  })
  let registration = @embedded.embedded_backend_registration(
    id=@runtime.BackendId::new("embedded.contract"),
    clock_domain=@clock.DomainId::new(name="embedded-test"),
    max_frame_octets=1536,
    facilities~,
  )
  assert_eq(registration.evidence(), @runtime.Compiled)
  assert_true(registration.capabilities().has_live_io())
  assert_eq(registration.capabilities().copy_capability(), @runtime.PoolBacked)
}
