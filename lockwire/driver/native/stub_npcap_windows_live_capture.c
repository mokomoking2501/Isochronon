#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>
#include <string.h>

static int64_t monotonic_micros(void)
{
  LARGE_INTEGER frequency;
  LARGE_INTEGER counter;
  if (!QueryPerformanceFrequency(&frequency) ||
      !QueryPerformanceCounter(&counter) || frequency.QuadPart <= 0)
  {
    return -1;
  }
  return (int64_t)(counter.QuadPart / frequency.QuadPart) * 1000000LL +
         (int64_t)((counter.QuadPart % frequency.QuadPart) * 1000000LL /
                   frequency.QuadPart);
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_capture_one(int32_t fd,
                                                  int64_t deadline_micros)
{
  struct lockwire_pcap *handle = lockwire_native_npcap_live_handle_get(fd);
  if (!handle || deadline_micros < 0)
  {
    if (handle)
    {
      lockwire_native_set_error(-72, "invalid absolute Npcap deadline");
    }
    return moonbit_make_bytes(0, 0);
  }
  for (;;)
  {
    struct lockwire_pcap_pkthdr *header = NULL;
    const unsigned char *packet = NULL;
    int rc = lockwire_native_npcap_next_ex_handle(handle, &header, &packet);
    if (rc == 1 && header && packet)
    {
      int32_t captured_length = (int32_t)header->caplen;
      int32_t original_length = (int32_t)header->len;
      int64_t observed_at = monotonic_micros();
      moonbit_bytes_t bytes;
      if (captured_length <= 0 ||
          captured_length > LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE ||
          original_length < captured_length || observed_at < 0)
      {
        lockwire_native_set_error(-78, "invalid Npcap RX metadata");
        return moonbit_make_bytes(0, 0);
      }
      if (!lockwire_native_npcap_live_record_rx(
              fd, observed_at, captured_length, original_length, 0))
      {
        lockwire_native_set_error(-78, "failed to record Npcap RX metadata");
        return moonbit_make_bytes(0, 0);
      }
      bytes = moonbit_make_bytes(captured_length, 0);
      memcpy(bytes, packet, (size_t)captured_length);
      lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
      return bytes;
    }
    if (rc == 0)
    {
      int64_t now = monotonic_micros();
      if (now < 0)
      {
        lockwire_native_set_error(-79, "QueryPerformanceCounter failed");
        return moonbit_make_bytes(0, 0);
      }
      if (now >= deadline_micros)
      {
        lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
        return moonbit_make_bytes(0, 0);
      }
      SwitchToThread();
      continue;
    }
    lockwire_native_set_error(-79,
                              lockwire_native_npcap_geterr_handle(handle));
    return moonbit_make_bytes(0, 0);
  }
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_npcap_last_capture_micros(int32_t fd)
{
  return lockwire_native_npcap_live_last_timestamp(fd);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_last_original_length(int32_t fd)
{
  return lockwire_native_npcap_live_last_original_length(fd);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_last_direction(int32_t fd)
{
  return lockwire_native_npcap_live_last_direction(fd);
}

#endif
