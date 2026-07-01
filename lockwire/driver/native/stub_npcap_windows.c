#include "stub_common.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>
#include <stdio.h>
#include <string.h>

#define LOCKWIRE_PCAP_ERRBUF_SIZE 256
#define LOCKWIRE_PCAP_CHAR_ENC_LOCAL 0

struct lockwire_pcap_if
{
  struct lockwire_pcap_if *next;
  char *name;
  char *description;
  void *addresses;
  unsigned int flags;
};

typedef int(__cdecl *lockwire_pcap_init_fn)(unsigned int, char *);
typedef int(__cdecl *lockwire_pcap_findalldevs_fn)(
    struct lockwire_pcap_if **,
    char *);
typedef void(__cdecl *lockwire_pcap_freealldevs_fn)(
    struct lockwire_pcap_if *);

static int g_npcap_init_done;
static int g_npcap_initialized;
static HMODULE g_wpcap;
static lockwire_pcap_init_fn g_pcap_init;
static lockwire_pcap_findalldevs_fn g_pcap_findalldevs;
static lockwire_pcap_freealldevs_fn g_pcap_freealldevs;

static size_t append_text(char *buffer, size_t capacity, size_t used,
                          const char *text)
{
  size_t len;
  if (text == NULL || used >= capacity)
  {
    return used;
  }
  len = strlen(text);
  if (used + len >= capacity)
  {
    len = capacity - used - 1;
  }
  if (len > 0)
  {
    memcpy(buffer + used, text, len);
    used += len;
    buffer[used] = '\0';
  }
  return used;
}

static int load_npcap_dll(void)
{
  char sys_dir[512];
  UINT len = GetSystemDirectoryA(sys_dir, 480);
  if (len > 0)
  {
    strcat(sys_dir, "\\Npcap");
    SetDllDirectoryA(sys_dir);
  }
  g_wpcap = LoadLibraryA("wpcap.dll");
  if (!g_wpcap)
  {
    lockwire_native_set_error(-30, "LoadLibrary(wpcap.dll) failed");
    return 0;
  }
  return 1;
}

static int load_npcap_symbols(void)
{
  g_pcap_init =
      (lockwire_pcap_init_fn)GetProcAddress(g_wpcap, "pcap_init");
  g_pcap_findalldevs = (lockwire_pcap_findalldevs_fn)GetProcAddress(
      g_wpcap, "pcap_findalldevs");
  g_pcap_freealldevs = (lockwire_pcap_freealldevs_fn)GetProcAddress(
      g_wpcap, "pcap_freealldevs");
  if (!g_pcap_init || !g_pcap_findalldevs || !g_pcap_freealldevs)
  {
    lockwire_native_set_error(-31, "Npcap required symbols unavailable");
    FreeLibrary(g_wpcap);
    g_wpcap = NULL;
    return 0;
  }
  return 1;
}

static int ensure_npcap(void)
{
  char errbuf[LOCKWIRE_PCAP_ERRBUF_SIZE + 1] = {0};
  if (g_npcap_init_done)
  {
    return g_npcap_initialized;
  }
  g_npcap_init_done = 1;
  if (!load_npcap_dll())
  {
    return 0;
  }
  if (!load_npcap_symbols())
  {
    return 0;
  }
  if (g_pcap_init(LOCKWIRE_PCAP_CHAR_ENC_LOCAL, errbuf) != 0)
  {
    lockwire_native_set_error(-32, errbuf[0] ? errbuf : "pcap_init failed");
    return 0;
  }
  g_npcap_initialized = 1;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_probe_implemented(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_runtime_available(void)
{
  return ensure_npcap() ? 1 : 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_list_interfaces_text(void)
{
  struct lockwire_pcap_if *alldevs = NULL;
  struct lockwire_pcap_if *dev;
  char errbuf[LOCKWIRE_PCAP_ERRBUF_SIZE + 1] = {0};
  char listing[16384] = {0};
  size_t used = 0;
  moonbit_bytes_t bytes;
  if (!ensure_npcap())
  {
    return moonbit_make_bytes(0, 0);
  }
  if (g_pcap_findalldevs(&alldevs, errbuf) != 0)
  {
    lockwire_native_set_error(-33,
                              errbuf[0] ? errbuf : "pcap_findalldevs failed");
    return moonbit_make_bytes(0, 0);
  }
  for (dev = alldevs; dev != NULL; dev = dev->next)
  {
    used = append_text(listing, sizeof(listing), used, dev->name);
    used = append_text(listing, sizeof(listing), used, "\t");
    used = append_text(listing, sizeof(listing), used, dev->description);
    used = append_text(listing, sizeof(listing), used, "\n");
    if (used + 1 >= sizeof(listing))
    {
      break;
    }
  }
  g_pcap_freealldevs(alldevs);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  bytes = moonbit_make_bytes((int32_t)used, 0);
  memcpy(bytes, listing, used);
  return bytes;
}

#endif
