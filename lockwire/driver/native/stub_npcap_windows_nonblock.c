#include "stub_npcap_windows.h"

#if defined(_WIN32)

#include <stdint.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_set_nonblock(int32_t fd, int32_t enable)
{
  struct lockwire_pcap *handle = lockwire_native_npcap_live_handle_get(fd);
  char errbuf[LOCKWIRE_PCAP_ERRBUF_SIZE + 1] = {0};
  if (!handle)
  {
    return -1;
  }
  if (lockwire_native_npcap_setnonblock_handle(
          handle, enable ? 1 : 0, errbuf) != 0)
  {
    lockwire_native_set_error(-92,
                              errbuf[0] ? errbuf : "pcap_setnonblock failed");
    return -1;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
}

#endif
