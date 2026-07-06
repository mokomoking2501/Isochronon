#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>
#include <string.h>

typedef int(__cdecl *lockwire_pcap_setnonblock_fn)(
    struct lockwire_pcap *, int, char *);

/* Toggle non-blocking mode on an already-open Npcap live handle.
 * enable != 0 sets non-blocking; 0 restores blocking. wpcap is already loaded
 * by the open path, so GetModuleHandle reuses the in-process image. */
MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_set_nonblock(int32_t fd, int32_t enable)
{
  struct lockwire_pcap *handle;
  HMODULE wpcap;
  lockwire_pcap_setnonblock_fn setnonblock;
  char errbuf[LOCKWIRE_PCAP_ERRBUF_SIZE + 1] = {0};
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (!lockwire_native_npcap_live_ensure())
  {
    return -1;
  }
  handle = lockwire_native_npcap_live_handle_get(fd);
  if (!handle)
  {
    lockwire_native_set_error(-89, "Npcap nonblock handle unavailable");
    return -1;
  }
  wpcap = GetModuleHandleA("wpcap.dll");
  if (!wpcap)
  {
    lockwire_native_set_error(-90, "wpcap module not loaded");
    return -1;
  }
  setnonblock = (lockwire_pcap_setnonblock_fn)GetProcAddress(
      wpcap, "pcap_setnonblock");
  if (!setnonblock)
  {
    lockwire_native_set_error(-91, "pcap_setnonblock unavailable");
    return -1;
  }
  if (setnonblock(handle, enable ? 1 : 0, errbuf) != 0)
  {
    lockwire_native_set_error(-92,
                              errbuf[0] ? errbuf : "pcap_setnonblock failed");
    return -1;
  }
  return 0;
}

#endif
