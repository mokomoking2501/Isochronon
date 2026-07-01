/* Copyright (c) 2026 Lockwire contributors */
#include "stub_udp_posix.h"

#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)

#include <string.h>

static int g_udp_sockets[LOCKWIRE_MAX_UDP_HANDLES];
static int g_udp_used[LOCKWIRE_MAX_UDP_HANDLES];

void lockwire_native_udp_posix_fill_sockaddr(struct sockaddr_in *addr,
                                             const uint8_t *ip4, int32_t port)
{
  memset(addr, 0, sizeof(*addr));
  addr->sin_family = AF_INET;
  addr->sin_port = lockwire_native_u16_to_network(port);
  memcpy(&addr->sin_addr, ip4, 4);
}

int lockwire_native_udp_posix_handle_get(int fd)
{
  if (!lockwire_native_handle_is_valid(g_udp_used, LOCKWIRE_MAX_UDP_HANDLES,
                                       fd))
  {
    return -1;
  }
  return g_udp_sockets[fd];
}

int lockwire_native_udp_posix_handle_alloc(int socket_value)
{
  int fd = lockwire_native_handle_alloc(g_udp_used, LOCKWIRE_MAX_UDP_HANDLES);
  if (fd >= 0)
  {
    g_udp_sockets[fd] = socket_value;
  }
  return fd;
}

void lockwire_native_udp_posix_handle_release(int fd)
{
  if (fd >= 0 && fd < LOCKWIRE_MAX_UDP_HANDLES)
  {
    g_udp_sockets[fd] = 0;
    g_udp_used[fd] = 0;
  }
}

#endif
