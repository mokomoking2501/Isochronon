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
                                        int32_t timeout_ms)
{
  (void)name;
  (void)snaplen;
  (void)promiscuous;
  (void)timeout_ms;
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
                                                  int32_t timeout_ms)
{
  (void)fd;
  (void)timeout_ms;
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
