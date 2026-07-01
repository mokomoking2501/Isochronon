#include "stub_common.h"

#include <stdio.h>
#include <string.h>

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <direct.h>
#include <windows.h>
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
#include <sys/stat.h>
#include <sys/time.h>
#endif

#define LOCKWIRE_MAX_PCAP_HANDLES 32

static FILE *g_pcap_files[LOCKWIRE_MAX_PCAP_HANDLES];
static int g_pcap_used[LOCKWIRE_MAX_PCAP_HANDLES];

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

static int pcap_handle_alloc(FILE *file)
{
  int fd = lockwire_native_handle_alloc(g_pcap_used, LOCKWIRE_MAX_PCAP_HANDLES);
  if (fd >= 0)
  {
    g_pcap_files[fd] = file;
  }
  return fd;
}

static FILE *pcap_handle_get(int fd)
{
  if (!lockwire_native_handle_is_valid(g_pcap_used, LOCKWIRE_MAX_PCAP_HANDLES,
                                       fd))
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
int32_t lockwire_native_pcap_open(const char *path, int32_t snaplen,
                                  int32_t linktype)
{
  uint32_t path_len;
  char pathbuf[1024];
  FILE *file;
  int fd;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  path_len = Moonbit_array_length((const uint8_t *)path);
  if (path_len == 0 || path_len >= sizeof(pathbuf))
  {
    lockwire_native_set_error(-10, "invalid pcap path");
    return -1;
  }
  memcpy(pathbuf, path, path_len);
  pathbuf[path_len] = '\0';
  ensure_parent_dir(pathbuf);
  file = fopen(pathbuf, "wb");
  if (!file)
  {
    lockwire_native_set_error(-11, "failed to open pcap file");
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
    lockwire_native_set_error(-12, "failed to write pcap header");
    return -1;
  }
  fd = pcap_handle_alloc(file);
  if (fd < 0)
  {
    fclose(file);
    lockwire_native_set_error(-13, "pcap handle table full");
    return -1;
  }
  return fd;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_write_packet_at(int32_t fd, moonbit_bytes_t frame,
                                             int32_t sec, int32_t usec)
{
  FILE *file;
  uint32_t len;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  file = pcap_handle_get(fd);
  if (!file)
  {
    lockwire_native_set_error(-14, "invalid pcap handle");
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
    lockwire_native_set_error(-15, "failed to write pcap packet");
    return -1;
  }
  return (int32_t)len;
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
int32_t lockwire_native_pcap_close(int32_t fd)
{
  FILE *file;
  int rc;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  file = pcap_handle_get(fd);
  if (!file)
  {
    lockwire_native_set_error(-14, "invalid pcap handle");
    return -1;
  }
  rc = fclose(file);
  g_pcap_used[fd] = 0;
  g_pcap_files[fd] = NULL;
  if (rc != 0)
  {
    lockwire_native_set_error(-16, "failed to close pcap file");
    return -1;
  }
  return 0;
}
