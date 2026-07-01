#include "stub_common.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>
#include <string.h>

#define LOCKWIRE_MAX_UDP_HANDLES 32
#define LOCKWIRE_INVALID_SOCKET (~(lockwire_socket_t)0)
#define LOCKWIRE_AF_INET 2
#define LOCKWIRE_SOCK_DGRAM 2
#define LOCKWIRE_SOL_SOCKET 0xffff
#define LOCKWIRE_SO_RCVTIMEO 0x1006
#define LOCKWIRE_SO_BROADCAST 0x0020
#define LOCKWIRE_WSAETIMEDOUT 10060

typedef uintptr_t lockwire_socket_t;

struct lockwire_sockaddr_in
{
  short sin_family;
  unsigned short sin_port;
  unsigned int sin_addr;
  char sin_zero[8];
};

typedef int(WINAPI *lockwire_WSAStartup_t)(WORD, void *);
typedef lockwire_socket_t(WINAPI *lockwire_socket_fn_t)(int, int, int);
typedef int(WINAPI *lockwire_bind_fn_t)(lockwire_socket_t,
                                        const struct lockwire_sockaddr_in *,
                                        int);
typedef int(WINAPI *lockwire_sendto_fn_t)(lockwire_socket_t, const char *, int,
                                          int,
                                          const struct lockwire_sockaddr_in *,
                                          int);
typedef int(WINAPI *lockwire_recvfrom_fn_t)(lockwire_socket_t, char *, int, int,
                                            struct lockwire_sockaddr_in *,
                                            int *);
typedef int(WINAPI *lockwire_setsockopt_fn_t)(lockwire_socket_t, int, int,
                                              const char *, int);
typedef int(WINAPI *lockwire_getsockname_fn_t)(lockwire_socket_t,
                                               struct lockwire_sockaddr_in *,
                                               int *);
typedef int(WINAPI *lockwire_closesocket_fn_t)(lockwire_socket_t);
typedef int(WINAPI *lockwire_WSAGetLastError_t)(void);

static HMODULE g_ws2;
static int g_ws2_init_done;
static lockwire_WSAStartup_t g_WSAStartup;
static lockwire_socket_fn_t g_socket;
static lockwire_bind_fn_t g_bind;
static lockwire_sendto_fn_t g_sendto;
static lockwire_recvfrom_fn_t g_recvfrom;
static lockwire_setsockopt_fn_t g_setsockopt;
static lockwire_getsockname_fn_t g_getsockname;
static lockwire_closesocket_fn_t g_closesocket;
static lockwire_WSAGetLastError_t g_WSAGetLastError;
static lockwire_socket_t g_udp_sockets[LOCKWIRE_MAX_UDP_HANDLES];
static int g_udp_used[LOCKWIRE_MAX_UDP_HANDLES];

static int ensure_ws2(void)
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
  g_WSAStartup = (lockwire_WSAStartup_t)GetProcAddress(g_ws2, "WSAStartup");
  g_socket = (lockwire_socket_fn_t)GetProcAddress(g_ws2, "socket");
  g_bind = (lockwire_bind_fn_t)GetProcAddress(g_ws2, "bind");
  g_sendto = (lockwire_sendto_fn_t)GetProcAddress(g_ws2, "sendto");
  g_recvfrom = (lockwire_recvfrom_fn_t)GetProcAddress(g_ws2, "recvfrom");
  g_setsockopt = (lockwire_setsockopt_fn_t)GetProcAddress(g_ws2, "setsockopt");
  g_getsockname =
      (lockwire_getsockname_fn_t)GetProcAddress(g_ws2, "getsockname");
  g_closesocket =
      (lockwire_closesocket_fn_t)GetProcAddress(g_ws2, "closesocket");
  g_WSAGetLastError =
      (lockwire_WSAGetLastError_t)GetProcAddress(g_ws2, "WSAGetLastError");
  if (!g_WSAStartup || !g_socket || !g_bind || !g_sendto || !g_recvfrom ||
      !g_setsockopt || !g_getsockname || !g_closesocket)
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

static void udp_fill_sockaddr(struct lockwire_sockaddr_in *addr,
                              const uint8_t *ip4, int32_t port)
{
  memset(addr, 0, sizeof(*addr));
  addr->sin_family = LOCKWIRE_AF_INET;
  addr->sin_port = lockwire_native_u16_to_network(port);
  memcpy(&addr->sin_addr, ip4, 4);
}

