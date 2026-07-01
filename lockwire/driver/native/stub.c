#include <moonbit.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <direct.h>
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
#include <errno.h>
#include <unistd.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <sys/stat.h>
#include <time.h>
#include <sys/time.h>
#endif

#define LOCKWIRE_MAX_PCAP_HANDLES 32
#define LOCKWIRE_MAX_UDP_HANDLES 32

#if defined(_WIN32)
typedef uintptr_t lockwire_socket_t;
#define LOCKWIRE_INVALID_SOCKET (~(lockwire_socket_t)0)
#define LOCKWIRE_AF_INET 2
#define LOCKWIRE_SOCK_DGRAM 2
#define LOCKWIRE_SOL_SOCKET 0xffff
#define LOCKWIRE_SO_RCVTIMEO 0x1006
#define LOCKWIRE_SO_BROADCAST 0x0020
#define LOCKWIRE_WSAETIMEDOUT 10060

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
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
static int g_udp_sockets[LOCKWIRE_MAX_UDP_HANDLES];
#endif

static FILE *g_pcap_files[LOCKWIRE_MAX_PCAP_HANDLES];
static int g_pcap_used[LOCKWIRE_MAX_PCAP_HANDLES];
static int g_udp_used[LOCKWIRE_MAX_UDP_HANDLES];
static int32_t g_last_error_code = 1;
static char g_last_error_message[512] = "ok";

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_write_packet_at(int32_t fd, moonbit_bytes_t frame,
                                             int32_t sec, int32_t usec);

static void set_error(int32_t code, const char *message)
{
  g_last_error_code = code;
  if (message == NULL)
  {
    g_last_error_message[0] = '\0';
    return;
  }
  strncpy(g_last_error_message, message, sizeof(g_last_error_message) - 1);
  g_last_error_message[sizeof(g_last_error_message) - 1] = '\0';
}

static void write_u16_le(FILE *file, uint16_t value)
{
  unsigned char data[2];
  data[0] = (unsigned char)(value & 0xff);
  data[1] = (unsigned char)((value >> 8) & 0xff);
  fwrite(data, 1, 2, file);
}

static void write_u32_le(FILE *file, uint32_t value)
{
  unsigned char data[4];
  data[0] = (unsigned char)(value & 0xff);
  data[1] = (unsigned char)((value >> 8) & 0xff);
  data[2] = (unsigned char)((value >> 16) & 0xff);
  data[3] = (unsigned char)((value >> 24) & 0xff);
  fwrite(data, 1, 4, file);
}

static int handle_alloc(FILE *file)
{
  int i;
  for (i = 0; i < LOCKWIRE_MAX_PCAP_HANDLES; i++)
  {
    if (!g_pcap_used[i])
    {
      g_pcap_used[i] = 1;
      g_pcap_files[i] = file;
      return i;
    }
  }
  return -1;
}

static FILE *handle_get(int fd)
{
  if (fd < 0 || fd >= LOCKWIRE_MAX_PCAP_HANDLES || !g_pcap_used[fd])
  {
    return NULL;
  }
  return g_pcap_files[fd];
}

#if defined(_WIN32)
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
  addr->sin_port =
      (unsigned short)(((port & 0xff) << 8) | ((port >> 8) & 0xff));
  memcpy(&addr->sin_addr, ip4, 4);
}

static lockwire_socket_t udp_handle_get(int fd)
{
  if (fd < 0 || fd >= LOCKWIRE_MAX_UDP_HANDLES || !g_udp_used[fd])
  {
    return LOCKWIRE_INVALID_SOCKET;
  }
  return g_udp_sockets[fd];
}
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
static void udp_fill_sockaddr(struct sockaddr_in *addr, const uint8_t *ip4,
                              int32_t port)
{
  memset(addr, 0, sizeof(*addr));
  addr->sin_family = AF_INET;
  addr->sin_port =
      (unsigned short)(((port & 0xff) << 8) | ((port >> 8) & 0xff));
  memcpy(&addr->sin_addr, ip4, 4);
}

static int udp_handle_get(int fd)
{
  if (fd < 0 || fd >= LOCKWIRE_MAX_UDP_HANDLES || !g_udp_used[fd])
  {
    return -1;
  }
  return g_udp_sockets[fd];
}
#endif

