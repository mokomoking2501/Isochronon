/*
 * STM32 ETH MAC link-port + highres clock + frame-pool C stub.
 *
 * Reference implementation for the cross-compile plan. Gated to STM32 family;
 * on host this compiles to nothing. The real implementation would call into
 * the STM32 HAL ETH driver (DWT for clock, SRAM region for frame pool) and
 * is built by an external arm-none-eabi-gcc / ThreadX toolchain.
 *
 * This file documents three of the seven BSP hooks (mac/clock/frame_pool);
 * the remaining four (irq/dma/canfd/uart) live in stub_threadx_reactor.c and
 * stub_stm32_periph.c.
 */

#include "stub_embedded.h"

#if defined(STM32F4) || defined(STM32F7) || defined(STM32H7) || defined(STM32H5)

/* --- clock (DWT cycle counter) ------------------------------------------ */

static uint64_t g_clock_base = 0;

uint64_t lockwire_threadx_clock_now(void)
{
  /* On hardware: read DWT->CYCCNT, scale to microseconds by the configured
   * SystemCoreClock. Skeleton returns a monotonic microsecond count. */
  return g_clock_base;
}

/* --- ETH MAC link port -------------------------------------------------- */

#define LOCKWIRE_STM32_ETH_MAX_HANDLES 4

struct stm32_eth_handle
{
  int used;
  uint16_t ethertype;
  int promiscuous;
  uint8_t local_mac[6];
};

static struct stm32_eth_handle g_eth_handles[LOCKWIRE_STM32_ETH_MAX_HANDLES];

int lockwire_threadx_mac_link_port_open(const char *interface_name,
                                        uint16_t ethertype,
                                        int promiscuous)
{
  (void)interface_name;
  for (int i = 0; i < LOCKWIRE_STM32_ETH_MAX_HANDLES; ++i)
  {
    if (!g_eth_handles[i].used)
    {
      g_eth_handles[i].used = 1;
      g_eth_handles[i].ethertype = ethertype;
      g_eth_handles[i].promiscuous = promiscuous;
      /* On hardware: HAL_ETH_Start, MACHR0/MACLR0 read. */
      g_eth_handles[i].local_mac[0] = 0x02;
      return i;
    }
  }
  return LOCKWIRE_EMBEDDED_ERR_NO_INTERFACE;
}

int lockwire_threadx_mac_link_port_send(int handle, const uint8_t *frame,
                                        int len)
{
  if (handle < 0 || handle >= LOCKWIRE_STM32_ETH_MAX_HANDLES ||
      !g_eth_handles[handle].used)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  (void)frame;
  /* On hardware: HAL_ETH_TransmitFrame via the TX descriptor ring. */
  return len;
}

int lockwire_threadx_mac_link_port_receive(int handle, uint8_t *buf,
                                           int cap, int timeout_ms)
{
  (void)buf;
  (void)cap;
  (void)timeout_ms;
  if (handle < 0 || handle >= LOCKWIRE_STM32_ETH_MAX_HANDLES ||
      !g_eth_handles[handle].used)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  /* On hardware: poll the RX descriptor ring. Skeleton: no frame. */
  return LOCKWIRE_EMBEDDED_ERR_TIMEOUT;
}

int lockwire_threadx_mac_link_port_close(int handle)
{
  if (handle < 0 || handle >= LOCKWIRE_STM32_ETH_MAX_HANDLES)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  g_eth_handles[handle].used = 0;
  return LOCKWIRE_EMBEDDED_OK;
}

int lockwire_threadx_mac_link_port_local_mac(int handle, uint8_t *mac_out)
{
  if (handle < 0 || handle >= LOCKWIRE_STM32_ETH_MAX_HANDLES ||
      !g_eth_handles[handle].used || mac_out == 0)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  for (int i = 0; i < 6; ++i)
  {
    mac_out[i] = g_eth_handles[handle].local_mac[i];
  }
  return LOCKWIRE_EMBEDDED_OK;
}

/* --- frame pool (SRAM/DMA region) --------------------------------------- */

#define LOCKWIRE_STM32_FRAME_POOL_MAX_SLOTS 32

static int g_pool_slot_used[LOCKWIRE_STM32_FRAME_POOL_MAX_SLOTS];

int lockwire_threadx_frame_pool_region_init(int slot_count, int slot_bytes)
{
  (void)slot_bytes;
  if (slot_count <= 0 ||
      slot_count > LOCKWIRE_STM32_FRAME_POOL_MAX_SLOTS)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  for (int i = 0; i < LOCKWIRE_STM32_FRAME_POOL_MAX_SLOTS; ++i)
  {
    g_pool_slot_used[i] = 0;
  }
  return LOCKWIRE_EMBEDDED_OK;
}

int lockwire_threadx_frame_pool_region_acquire(void)
{
  for (int i = 0; i < LOCKWIRE_STM32_FRAME_POOL_MAX_SLOTS; ++i)
  {
    if (!g_pool_slot_used[i])
    {
      g_pool_slot_used[i] = 1;
      return i;
    }
  }
  return LOCKWIRE_EMBEDDED_ERR_NO_INTERFACE;
}

int lockwire_threadx_frame_pool_region_release(int slot)
{
  if (slot < 0 || slot >= LOCKWIRE_STM32_FRAME_POOL_MAX_SLOTS)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  g_pool_slot_used[slot] = 0;
  return LOCKWIRE_EMBEDDED_OK;
}

#endif /* STM32 family */