static lockwire_socket_t udp_handle_get(int fd)
{
  if (!lockwire_native_handle_is_valid(g_udp_used, LOCKWIRE_MAX_UDP_HANDLES,
                                       fd))
  {
    return LOCKWIRE_INVALID_SOCKET;
  }
  return g_udp_sockets[fd];
}

static int udp_handle_alloc_platform(lockwire_socket_t socket_value)
{
  int fd = lockwire_native_handle_alloc(g_udp_used, LOCKWIRE_MAX_UDP_HANDLES);
  if (fd >= 0)
  {
    g_udp_sockets[fd] = socket_value;
  }
  return fd;
}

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
  if (!ensure_ws2())
  {
    lockwire_native_set_error(-20, "winsock unavailable");
    return -1;
  }
  lockwire_socket_t s =
      g_socket(LOCKWIRE_AF_INET, LOCKWIRE_SOCK_DGRAM, 0);
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    lockwire_native_set_error(-22, "udp socket failed");
    return -1;
  }
  {
    int on = 1;
    g_setsockopt(s, LOCKWIRE_SOL_SOCKET, LOCKWIRE_SO_BROADCAST,
                 (const char *)&on, (int)sizeof(on));
  }
  {
    struct lockwire_sockaddr_in addr;
    udp_fill_sockaddr(&addr, (const uint8_t *)bind_ip, bind_port);
    if (g_bind(s, &addr, (int)sizeof(addr)) != 0)
    {
      g_closesocket(s);
      lockwire_native_set_error(-23, "udp bind failed");
      return -1;
    }
  }
  {
    int fd = udp_handle_alloc_platform(s);
    if (fd < 0)
    {
      g_closesocket(s);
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
  lockwire_socket_t s = udp_handle_get(fd);
  struct lockwire_sockaddr_in addr;
  int len = (int)sizeof(addr);
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  if (g_getsockname(s, &addr, &len) != 0)
  {
    lockwire_native_set_error(-28, "udp getsockname failed");
    return -1;
  }
  return (int32_t)lockwire_native_u16_from_network(addr.sin_port);
}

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
  lockwire_socket_t s = udp_handle_get(fd);
  struct lockwire_sockaddr_in addr;
  int sent;
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  udp_fill_sockaddr(&addr, (const uint8_t *)ip, port);
  sent = g_sendto(s, (const char *)data, len, 0, &addr, (int)sizeof(addr));
  if (sent < 0)
  {
    lockwire_native_set_error(-26, "udp send failed");
    return -1;
  }
  return (int32_t)sent;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_udp_receive(int32_t fd, int32_t timeout_ms)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  lockwire_socket_t s = udp_handle_get(fd);
  DWORD timeout = (DWORD)(timeout_ms < 0 ? 0 : timeout_ms);
  static char buffer[65536];
  struct lockwire_sockaddr_in from;
  int from_len = (int)sizeof(from);
  int rc;
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return moonbit_make_bytes(0, 0);
  }
  g_setsockopt(s, LOCKWIRE_SOL_SOCKET, LOCKWIRE_SO_RCVTIMEO,
               (const char *)&timeout, (int)sizeof(timeout));
  rc = g_recvfrom(s, buffer, (int)sizeof(buffer), 0, &from, &from_len);
  if (rc > 0)
  {
    moonbit_bytes_t bytes = moonbit_make_bytes(rc, 0);
    memcpy(bytes, buffer, (size_t)rc);
    return bytes;
  }
  if (rc == 0)
  {
    return moonbit_make_bytes(0, 0);
  }
  {
    int werr = g_WSAGetLastError ? g_WSAGetLastError() : 0;
    if (werr == LOCKWIRE_WSAETIMEDOUT)
    {
      lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
      return moonbit_make_bytes(0, 0);
    }
  }
  lockwire_native_set_error(-27, "udp receive failed");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_close(int32_t fd)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  lockwire_socket_t s = udp_handle_get(fd);
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  g_closesocket(s);
  g_udp_used[fd] = 0;
  g_udp_sockets[fd] = 0;
  return 0;
}

#endif
