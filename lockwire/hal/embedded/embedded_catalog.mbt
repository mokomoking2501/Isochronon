///|
/// Static catalog for the STM32/ThreadX embedded C stubs.
///
/// These C sources live under `c/` and are **reference evidence** for the
/// cross-compile plan — they are not compiled by the host `moon` build (this
/// package carries no `native-stub`). An external arm-none-eabi-gcc / ThreadX
/// build consumes them; board-level bring-up is deferred to L2D. The catalog
/// exists so the stub symbol roster is auditable from MoonBit, mirroring the
/// native package's `native_stub_capability_ledger()` pattern.

///|
/// Target gate for embedded stubs. Host builds compile nothing; the stubs are
/// only meaningful under an STM32/ThreadX cross-compile.
pub(all) enum EmbeddedStubTargetGate {
  StubTargetStm32Threadx
} derive(Eq, Debug)

///|
pub fn EmbeddedStubTargetGate::to_label(
  self : EmbeddedStubTargetGate,
) -> String {
  match self {
    StubTargetStm32Threadx => "stm32-threadx-cross-compile-only"
  }
}

///|
/// Live boundary for embedded stubs. Host-side this is a MoonBit mock; on
/// hardware it touches board MAC/CAN/UART — board I/O evidence is L2D.
pub(all) enum EmbeddedStubLiveBoundary {
  StubHostMockBoardDeferred
} derive(Eq, Debug)

///|
pub fn EmbeddedStubLiveBoundary::to_label(
  self : EmbeddedStubLiveBoundary,
) -> String {
  match self {
    StubHostMockBoardDeferred => "host-mock-board-deferred"
  }
}

///|
pub(all) struct EmbeddedStubLedgerEntry {
  c_file : String
  capability_family : String
  hal_hook_id : String
  bsp_hook_symbol : String
  target_gate : EmbeddedStubTargetGate
  live_boundary : EmbeddedStubLiveBoundary
  requires_bsp : Bool
  requires_irq : Bool
  requires_dma : Bool
  link_port : Bool
} derive(Eq, Debug)

///|
pub fn embedded_stub_catalog() -> Array[EmbeddedStubLedgerEntry] {
  [
    {
      c_file: "c/stub_stm32_eth.c",
      capability_family: "stm32-eth-mac",
      hal_hook_id: "threadx.hook.mac",
      bsp_hook_symbol: "lockwire_threadx_mac_link_port",
      target_gate: StubTargetStm32Threadx,
      live_boundary: StubHostMockBoardDeferred,
      requires_bsp: true,
      requires_irq: true,
      requires_dma: true,
      link_port: true,
    },
    {
      c_file: "c/stub_stm32_eth.c",
      capability_family: "stm32-clock",
      hal_hook_id: "threadx.hook.clock",
      bsp_hook_symbol: "lockwire_threadx_clock_now",
      target_gate: StubTargetStm32Threadx,
      live_boundary: StubHostMockBoardDeferred,
      requires_bsp: true,
      requires_irq: false,
      requires_dma: false,
      link_port: false,
    },
    {
      c_file: "c/stub_stm32_eth.c",
      capability_family: "stm32-frame-pool",
      hal_hook_id: "threadx.hook.frame_pool",
      bsp_hook_symbol: "lockwire_threadx_frame_pool_region",
      target_gate: StubTargetStm32Threadx,
      live_boundary: StubHostMockBoardDeferred,
      requires_bsp: true,
      requires_irq: false,
      requires_dma: true,
      link_port: true,
    },
    {
      c_file: "c/stub_threadx_reactor.c",
      capability_family: "threadx-irq",
      hal_hook_id: "threadx.hook.irq",
      bsp_hook_symbol: "lockwire_threadx_irq_bind",
      target_gate: StubTargetStm32Threadx,
      live_boundary: StubHostMockBoardDeferred,
      requires_bsp: true,
      requires_irq: true,
      requires_dma: false,
      link_port: false,
    },
    {
      c_file: "c/stub_threadx_reactor.c",
      capability_family: "threadx-dma",
      hal_hook_id: "threadx.hook.dma",
      bsp_hook_symbol: "lockwire_threadx_dma_region",
      target_gate: StubTargetStm32Threadx,
      live_boundary: StubHostMockBoardDeferred,
      requires_bsp: true,
      requires_irq: true,
      requires_dma: true,
      link_port: false,
    },
    {
      c_file: "c/stub_stm32_periph.c",
      capability_family: "stm32-canfd",
      hal_hook_id: "threadx.hook.canfd",
      bsp_hook_symbol: "lockwire_threadx_canfd_link_port",
      target_gate: StubTargetStm32Threadx,
      live_boundary: StubHostMockBoardDeferred,
      requires_bsp: true,
      requires_irq: true,
      requires_dma: false,
      link_port: true,
    },
    {
      c_file: "c/stub_stm32_periph.c",
      capability_family: "stm32-uart",
      hal_hook_id: "threadx.hook.uart",
      bsp_hook_symbol: "lockwire_threadx_uart_link_port",
      target_gate: StubTargetStm32Threadx,
      live_boundary: StubHostMockBoardDeferred,
      requires_bsp: true,
      requires_irq: true,
      requires_dma: false,
      link_port: true,
    },
  ]
}

///|
pub(all) struct EmbeddedStubCatalogReport {
  entry_count : Int
  distinct_c_files : Int
  bsp_hook_count : Int
  irq_hook_count : Int
  dma_hook_count : Int
  link_port_hook_count : Int
  all_board_deferred : Bool
} derive(Eq, Debug)

///|
pub fn EmbeddedStubCatalogReport::passes(
  self : EmbeddedStubCatalogReport,
) -> Bool {
  self.entry_count == 7 &&
  self.distinct_c_files == 3 &&
  self.bsp_hook_count == 7 &&
  self.irq_hook_count >= 4 &&
  self.dma_hook_count >= 3 &&
  self.link_port_hook_count >= 4 &&
  self.all_board_deferred
}

///|
pub fn embedded_stub_catalog_report() -> EmbeddedStubCatalogReport {
  let entries = embedded_stub_catalog()
  let c_files : Array[String] = []
  for entry in entries {
    if !c_files.contains(entry.c_file) {
      c_files.push(entry.c_file)
    }
  }
  {
    entry_count: entries.length(),
    distinct_c_files: c_files.length(),
    bsp_hook_count: count_embedded(entries, fn(e) { e.requires_bsp }),
    irq_hook_count: count_embedded(entries, fn(e) { e.requires_irq }),
    dma_hook_count: count_embedded(entries, fn(e) { e.requires_dma }),
    link_port_hook_count: count_embedded(entries, fn(e) { e.link_port }),
    all_board_deferred: entries.all(fn(e) {
      e.live_boundary == StubHostMockBoardDeferred
    }),
  }
}

///|
fn count_embedded(
  entries : ArrayView[EmbeddedStubLedgerEntry],
  predicate : (EmbeddedStubLedgerEntry) -> Bool,
) -> Int {
  let mut count = 0
  for entry in entries {
    if predicate(entry) {
      count += 1
    }
  }
  count
}
