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
typedef struct lockwire_pcap *(__cdecl *lockwire_pcap_open_live_fn)(
    const char *, int, int, int, char *);
typedef void(__cdecl *lockwire_pcap_close_fn)(struct lockwire_pcap *);
typedef int(__cdecl *lockwire_pcap_sendpacket_fn)(
    struct lockwire_pcap *, const unsigned char *, int);
typedef int(__cdecl *lockwire_pcap_next_ex_fn)(
    struct lockwire_pcap *, struct lockwire_pcap_pkthdr **,
    const unsigned char **);
typedef const char *(__cdecl *lockwire_pcap_geterr_fn)(
    struct lockwire_pcap *);

static int g_npcap_init_done;
static int g_npcap_initialized;
static int g_npcap_live_symbols_loaded;
static int g_npcap_live_symbols_available;
static HMODULE g_wpcap;
static lockwire_pcap_init_fn g_pcap_init;
static lockwire_pcap_findalldevs_fn g_pcap_findalldevs;
static lockwire_pcap_freealldevs_fn g_pcap_freealldevs;
static lockwire_pcap_open_live_fn g_pcap_open_live;
static lockwire_pcap_close_fn g_pcap_close;
static lockwire_pcap_sendpacket_fn g_pcap_sendpacket;
static lockwire_pcap_next_ex_fn g_pcap_next_ex;
static lockwire_pcap_geterr_fn g_pcap_geterr;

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

static int load_npcap_live_symbols(void)
{
  if (g_npcap_live_symbols_loaded)
  {
    return g_npcap_live_symbols_available;
  }
  g_npcap_live_symbols_loaded = 1;
  if (!g_wpcap)
  {
    lockwire_native_set_error(-34, "Npcap DLL is not loaded");
    return 0;
  }
  g_pcap_open_live = (lockwire_pcap_open_live_fn)GetProcAddress(
      g_wpcap, "pcap_open_live");
  g_pcap_close =
      (lockwire_pcap_close_fn)GetProcAddress(g_wpcap, "pcap_close");
  g_pcap_sendpacket = (lockwire_pcap_sendpacket_fn)GetProcAddress(
      g_wpcap, "pcap_sendpacket");
  g_pcap_next_ex =
      (lockwire_pcap_next_ex_fn)GetProcAddress(g_wpcap, "pcap_next_ex");
  g_pcap_geterr =
      (lockwire_pcap_geterr_fn)GetProcAddress(g_wpcap, "pcap_geterr");
  if (!g_pcap_open_live || !g_pcap_close || !g_pcap_sendpacket ||
      !g_pcap_next_ex || !g_pcap_geterr)
  {
    lockwire_native_set_error(-35,
                              "Npcap live adapter symbols unavailable");
    return 0;
  }
  g_npcap_live_symbols_available = 1;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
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

int lockwire_native_npcap_live_ensure(void)
{
  if (!lockwire_native_npcap_ensure())
  {
    return 0;
  }
  return load_npcap_live_symbols();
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

struct lockwire_pcap *lockwire_native_npcap_open_live_handle(
    const char *name, int snaplen, int promiscuous, int timeout_ms,
    char *errbuf)
{
  if (!lockwire_native_npcap_live_ensure())
  {
    return NULL;
  }
  return g_pcap_open_live(name, snaplen, promiscuous, timeout_ms, errbuf);
}

void lockwire_native_npcap_close_handle(struct lockwire_pcap *handle)
{
  if (g_pcap_close && handle)
  {
    g_pcap_close(handle);
  }
}

int lockwire_native_npcap_sendpacket_handle(struct lockwire_pcap *handle,
                                            const unsigned char *data,
                                            int length)
{
  if (!g_pcap_sendpacket || !handle)
  {
    lockwire_native_set_error(-36, "Npcap send handle unavailable");
    return -1;
  }
  return g_pcap_sendpacket(handle, data, length);
}

int lockwire_native_npcap_next_ex_handle(
    struct lockwire_pcap *handle, struct lockwire_pcap_pkthdr **header,
    const unsigned char **data)
{
  if (!g_pcap_next_ex || !handle)
  {
    lockwire_native_set_error(-37, "Npcap capture handle unavailable");
    return -1;
  }
  return g_pcap_next_ex(handle, header, data);
}

const char *lockwire_native_npcap_geterr_handle(struct lockwire_pcap *handle)
{
  if (!g_pcap_geterr || !handle)
  {
    return "Npcap handle unavailable";
  }
  return g_pcap_geterr(handle);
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
