#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>
#include <stddef.h>
#include <string.h>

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

static void add_npcap_dll_directory(void)
{
  char sys_dir[512];
  UINT len = GetSystemDirectoryA(sys_dir, (UINT)(sizeof(sys_dir) - 16));
  if (len > 0 && len < sizeof(sys_dir) - 16)
  {
    strcat(sys_dir, "\\Npcap");
    SetDllDirectoryA(sys_dir);
  }
}

static int load_npcap_dll(void)
{
  add_npcap_dll_directory();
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

int lockwire_native_npcap_ensure(void)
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

int lockwire_native_npcap_findalldevs(struct lockwire_pcap_if **alldevs,
                                      char *errbuf)
{
  if (!lockwire_native_npcap_ensure())
  {
    return -1;
  }
  return g_pcap_findalldevs(alldevs, errbuf);
}

void lockwire_native_npcap_freealldevs(struct lockwire_pcap_if *alldevs)
{
  if (g_pcap_freealldevs)
  {
    g_pcap_freealldevs(alldevs);
  }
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
  return lockwire_native_npcap_ensure() ? 1 : 0;
}

#endif
