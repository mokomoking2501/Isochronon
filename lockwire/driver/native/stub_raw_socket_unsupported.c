/* Copyright (c) 2026 Lockwire contributors */
#include "stub_common.h"

#if !defined(__linux__)

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_adapter_implemented(void)
{
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_list_interfaces_text(void)
{
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_open(const char *name, int32_t ethertype,
                                        int32_t promiscuous,
                                        int32_t timeout_ms)
{
  (void)name;
  (void)ethertype;
  (void)promiscuous;
  (void)timeout_ms;
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_send_packet(int32_t fd, moonbit_bytes_t frame)
{
  (void)fd;
  (void)frame;
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return -1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_capture_one(int32_t fd,
                                                       int32_t timeout_ms)
{
  (void)fd;
  (void)timeout_ms;
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_close(int32_t fd)
{
  (void)fd;
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return -1;
}

#endif
