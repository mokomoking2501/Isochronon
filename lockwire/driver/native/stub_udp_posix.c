#include "stub_common.h"

#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)

#include <errno.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <unistd.h>

#define LOCKWIRE_MAX_UDP_HANDLES 32

static int g_udp_sockets[LOCKWIRE_MAX_UDP_HANDLES];
static int g_udp_used[LOCKWIRE_MAX_UDP_HANDLES];

static void udp_fill_sockaddr(struct sockaddr_in *addr, const uint8_t *ip4,
                              int32_t port)
{
  memset(addr, 0, sizeof(*addr));
  addr->sin_family = AF_INET;
  addr->sin_port = lockwire_native_u16_to_network(port);
  memcpy(&addr->sin_addr, ip4, 4);
}

static int udp_handle_get(int fd)
{
  if (!lockwire_native_handle_is_valid(g_udp_used, LOCKWIRE_MAX_UDP_HANDLES,
                                       fd))
  {
    return -1;
  }
  return g_udp_sockets[fd];
}

static int udp_handle_alloc_platform(int socket_value)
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
    udp_fill_sockaddr(&addr, (const uint8_t *)bind_ip, bind_port);
    if (bind(s, (struct sockaddr *)&addr, sizeof(addr)) != 0)
    {
      close(s);
      lockwire_native_set_error(-23, "udp bind failed");
      return -1;
    }
  }
  {
    int fd = udp_handle_alloc_platform(s);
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
  int s = udp_handle_get(fd);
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
  int s = udp_handle_get(fd);
  struct sockaddr_in addr;
  ssize_t sent;
  if (s < 0)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  udp_fill_sockaddr(&addr, (const uint8_t *)ip, port);
  sent = sendto(s, (const char *)data, (size_t)len, 0,
                (struct sockaddr *)&addr, sizeof(addr));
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
  int s = udp_handle_get(fd);
  struct timeval tv;
  static char buffer[65536];
  ssize_t rc;
  if (s < 0)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return moonbit_make_bytes(0, 0);
  }
  tv.tv_sec = timeout_ms < 0 ? 0 : timeout_ms / 1000;
  tv.tv_usec = timeout_ms < 0 ? 0 : (timeout_ms % 1000) * 1000;
  setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
  rc = recvfrom(s, buffer, sizeof(buffer), 0, NULL, NULL);
  if (rc > 0)
  {
    moonbit_bytes_t bytes = moonbit_make_bytes((int32_t)rc, 0);
    memcpy(bytes, buffer, (size_t)rc);
    return bytes;
  }
  if (rc == 0)
  {
    return moonbit_make_bytes(0, 0);
  }
  if (errno == EAGAIN || errno == EWOULDBLOCK)
  {
    lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
    return moonbit_make_bytes(0, 0);
  }
  lockwire_native_set_error(-27, "udp receive failed");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_close(int32_t fd)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  int s = udp_handle_get(fd);
  if (s < 0)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return -1;
  }
  close(s);
  g_udp_used[fd] = 0;
  g_udp_sockets[fd] = 0;
  return 0;
}

#elif !defined(_WIN32)

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_open(moonbit_bytes_t bind_ip, int32_t bind_port)
{
  (void)bind_ip;
  (void)bind_port;
  lockwire_native_set_error(-20, "udp sockets unavailable on this platform");
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_bound_port(int32_t fd)
{
  (void)fd;
  lockwire_native_set_error(-20, "udp sockets unavailable on this platform");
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
  lockwire_native_set_error(-20, "udp sockets unavailable on this platform");
  return -1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_udp_receive(int32_t fd, int32_t timeout_ms)
{
  (void)fd;
  (void)timeout_ms;
  lockwire_native_set_error(-20, "udp sockets unavailable on this platform");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_close(int32_t fd)
{
  (void)fd;
  lockwire_native_set_error(-20, "udp sockets unavailable on this platform");
  return -1;
}

#endif
