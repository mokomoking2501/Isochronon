#include "stub_common.h"

#if !defined(_WIN32)

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_probe_implemented(void)
{
  lockwire_native_set_error(-30, "Npcap probe is only available on Windows");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_runtime_available(void)
{
  lockwire_native_set_error(-30, "Npcap runtime is only available on Windows");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_configure_resolved_loader(
    const char *wpcap_path, const char *wpcap_digest, const char *packet_path,
    const char *packet_digest)
{
  (void)wpcap_path;
  (void)wpcap_digest;
  (void)packet_path;
  (void)packet_digest;
  lockwire_native_set_error(-30, "Npcap loader is only available on Windows");
  return 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_list_interfaces_text(void)
{
  lockwire_native_set_error(-30, "Npcap listing is only available on Windows");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_live_adapter_implemented(void)
{
  lockwire_native_set_error(-30,
                            "Npcap live adapter is only available on Windows");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_open_live(const char *name, int32_t snaplen,
                                        int32_t promiscuous,
                                        int32_t timeout_ms,
                                        int32_t buffer_octets,
                                        int32_t immediate_mode,
                                        int32_t timestamp_type,
                                        const char *wpcap_path,
                                        const char *wpcap_sha256,
                                        const char *packet_path,
                                        const char *packet_sha256,
                                        const char *interface_guid,
                                        const char *interface_luid,
                                        int32_t interface_index,
                                        const char *current_mac,
                                        const char *permanent_mac,
                                        int32_t physical_medium,
                                        int32_t media_connect_state,
                                        int64_t transmit_speed_bps,
                                        int64_t receive_speed_bps)
{
  (void)name;
  (void)snaplen;
  (void)promiscuous;
  (void)timeout_ms;
  (void)buffer_octets;
  (void)immediate_mode;
  (void)timestamp_type;
  (void)wpcap_path;
  (void)wpcap_sha256;
  (void)packet_path;
  (void)packet_sha256;
  (void)interface_guid;
  (void)interface_luid;
  (void)interface_index;
  (void)current_mac;
  (void)permanent_mac;
  (void)physical_medium;
  (void)media_connect_state;
  (void)transmit_speed_bps;
  (void)receive_speed_bps;
  lockwire_native_set_error(-30,
                            "Npcap live adapter is only available on Windows");
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_send_packet(int32_t fd, moonbit_bytes_t frame)
{
  (void)fd;
  (void)frame;
  lockwire_native_set_error(-30,
                            "Npcap live adapter is only available on Windows");
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_set_filter(int32_t fd, const char *expression,
                                         int32_t optimize, int32_t netmask)
{
  (void)fd;
  (void)expression;
  (void)optimize;
  (void)netmask;
  lockwire_native_set_error(-30,
                            "Npcap live adapter is only available on Windows");
  return -1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_capture_one(int32_t fd,
                                                  int64_t deadline_micros)
{
  (void)fd;
  (void)deadline_micros;
  lockwire_native_set_error(-30,
                            "Npcap live adapter is only available on Windows");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_close_live(int32_t fd)
{
  (void)fd;
  lockwire_native_set_error(-30,
                            "Npcap live adapter is only available on Windows");
  return -1;
}

#endif
