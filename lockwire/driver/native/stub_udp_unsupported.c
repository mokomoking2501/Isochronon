/* Copyright (c) 2026 Lockwire contributors */
#include "stub_common.h"

#if !defined(_WIN32) && !defined(__linux__) && !defined(__APPLE__) &&          \
    !defined(__FreeBSD__)

#define LOCKWIRE_UDP_UNSUPPORTED_ERROR (-20)

static void udp_unsupported_error(void)
{
  lockwire_native_set_error(LOCKWIRE_UDP_UNSUPPORTED_ERROR,
                            "udp sockets unavailable on this platform");
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_open(moonbit_bytes_t bind_ip, int32_t bind_port)
{
  (void)bind_ip;
  (void)bind_port;
  udp_unsupported_error();
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_bound_port(int32_t fd)
{
  (void)fd;
  udp_unsupported_error();
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_sendto(int32_t fd, moonbit_bytes_t ip,
                                   int32_t port, moonbit_bytes_t data)
{
  (void)fd;
  (void)ip;
  (void)port;
  (void)data;
  udp_unsupported_error();
  return -1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_udp_receive(int32_t fd, int32_t timeout_ms)
{
  (void)fd;
  (void)timeout_ms;
  udp_unsupported_error();
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_close(int32_t fd)
{
  (void)fd;
  udp_unsupported_error();
  return -1;
}

#endif
