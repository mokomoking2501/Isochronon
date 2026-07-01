/* Copyright (c) 2026 Lockwire contributors */
#include "stub_udp_posix.h"

#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)

#include <sys/socket.h>
#include <unistd.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_open(moonbit_bytes_t bind_ip, int32_t bind_port)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (Moonbit_array_length(bind_ip) < 4 || bind_port < 0 ||
      bind_port > 65535)
  {
    lockwire_native_set_error(-21, "invalid udp bind address");
    return -1;
  }
  int s = socket(AF_INET, SOCK_DGRAM, 0);
  if (s < 0)
  {
    lockwire_native_set_error(-22, "udp socket failed");
    return -1;
  }
  {
    int on = 1;
    setsockopt(s, SOL_SOCKET, SO_BROADCAST, &on, sizeof(on));
  }
  {
    struct sockaddr_in addr;
    lockwire_native_udp_posix_fill_sockaddr(
        &addr, (const uint8_t *)bind_ip, bind_port);
    if (bind(s, (struct sockaddr *)&addr, sizeof(addr)) != 0)
    {
      close(s);
      lockwire_native_set_error(-23, "udp bind failed");
      return -1;
    }
  }
  {
    int fd = lockwire_native_udp_posix_handle_alloc(s);
    if (fd < 0)
    {
      close(s);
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
  int s = lockwire_native_udp_posix_handle_get(fd);
  struct sockaddr_in addr;
  socklen_t len = (socklen_t)sizeof(addr);
  if (s < 0)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  if (getsockname(s, (struct sockaddr *)&addr, &len) != 0)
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
  int s = lockwire_native_udp_posix_handle_get(fd);
  if (s < 0)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  close(s);
  lockwire_native_udp_posix_handle_release(fd);
  return 0;
}

#endif
