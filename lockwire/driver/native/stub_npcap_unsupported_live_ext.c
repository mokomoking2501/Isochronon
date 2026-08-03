#include "stub_npcap_windows.h"

#if !defined(_WIN32)
#include "stub_common.h"

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_local_mac(const char *name)
{
  (void)name;
  lockwire_native_set_error(-3, "npcap local_mac unsupported on this platform");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_npcap_last_capture_micros(int32_t fd)
{
  (void)fd;
  lockwire_native_set_error(-3, "npcap last_capture_micros unsupported");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_last_original_length(int32_t fd)
{
  (void)fd;
  lockwire_native_set_error(-3, "npcap last_original_length unsupported");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_last_direction(int32_t fd)
{
  (void)fd;
  lockwire_native_set_error(-3, "npcap last_direction unsupported");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_set_nonblock(int32_t fd, int32_t enable)
{
  (void)fd;
  (void)enable;
  lockwire_native_set_error(-3, "npcap set_nonblock unsupported on this platform");
  return -1;
}
#endif
