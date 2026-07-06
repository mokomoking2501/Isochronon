/*
 * STM32 peripheral link-port C stubs: CAN-FD + UART (RS485).
 *
 * Reference implementation for the cross-compile plan. Gated to STM32 family.
 * These back the optional second/third link backends (CAN-FD bus, RS485 UART)
 * that would extend LiveTransportKind with their own extenum variants in a
 * follow-up. They are compiled by the external arm-none-eabi-gcc build.
 */

#include "stub_embedded.h"

#if defined(STM32F4) || defined(STM32F7) || defined(STM32H7) || defined(STM32H5)

#define LOCKWIRE_STM32_CANFD_MAX_HANDLES 2
#define LOCKWIRE_STM32_UART_MAX_HANDLES 4

struct stm32_canfd_handle
{
  int used;
};

struct stm32_uart_handle
{
  int used;
  uint32_t baud;
};

static struct stm32_canfd_handle g_canfd_handles[LOCKWIRE_STM32_CANFD_MAX_HANDLES];
static struct stm32_uart_handle g_uart_handles[LOCKWIRE_STM32_UART_MAX_HANDLES];

/* --- CAN-FD link port --------------------------------------------------- */

int lockwire_threadx_canfd_link_port_open(const char *interface_name)
{
  (void)interface_name;
  for (int i = 0; i < LOCKWIRE_STM32_CANFD_MAX_HANDLES; ++i)
  {
    if (!g_canfd_handles[i].used)
    {
      g_canfd_handles[i].used = 1;
      /* On hardware: HAL_FDCAN_Start + filter config. */
      return i;
    }
  }
  return LOCKWIRE_EMBEDDED_ERR_NO_INTERFACE;
}

int lockwire_threadx_canfd_link_port_send(int handle, const uint8_t *frame,
                                          int len)
{
  if (handle < 0 || handle >= LOCKWIRE_STM32_CANFD_MAX_HANDLES ||
      !g_canfd_handles[handle].used)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  (void)frame;
  return len;
}

int lockwire_threadx_canfd_link_port_close(int handle)
{
  if (handle < 0 || handle >= LOCKWIRE_STM32_CANFD_MAX_HANDLES)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  g_canfd_handles[handle].used = 0;
  return LOCKWIRE_EMBEDDED_OK;
}

/* --- UART link port (RS485) --------------------------------------------- */

int lockwire_threadx_uart_link_port_open(const char *interface_name,
                                         uint32_t baud)
{
  (void)interface_name;
  for (int i = 0; i < LOCKWIRE_STM32_UART_MAX_HANDLES; ++i)
  {
    if (!g_uart_handles[i].used)
    {
      g_uart_handles[i].used = 1;
      g_uart_handles[i].baud = baud;
      /* On hardware: HAL_UART_Init + RS485 DE/RE GPIO config. */
      return i;
    }
  }
  return LOCKWIRE_EMBEDDED_ERR_NO_INTERFACE;
}

int lockwire_threadx_uart_link_port_send(int handle, const uint8_t *frame,
                                         int len)
{
  if (handle < 0 || handle >= LOCKWIRE_STM32_UART_MAX_HANDLES ||
      !g_uart_handles[handle].used)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  (void)frame;
  return len;
}

int lockwire_threadx_uart_link_port_close(int handle)
{
  if (handle < 0 || handle >= LOCKWIRE_STM32_UART_MAX_HANDLES)
  {
    return LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED;
  }
  g_uart_handles[handle].used = 0;
  return LOCKWIRE_EMBEDDED_OK;
}

#endif /* STM32 family */
