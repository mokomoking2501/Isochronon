/* Copyright (c) 2026 Lockwire contributors */
#include "stub_udp_windows.h"

#if defined(_WIN32)

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_open(moonbit_bytes_t bind_ip, int32_t bind_port)
{
  lockwire_udp_socket_t s;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (Moonbit_array_length(bind_ip) < 4 || bind_port < 0 ||
      bind_port > 65535)
  {
    lockwire_native_set_error(-21, "invalid udp bind address");
    return -1;
  }
  if (!lockwire_native_udp_windows_ensure())
  {
    lockwire_native_set_error(-20, "winsock unavailable");
    return -1;
  }
  s = lockwire_udp_windows_socket(LOCKWIRE_UDP_AF_INET,
                                  LOCKWIRE_UDP_SOCK_DGRAM, 0);
  if (s == LOCKWIRE_UDP_INVALID_SOCKET)
  {
    lockwire_native_set_error(-22, "udp socket failed");
    return -1;
  }
  {
    int on = 1;
    lockwire_udp_windows_setsockopt(
        s, LOCKWIRE_UDP_SOL_SOCKET, LOCKWIRE_UDP_SO_BROADCAST,
        (const char *)&on, (int)sizeof(on));
  }
  {
    struct lockwire_udp_sockaddr_in addr;
    lockwire_native_udp_windows_fill_sockaddr(
        &addr, (const uint8_t *)bind_ip, bind_port);
    if (lockwire_udp_windows_bind(s, &addr, (int)sizeof(addr)) != 0)
    {
      lockwire_udp_windows_closesocket(s);
      lockwire_native_set_error(-23, "udp bind failed");
      return -1;
    }
  }
  {
    int fd = lockwire_native_udp_windows_handle_alloc(s);
    if (fd < 0)
    {
      lockwire_udp_windows_closesocket(s);
      lockwire_native_set_error(-24, "udp handle table full");
      return -1;
    }
    return fd;
  }
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_bound_port(int32_t fd)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  lockwire_udp_socket_t s = lockwire_native_udp_windows_handle_get(fd);
  struct lockwire_udp_sockaddr_in addr;
  int len = (int)sizeof(addr);
  if (s == LOCKWIRE_UDP_INVALID_SOCKET)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  if (lockwire_udp_windows_getsockname(s, &addr, &len) != 0)
  {
    lockwire_native_set_error(-28, "udp getsockname failed");
    return -1;
  }
  return (int32_t)lockwire_native_u16_from_network(addr.sin_port);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_close(int32_t fd)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  lockwire_udp_socket_t s = lockwire_native_udp_windows_handle_get(fd);
  if (s == LOCKWIRE_UDP_INVALID_SOCKET)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  lockwire_udp_windows_closesocket(s);
  lockwire_native_udp_windows_handle_release(fd);
  return 0;
}

#endif
