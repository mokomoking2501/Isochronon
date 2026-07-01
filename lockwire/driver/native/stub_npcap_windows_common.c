#include "stub_npcap_windows.h"

#if defined(_WIN32)

#include <string.h>

static struct lockwire_pcap
    *g_npcap_live_handles[LOCKWIRE_MAX_NPCAP_LIVE_HANDLES];
static int g_npcap_live_used[LOCKWIRE_MAX_NPCAP_LIVE_HANDLES];

struct lockwire_pcap *lockwire_native_npcap_live_handle_get(int32_t fd)
{
  if (!lockwire_native_handle_is_valid(
          g_npcap_live_used, LOCKWIRE_MAX_NPCAP_LIVE_HANDLES, fd))
  {
    lockwire_native_set_error(-73, "invalid Npcap live adapter handle");
    return NULL;
  }
  return g_npcap_live_handles[fd];
}

int lockwire_native_npcap_live_handle_alloc(struct lockwire_pcap *handle)
{
  int fd = lockwire_native_handle_alloc(
      g_npcap_live_used, LOCKWIRE_MAX_NPCAP_LIVE_HANDLES);
  if (fd >= 0)
  {
    g_npcap_live_handles[fd] = handle;
  }
  return fd;
}

void lockwire_native_npcap_live_handle_release(int32_t fd)
{
  if (fd >= 0 && fd < LOCKWIRE_MAX_NPCAP_LIVE_HANDLES)
  {
    g_npcap_live_used[fd] = 0;
    g_npcap_live_handles[fd] = NULL;
  }
}

int lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
    const char *src, char *dst, int32_t capacity)
{
  int32_t len = (int32_t)Moonbit_array_length((const uint8_t *)src);
  if (len <= 0 || len >= capacity)
  {
    return 0;
  }
  memcpy(dst, src, (size_t)len);
  dst[len] = '\0';
  return 1;
}

#endif