static int udp_handle_alloc_platform(intptr_t socket_value)
{
  int i;
  for (i = 0; i < LOCKWIRE_MAX_UDP_HANDLES; i++)
  {
    if (!g_udp_used[i])
    {
      g_udp_used[i] = 1;
#if defined(_WIN32)
      g_udp_sockets[i] = (lockwire_socket_t)socket_value;
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
      g_udp_sockets[i] = (int)socket_value;
#endif
      return i;
    }
  }
  return -1;
}

static void ensure_parent_dir(const char *path)
{
  char dir[1024];
  char *slash;
  size_t len;
  strncpy(dir, path, sizeof(dir) - 1);
  dir[sizeof(dir) - 1] = '\0';
  slash = strrchr(dir, '/');
#if defined(_WIN32)
  {
    char *backslash = strrchr(dir, '\\');
    if (backslash != NULL && (slash == NULL || backslash > slash))
    {
      slash = backslash;
    }
  }
#endif
  if (slash == NULL)
  {
    return;
  }
  *slash = '\0';
  len = strlen(dir);
  if (len == 0)
  {
    return;
  }
#if defined(_WIN32)
  _mkdir(dir);
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
  mkdir(dir, 0777);
#endif
}

static void pcap_timestamp(uint32_t *sec, uint32_t *usec)
{
#if defined(_WIN32)
  FILETIME ft;
  ULARGE_INTEGER uli;
  uint64_t us;
  GetSystemTimeAsFileTime(&ft);
  uli.LowPart = ft.dwLowDateTime;
  uli.HighPart = ft.dwHighDateTime;
  us = (uli.QuadPart - 116444736000000000ULL) / 10ULL;
  *sec = (uint32_t)(us / 1000000ULL);
  *usec = (uint32_t)(us % 1000000ULL);
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
  struct timeval tv;
  gettimeofday(&tv, NULL);
  *sec = (uint32_t)tv.tv_sec;
  *usec = (uint32_t)tv.tv_usec;
#else
  *sec = 0;
  *usec = 0;
#endif
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_stub_version(void)
{
  set_error(1, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_last_error_code(void)
{
  return g_last_error_code;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_last_error_message(void)
{
  int32_t len = (int32_t)strlen(g_last_error_message);
  moonbit_bytes_t bytes = moonbit_make_bytes(len, 0);
  memcpy(bytes, g_last_error_message, len);
  return bytes;
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_highres_micros(void)
{
#if defined(_WIN32)
  LARGE_INTEGER frequency;
  LARGE_INTEGER counter;
  if (!QueryPerformanceFrequency(&frequency) ||
      !QueryPerformanceCounter(&counter) || frequency.QuadPart <= 0)
  {
    set_error(-2, "QueryPerformanceCounter failed");
    return 0;
  }
  set_error(1, "ok");
  return (int64_t)((counter.QuadPart * 1000000LL) / frequency.QuadPart);
#elif defined(CLOCK_MONOTONIC_RAW)
  struct timespec ts;
  if (clock_gettime(CLOCK_MONOTONIC_RAW, &ts) != 0)
  {
    set_error(-2, "clock_gettime failed");
    return 0;
  }
  set_error(1, "ok");
  return (int64_t)ts.tv_sec * 1000000LL + (int64_t)(ts.tv_nsec / 1000L);
#elif defined(CLOCK_MONOTONIC)
  struct timespec ts;
  if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0)
  {
    set_error(-2, "clock_gettime failed");
    return 0;
  }
  set_error(1, "ok");
  return (int64_t)ts.tv_sec * 1000000LL + (int64_t)(ts.tv_nsec / 1000L);
#else
  set_error(-2, "high resolution clock unavailable");
  return 0;
#endif
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_open(const char *path, int32_t snaplen,
                                  int32_t linktype)
{
  uint32_t path_len;
  char pathbuf[1024];
  FILE *file;
  int fd;
  set_error(1, "ok");
  path_len = Moonbit_array_length((const uint8_t *)path);
  if (path_len == 0 || path_len >= sizeof(pathbuf))
  {
    set_error(-10, "invalid pcap path");
    return -1;
  }
  memcpy(pathbuf, path, path_len);
  pathbuf[path_len] = '\0';
  ensure_parent_dir(pathbuf);
  file = fopen(pathbuf, "wb");
  if (!file)
  {
    set_error(-11, "failed to open pcap file");
    return -1;
  }
  write_u32_le(file, 0xa1b2c3d4U);
  write_u16_le(file, 2);
  write_u16_le(file, 4);
  write_u32_le(file, 0);
  write_u32_le(file, 0);
  write_u32_le(file, snaplen > 0 ? (uint32_t)snaplen : 65535U);
  write_u32_le(file, linktype > 0 ? (uint32_t)linktype : 1U);
  if (ferror(file))
  {
    fclose(file);
    set_error(-12, "failed to write pcap header");
    return -1;
  }
  fd = handle_alloc(file);
  if (fd < 0)
  {
    fclose(file);
    set_error(-13, "pcap handle table full");
    return -1;
  }
  return fd;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_write_packet(int32_t fd, moonbit_bytes_t frame)
{
  uint32_t sec = 0;
  uint32_t usec = 0;
  pcap_timestamp(&sec, &usec);
  return lockwire_native_pcap_write_packet_at(fd, frame, (int32_t)sec,
                                              (int32_t)usec);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_write_packet_at(int32_t fd, moonbit_bytes_t frame,
                                             int32_t sec, int32_t usec)
{
  FILE *file;
  uint32_t len;
  set_error(1, "ok");
  file = handle_get(fd);
  if (!file)
  {
    set_error(-14, "invalid pcap handle");
    return -1;
  }
  len = (uint32_t)Moonbit_array_length(frame);
  write_u32_le(file, (uint32_t)sec);
  write_u32_le(file, (uint32_t)usec);
  write_u32_le(file, len);
  write_u32_le(file, len);
  if (len > 0)
  {
    fwrite((const unsigned char *)frame, 1, len, file);
  }
  if (ferror(file))
  {
    set_error(-15, "failed to write pcap packet");
    return -1;
  }
  return (int32_t)len;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_close(int32_t fd)
{
  FILE *file;
  int rc;
  set_error(1, "ok");
  file = handle_get(fd);
  if (!file)
  {
    set_error(-14, "invalid pcap handle");
    return -1;
  }
  rc = fclose(file);
  g_pcap_used[fd] = 0;
  g_pcap_files[fd] = NULL;
  if (rc != 0)
  {
    set_error(-16, "failed to close pcap file");
    return -1;
  }
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_open(moonbit_bytes_t bind_ip, int32_t bind_port)
{
  set_error(1, "ok");
  if (Moonbit_array_length(bind_ip) < 4 || bind_port < 0 ||
      bind_port > 65535)
  {
    set_error(-21, "invalid udp bind address");
    return -1;
  }
#if defined(_WIN32)
  if (!ensure_ws2())
  {
    set_error(-20, "winsock unavailable");
    return -1;
  }
  lockwire_socket_t s =
      g_socket(LOCKWIRE_AF_INET, LOCKWIRE_SOCK_DGRAM, 0);
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    set_error(-22, "udp socket failed");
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
      set_error(-23, "udp bind failed");
      return -1;
    }
  }
  {
    int fd = udp_handle_alloc_platform((intptr_t)s);
    if (fd < 0)
    {
      g_closesocket(s);
      set_error(-24, "udp handle table full");
      return -1;
    }
    return fd;
  }
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
  int s = socket(AF_INET, SOCK_DGRAM, 0);
  if (s < 0)
  {
    set_error(-22, "udp socket failed");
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
      set_error(-23, "udp bind failed");
      return -1;
    }
  }
  {
    int fd = udp_handle_alloc_platform((intptr_t)s);
    if (fd < 0)
    {
      close(s);
      set_error(-24, "udp handle table full");
      return -1;
    }
    return fd;
  }
#else
  set_error(-20, "udp sockets unavailable on this platform");
  return -1;
#endif
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_bound_port(int32_t fd)
{
  set_error(1, "ok");
#if defined(_WIN32)
  lockwire_socket_t s = udp_handle_get(fd);
  struct lockwire_sockaddr_in addr;
  int len = (int)sizeof(addr);
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    set_error(-25, "invalid udp handle");
    return -1;
  }
  if (g_getsockname(s, &addr, &len) != 0)
  {
    set_error(-28, "udp getsockname failed");
    return -1;
  }
  return ((addr.sin_port & 0xff) << 8) | ((addr.sin_port >> 8) & 0xff);
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
  int s = udp_handle_get(fd);
  struct sockaddr_in addr;
  socklen_t len = (socklen_t)sizeof(addr);
  if (s < 0)
  {
    set_error(-25, "invalid udp handle");
    return -1;
  }
  if (getsockname(s, (struct sockaddr *)&addr, &len) != 0)
  {
    set_error(-28, "udp getsockname failed");
    return -1;
  }
  return ((addr.sin_port & 0xff) << 8) | ((addr.sin_port >> 8) & 0xff);
#else
  (void)fd;
  set_error(-20, "udp sockets unavailable on this platform");
  return -1;
#endif
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_sendto(int32_t fd, moonbit_bytes_t ip,
                                   int32_t port, moonbit_bytes_t data)
{
  int32_t len;
  set_error(1, "ok");
  if (Moonbit_array_length(ip) < 4 || port < 0 || port > 65535)
  {
    set_error(-21, "invalid udp destination address");
    return -1;
  }
  len = (int32_t)Moonbit_array_length(data);
#if defined(_WIN32)
  lockwire_socket_t s = udp_handle_get(fd);
  struct lockwire_sockaddr_in addr;
  int sent;
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    set_error(-25, "invalid udp handle");
    return -1;
  }
  udp_fill_sockaddr(&addr, (const uint8_t *)ip, port);
  sent = g_sendto(s, (const char *)data, len, 0, &addr, (int)sizeof(addr));
  if (sent < 0)
  {
    set_error(-26, "udp send failed");
    return -1;
  }
  return (int32_t)sent;
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
  int s = udp_handle_get(fd);
  struct sockaddr_in addr;
  ssize_t sent;
  if (s < 0)
  {
    set_error(-25, "invalid udp handle");
    return -1;
  }
  udp_fill_sockaddr(&addr, (const uint8_t *)ip, port);
  sent = sendto(s, (const char *)data, (size_t)len, 0,
                (struct sockaddr *)&addr, sizeof(addr));
  if (sent < 0)
  {
    set_error(-26, "udp send failed");
    return -1;
  }
  return (int32_t)sent;
#else
  (void)fd;
  set_error(-20, "udp sockets unavailable on this platform");
  return -1;
#endif
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_udp_receive(int32_t fd, int32_t timeout_ms)
{
  set_error(1, "ok");
#if defined(_WIN32)
  lockwire_socket_t s = udp_handle_get(fd);
  DWORD timeout = (DWORD)(timeout_ms < 0 ? 0 : timeout_ms);
  static char buffer[65536];
  struct lockwire_sockaddr_in from;
  int from_len = (int)sizeof(from);
  int rc;
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    set_error(-25, "invalid udp handle");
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
      set_error(1, "ok");
      return moonbit_make_bytes(0, 0);
    }
  }
  set_error(-27, "udp receive failed");
  return moonbit_make_bytes(0, 0);
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
  int s = udp_handle_get(fd);
  struct timeval tv;
  static char buffer[65536];
  ssize_t rc;
  if (s < 0)
  {
    set_error(-25, "invalid udp handle");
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
    set_error(1, "ok");
    return moonbit_make_bytes(0, 0);
  }
  set_error(-27, "udp receive failed");
  return moonbit_make_bytes(0, 0);
#else
  (void)fd;
  (void)timeout_ms;
  set_error(-20, "udp sockets unavailable on this platform");
  return moonbit_make_bytes(0, 0);
#endif
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_udp_close(int32_t fd)
{
  set_error(1, "ok");
#if defined(_WIN32)
  lockwire_socket_t s = udp_handle_get(fd);
  if (s == LOCKWIRE_INVALID_SOCKET)
  {
    set_error(-25, "invalid udp handle");
    return -1;
  }
  g_closesocket(s);
  g_udp_used[fd] = 0;
  g_udp_sockets[fd] = 0;
  return 0;
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
  int s = udp_handle_get(fd);
  if (s < 0)
  {
    set_error(-25, "invalid udp handle");
    return -1;
  }
  close(s);
  g_udp_used[fd] = 0;
  g_udp_sockets[fd] = 0;
  return 0;
#else
  (void)fd;
  set_error(-20, "udp sockets unavailable on this platform");
  return -1;
#endif
}
