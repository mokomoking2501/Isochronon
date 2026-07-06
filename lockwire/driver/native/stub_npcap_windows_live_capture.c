#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>
#include <string.h>

/* Side-channel for the receive timestamp of the last capture_one call.
 * Set during capture so the timestamp getter can report it without re-running
 * capture. Reset to 0 when no frame has been captured yet. */
int64_t g_lockwire_npcap_last_capture_micros = 0;

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_capture_one(int32_t fd,
                                                  int32_t timeout_ms)
{
  struct lockwire_pcap *handle = lockwire_native_npcap_live_handle_get(fd);
  DWORD start;
  if (!handle)
  {
    return moonbit_make_bytes(0, 0);
  }
  if (timeout_ms < 0)
  {
    lockwire_native_set_error(-72, "invalid Npcap live adapter timeout");
    return moonbit_make_bytes(0, 0);
  }

  start = GetTickCount();
  for (;;)
  {
    struct lockwire_pcap_pkthdr *header = NULL;
    const unsigned char *packet = NULL;
    int rc = lockwire_native_npcap_next_ex_handle(handle, &header, &packet);
    if (rc == 1 && header && packet)
    {
      int32_t len = (int32_t)header->caplen;
      moonbit_bytes_t bytes;
      if (len < 0 || len > LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE)
      {
        lockwire_native_set_error(-78, "Npcap live captured frame too large");
        return moonbit_make_bytes(0, 0);
      }
      g_lockwire_npcap_last_capture_micros =
          (int64_t)header->ts.tv_sec * 1000000LL + (int64_t)header->ts.tv_usec;
      bytes = moonbit_make_bytes(len, 0);
      memcpy(bytes, packet, (size_t)len);
      lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
      return bytes;
    }
    if (rc == 0)
    {
      DWORD elapsed = GetTickCount() - start;
      if (timeout_ms == 0 || (int32_t)elapsed >= timeout_ms)
      {
        lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
        return moonbit_make_bytes(0, 0);
      }
      continue;
    }
    lockwire_native_set_error(
        -79, lockwire_native_npcap_geterr_handle(handle));
    return moonbit_make_bytes(0, 0);
  }
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_npcap_last_capture_micros(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return g_lockwire_npcap_last_capture_micros;
}

#endif
