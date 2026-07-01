/* Copyright (c) 2026 Lockwire contributors */
#include "stub_udp_windows.h"

#if defined(_WIN32)

#include <string.h>

static HMODULE g_ws2;
static int g_ws2_init_done;
static lockwire_udp_WSAStartup_t g_WSAStartup;

lockwire_udp_socket_fn_t lockwire_udp_windows_socket;
lockwire_udp_bind_fn_t lockwire_udp_windows_bind;
lockwire_udp_sendto_fn_t lockwire_udp_windows_sendto;
lockwire_udp_recvfrom_fn_t lockwire_udp_windows_recvfrom;
lockwire_udp_setsockopt_fn_t lockwire_udp_windows_setsockopt;
lockwire_udp_getsockname_fn_t lockwire_udp_windows_getsockname;
lockwire_udp_closesocket_fn_t lockwire_udp_windows_closesocket;
lockwire_udp_WSAGetLastError_t lockwire_udp_windows_WSAGetLastError;

static lockwire_udp_socket_t g_udp_sockets[LOCKWIRE_MAX_UDP_HANDLES];
static int g_udp_used[LOCKWIRE_MAX_UDP_HANDLES];

int lockwire_native_udp_windows_ensure(void)
{
  if (g_ws2_init_done)
  {
    return g_ws2 != NULL;
  }
  g_ws2_init_done = 1;
  g_ws2 = LoadLibraryA("ws2_32.dll");
  if (!g_ws2)
  {
    return 0;
  }
  g_WSAStartup =
      (lockwire_udp_WSAStartup_t)GetProcAddress(g_ws2, "WSAStartup");
  lockwire_udp_windows_socket =
      (lockwire_udp_socket_fn_t)GetProcAddress(g_ws2, "socket");
  lockwire_udp_windows_bind =
      (lockwire_udp_bind_fn_t)GetProcAddress(g_ws2, "bind");
  lockwire_udp_windows_sendto =
      (lockwire_udp_sendto_fn_t)GetProcAddress(g_ws2, "sendto");
  lockwire_udp_windows_recvfrom =
      (lockwire_udp_recvfrom_fn_t)GetProcAddress(g_ws2, "recvfrom");
  lockwire_udp_windows_setsockopt =
      (lockwire_udp_setsockopt_fn_t)GetProcAddress(g_ws2, "setsockopt");
  lockwire_udp_windows_getsockname =
      (lockwire_udp_getsockname_fn_t)GetProcAddress(g_ws2, "getsockname");
  lockwire_udp_windows_closesocket =
      (lockwire_udp_closesocket_fn_t)GetProcAddress(g_ws2, "closesocket");
  lockwire_udp_windows_WSAGetLastError =
      (lockwire_udp_WSAGetLastError_t)GetProcAddress(g_ws2, "WSAGetLastError");
  if (!g_WSAStartup || !lockwire_udp_windows_socket ||
      !lockwire_udp_windows_bind || !lockwire_udp_windows_sendto ||
      !lockwire_udp_windows_recvfrom || !lockwire_udp_windows_setsockopt ||
      !lockwire_udp_windows_getsockname || !lockwire_udp_windows_closesocket)
  {
    FreeLibrary(g_ws2);
    g_ws2 = NULL;
    return 0;
  }
  {
    char wsadata[512];
    if (g_WSAStartup(0x0202, wsadata) != 0)
    {
      FreeLibrary(g_ws2);
      g_ws2 = NULL;
      return 0;
    }
  }
  return 1;
}

void lockwire_native_udp_windows_fill_sockaddr(
    struct lockwire_udp_sockaddr_in *addr, const uint8_t *ip4, int32_t port)
{
  memset(addr, 0, sizeof(*addr));
  addr->sin_family = LOCKWIRE_UDP_AF_INET;
  addr->sin_port = lockwire_native_u16_to_network(port);
  memcpy(&addr->sin_addr, ip4, 4);
}

lockwire_udp_socket_t lockwire_native_udp_windows_handle_get(int fd)
{
  if (!lockwire_native_handle_is_valid(g_udp_used, LOCKWIRE_MAX_UDP_HANDLES,
                                       fd))
  {
    return LOCKWIRE_UDP_INVALID_SOCKET;
  }
  return g_udp_sockets[fd];
}

int lockwire_native_udp_windows_handle_alloc(lockwire_udp_socket_t socket_value)
{
  int fd = lockwire_native_handle_alloc(g_udp_used, LOCKWIRE_MAX_UDP_HANDLES);
  if (fd >= 0)
  {
    g_udp_sockets[fd] = socket_value;
  }
  return fd;
}

void lockwire_native_udp_windows_handle_release(int fd)
{
  if (fd >= 0 && fd < LOCKWIRE_MAX_UDP_HANDLES)
  {
    g_udp_used[fd] = 0;
    g_udp_sockets[fd] = 0;
  }
}

#endif
