/*
 * ThreadX reactor C stub: IRQ binding + DMA region declaration.
 *
 * Reference implementation for the cross-compile plan. Gated to STM32 family.
 * The real implementation would bind the STM32 NVIC IRQ to a ThreadX
 * tx_interrupt processing thread / semaphore and declare a DMA-safe SRAM
 * region for ETH/CAN descriptor rings.
 */

#include "stub_embedded.h"

#if defined(STM32F4) || defined(STM32F7) || defined(STM32H7) || defined(STM32H5)

#define LOCKWIRE_THREADX_MAX_IRQ_BINDINGS 16

struct threadx_irq_binding
{
  int used;
  int irq_no;
  void (*handler)(void *);
  void *arg;
};

static struct threadx_irq_binding g_irq_bindings[LOCKWIRE_THREADX_MAX_IRQ_BINDINGS];

int lockwire_threadx_irq_bind(int irq_no, void (*handler)(void *), void *arg)
{
  if (handler == 0)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  for (int i = 0; i < LOCKWIRE_THREADX_MAX_IRQ_BINDINGS; ++i)
  {
    if (!g_irq_bindings[i].used)
    {
      g_irq_bindings[i].used = 1;
      g_irq_bindings[i].irq_no = irq_no;
      g_irq_bindings[i].handler = handler;
      g_irq_bindings[i].arg = arg;
      /* On hardware: HAL_NVIC_SetPriority + HAL_NVIC_EnableIRQ. */
      return LOCKWIRE_EMBEDDED_OK;
    }
  }
  return LOCKWIRE_EMBEDDED_ERR_NO_INTERFACE;
}

int lockwire_threadx_dma_region_init(void *base, int bytes)
{
  if (base == 0 || bytes <= 0)
  {
    return LOCKWIRE_EMBEDDED_ERR_DMA;
  }
  /* On hardware: ensure region is in DMA-accessible SRAM (e.g. AXI SRAM on
   * H7), configure MPU for non-cacheable if needed. */
  return LOCKWIRE_EMBEDDED_OK;
}

#endif /* STM32 family */
