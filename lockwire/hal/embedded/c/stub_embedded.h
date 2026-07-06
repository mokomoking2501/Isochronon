#ifndef LOCKWIRE_EMBEDDED_STUB_H
#define LOCKWIRE_EMBEDDED_STUB_H

/*
 * STM32 / ThreadX embedded backend C stub interface.
 *
 * These symbols back the seven BSP hooks declared by lockwire's
 * ThreadxHalHookCatalog (D59):
 *   - lockwire_threadx_clock_now           (DWT/SysTick highres clock)
 *   - lockwire_threadx_mac_link_port       (STM32 ETH DMA link port)
 *   - lockwire_threadx_frame_pool_region   (SRAM/DMA frame pool)
 *   - lockwire_threadx_irq_bind            (ThreadX IRQ -> reactor binding)
 *   - lockwire_threadx_dma_region           (DMA-safe SRAM region)
 *   - lockwire_threadx_canfd_link_port     (CAN-FD link port)
 *   - lockwire_threadx_uart_link_port      (UART link port)
 *
 * They are consumed by an external arm-none-eabi-gcc / ThreadX build, NOT by
 * the host `moon` build. This package's moon.pkg carries no `native-stub`.
 * Board-level bring-up (real MAC/CAN/UART I/O) is deferred to L2D.
 *
 * The stubs are platform-gated: on host (non-STM32) builds they compile to
 * nothing, so they can be included in the repository as cross-compile
 * reference evidence without polluting the host ABI.
 */

#include <stdint.h>

/* Status codes mirror lockwire_native. */
#define LOCKWIRE_EMBEDDED_OK 1
#define LOCKWIRE_EMBEDDED_ERR_UNSUPPORTED -1
#define LOCKWIRE_EMBEDDED_ERR_NO_INTERFACE -2
#define LOCKWIRE_EMBEDDED_ERR_TIMEOUT -3
#define LOCKWIRE_EMBEDDED_ERR_DMA -4

#if defined(STM32F4) || defined(STM32F7) || defined(STM32H7) || defined(STM32H5)

/* High-resolution monotonic clock in microseconds (DWT cycle counter). */
uint64_t lockwire_threadx_clock_now(void);

/* ETH link port: open/send/receive/close. */
int lockwire_threadx_mac_link_port_open(const char *interface_name,
                                        uint16_t ethertype,
                                        int promiscuous);
int lockwire_threadx_mac_link_port_send(int handle, const uint8_t *frame,
                                        int len);
int lockwire_threadx_mac_link_port_receive(int handle, uint8_t *buf,
                                           int cap, int timeout_ms);
int lockwire_threadx_mac_link_port_close(int handle);
int lockwire_threadx_mac_link_port_local_mac(int handle, uint8_t *mac_out);

/* Frame pool: SRAM/DMA region backing (zero-copy slot staging). */
int lockwire_threadx_frame_pool_region_init(int slot_count, int slot_bytes);
int lockwire_threadx_frame_pool_region_acquire(void);
int lockwire_threadx_frame_pool_region_release(int slot);

/* IRQ binding: route a hardware IRQ to the reactor thread. */
int lockwire_threadx_irq_bind(int irq_no, void (*handler)(void *), void *arg);

/* DMA region: declare a DMA-safe SRAM region for ETH/CAN descriptors. */
int lockwire_threadx_dma_region_init(void *base, int bytes);

/* CAN-FD link port (optional second link backend). */
int lockwire_threadx_canfd_link_port_open(const char *interface_name);
int lockwire_threadx_canfd_link_port_send(int handle, const uint8_t *frame,
                                          int len);
int lockwire_threadx_canfd_link_port_close(int handle);

/* UART link port (optional second link backend, RS485). */
int lockwire_threadx_uart_link_port_open(const char *interface_name,
                                         uint32_t baud);
int lockwire_threadx_uart_link_port_send(int handle, const uint8_t *frame,
                                         int len);
int lockwire_threadx_uart_link_port_close(int handle);

#endif /* STM32 family */

#endif /* LOCKWIRE_EMBEDDED_STUB_H */
