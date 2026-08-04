#include "stub_npcap_windows.h"

#if !defined(_WIN32)
#include "stub_common.h"

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_reobserve_binding(
    const char *name, const char *guid, const char *luid_text,
    int32_t interface_index, const char *current_mac,
    const char *permanent_mac, int32_t physical_medium,
    int32_t media_connect_state, int64_t transmit_speed_bps,
    int64_t receive_speed_bps)
{
  (void)name;
  (void)guid;
  (void)luid_text;
  (void)interface_index;
  (void)current_mac;
  (void)permanent_mac;
  (void)physical_medium;
  (void)media_connect_state;
  (void)transmit_speed_bps;
  (void)receive_speed_bps;
  lockwire_native_set_error(-3, "Npcap re-observation unsupported");
  return -3;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_observe_binding(const char *name)
{
  (void)name;
  lockwire_native_set_error(-3, "Npcap observation unsupported");
  return moonbit_make_bytes(0, 0);
}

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
