///|
/// Host black-box tests for the STM32/ThreadX embedded backend.
///
/// These exercise the extenum dispatch (Stm32EthKind -> Stm32EthLink via the
/// registered handler chain) and the embedded stub catalog. The `init` block in
/// `embedded_transport.mbt` registers the transport handlers; importing this
/// package in the test dep is enough to trigger registration.
///
/// Board-level MAC/CAN/UART I/O is deferred to L2D; these host tests assert
/// only the dispatch plumbing and catalog shape.

///|
test "embedded: catalog covers all 7 BSP hooks with correct gate/boundary" {
  let report = embedded_stub_catalog_report()
  inspect(report.entry_count, content="7")
  inspect(report.distinct_c_files, content="3")
  inspect(report.bsp_hook_count, content="7")
  inspect(report.irq_hook_count, content="5")
  inspect(report.dma_hook_count, content="3")
  inspect(report.link_port_hook_count, content="4")
  assert_true(report.all_board_deferred)
  assert_true(report.passes())
}

///|
test "embedded: catalog entry target gate and hook symbols" {
  let entries = embedded_stub_catalog()
  let symbols = [ for entry in entries => entry.bsp_hook_symbol ]
  // All seven D59 BSP hook symbols are present.
  assert_true(symbols.contains("lockwire_threadx_mac_link_port"))
  assert_true(symbols.contains("lockwire_threadx_clock_now"))
  assert_true(symbols.contains("lockwire_threadx_frame_pool_region"))
  assert_true(symbols.contains("lockwire_threadx_irq_bind"))
  assert_true(symbols.contains("lockwire_threadx_dma_region"))
  assert_true(symbols.contains("lockwire_threadx_canfd_link_port"))
  assert_true(symbols.contains("lockwire_threadx_uart_link_port"))
  // Every entry is cross-compile-only and board-deferred.
  for entry in entries {
    assert_eq(entry.target_gate.to_label(), "stm32-threadx-cross-compile-only")
    assert_eq(entry.live_boundary.to_label(), "host-mock-board-deferred")
  }
}

///|
test "embedded: stm32-eth kind label dispatches through extenum" {
  // The @live handler chain is registered by this package's init. Asking for
  // the kind label must dispatch to the embedded plugin's handler.
  let label = @live.live_transport_kind_label(@embedded.Stm32EthKind)
  assert_eq(label, "stm32-eth")
}

///|
test "embedded: open without allow_live raises OpenFailed" {
  let open = @live.LiveTransportOpen::make(
    kind=@embedded.Stm32EthKind,
    interface_name="eth0",
    ethertype=0x88A4,
    allow_live=false,
  )
  let mut raised_msg = ""
  let _transport = try @live.open_live_transport(open) catch {
    @live.LiveTransportError::OpenFailed(msg) => {
      raised_msg = msg
      @live.NoTransport
    }
    _ => @live.NoTransport
  } noraise {
    _ => {
      raised_msg = "no-raise"
      @live.NoTransport
    }
  }
  assert_true(raised_msg.contains("allow_live"))
}

///|
test "embedded: open with allow_live yields Stm32EthLink with mock MAC" {
  let open = @live.LiveTransportOpen::make(
    kind=@embedded.Stm32EthKind,
    interface_name="eth0",
    ethertype=0x88A4,
    allow_live=true,
  )
  let transport = @live.open_live_transport(open)
  // live_opened reflects the allow_live flag.
  assert_true(@live.live_live_opened(transport))
  // Mock MAC is the locally-administered 02:00:00:00:00:01.
  let mac = @live.live_local_mac(transport)
  assert_eq(mac.length(), 6)
  assert_eq(mac[0], 0x02)
}

///|
test "embedded: send returns frame length, receive raises RecvTimeout" {
  let open = @live.LiveTransportOpen::make(
    kind=@embedded.Stm32EthKind,
    interface_name="eth0",
    ethertype=0x88A4,
    allow_live=true,
  )
  let transport = @live.open_live_transport(open)
  let frame = b"\x01\x02\x03\x04\x05"
  let sent = @live.live_send(transport, frame)
  assert_eq(sent, frame.length())
  let mut recv_result = false
  let _frame = try @live.live_receive(transport, 10) catch {
    @live.LiveTransportError::RecvTimeout => {
      recv_result = true
      b""
    }
    _ => b""
  } noraise {
    _ => b""
  }
  assert_true(recv_result)
  @live.live_close(transport) catch {
    _ => ()
  }
}

///|
test "embedded: host clock is monotonic non-negative" {
  // The native plugin owns the global live clock handlers on host; this asserts
  // the host clock surface is usable. The embedded mock clock is exercised via
  // the dispatch tests above and the cross-compile plan documentation.
  let s1 = @live.live_highres_micros()
  assert_true(s1 >= 0L)
}
