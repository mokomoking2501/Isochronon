#include "stub_pcap.h"

#include <string.h>

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <direct.h>
#include <windows.h>
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
#include <sys/stat.h>
#include <sys/time.h>
#endif

static FILE *g_pcap_files[LOCKWIRE_MAX_PCAP_HANDLES];
static int g_pcap_used[LOCKWIRE_MAX_PCAP_HANDLES];

void lockwire_native_pcap_write_u16_le(FILE *file, uint16_t value)
{
  unsigned char data[2];
  data[0] = (unsigned char)(value & 0xff);
  data[1] = (unsigned char)((value >> 8) & 0xff);
  fwrite(data, 1, 2, file);
}

void lockwire_native_pcap_write_u32_le(FILE *file, uint32_t value)
{
  unsigned char data[4];
  data[0] = (unsigned char)(value & 0xff);
  data[1] = (unsigned char)((value >> 8) & 0xff);
  data[2] = (unsigned char)((value >> 16) & 0xff);
  data[3] = (unsigned char)((value >> 24) & 0xff);
  fwrite(data, 1, 4, file);
}

int lockwire_native_pcap_handle_alloc(FILE *file)
{
  int fd = lockwire_native_handle_alloc(g_pcap_used, LOCKWIRE_MAX_PCAP_HANDLES);
  if (fd >= 0)
  {
    g_pcap_files[fd] = file;
  }
  return fd;
}

FILE *lockwire_native_pcap_handle_get(int fd)
{
  if (!lockwire_native_handle_is_valid(g_pcap_used, LOCKWIRE_MAX_PCAP_HANDLES,
                                       fd))
  {
    return NULL;
  }
  return g_pcap_files[fd];
}

void lockwire_native_pcap_handle_release(int fd)
{
  if (!lockwire_native_handle_is_valid(g_pcap_used, LOCKWIRE_MAX_PCAP_HANDLES,
                                       fd))
  {
    return;
  }
  g_pcap_used[fd] = 0;
  g_pcap_files[fd] = NULL;
}

void lockwire_native_pcap_ensure_parent_dir(const char *path)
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

void lockwire_native_pcap_timestamp(uint32_t *sec, uint32_t *usec)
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
