/* Copyright (c) 2026 Lockwire contributors */
#include "stub_udp_windows.h"

#if defined(_WIN32)

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_sendto(int32_t fd, moonbit_bytes_t ip,
                                   int32_t port, moonbit_bytes_t data)
{
  int32_t len;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (Moonbit_array_length(ip) < 4 || port < 0 || port > 65535)
  {
    lockwire_native_set_error(-21, "invalid udp destination address");
    return -1;
  }
  len = (int32_t)Moonbit_array_length(data);
  lockwire_udp_socket_t s = lockwire_native_udp_windows_handle_get(fd);
  struct lockwire_udp_sockaddr_in addr;
  int sent;
  if (s == LOCKWIRE_UDP_INVALID_SOCKET)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  lockwire_native_udp_windows_fill_sockaddr(&addr, (const uint8_t *)ip, port);
  sent = lockwire_udp_windows_sendto(s, (const char *)data, len, 0, &addr,
                                     (int)sizeof(addr));
  if (sent < 0)
  {
    lockwire_native_set_error(-26, "udp send failed");
    return -1;
  }
  return (int32_t)sent;
}

#endif
