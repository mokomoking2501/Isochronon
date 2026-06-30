#include <moonbit.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <direct.h>
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
#include <sys/stat.h>
#include <time.h>
#include <sys/time.h>
#endif

#define LOCKWIRE_MAX_PCAP_HANDLES 32

static FILE *g_pcap_files[LOCKWIRE_MAX_PCAP_HANDLES];
static int g_pcap_used[LOCKWIRE_MAX_PCAP_HANDLES];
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
