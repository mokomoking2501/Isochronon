#include "stub_npcap_windows.h"

#if defined(_WIN32)

#include <stdint.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_send_packet(int32_t fd, moonbit_bytes_t frame)
{
  struct lockwire_pcap *handle = lockwire_native_npcap_live_handle_get(fd);
  int32_t len;
  if (!handle)
  {
    return -1;
  }
  len = (int32_t)Moonbit_array_length(frame);
  if (len <= 0 || len > LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE)
  {
    lockwire_native_set_error(-76, "invalid Npcap live frame length");
    return -1;
  }
  if (lockwire_native_npcap_sendpacket_handle(
          handle, (const unsigned char *)frame, len) != 0)
  {
    lockwire_native_set_error(
        -77, lockwire_native_npcap_geterr_handle(handle));
    return -1;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return len;
}

#endif
