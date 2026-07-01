/* Copyright (c) 2026 Lockwire contributors */
#include "stub_common.h"

#if !defined(__linux__)

#define LOCKWIRE_RAW_SOCKET_UNSUPPORTED_ERROR (-90)

static void raw_socket_unsupported_error(void)
{
  lockwire_native_set_error(LOCKWIRE_RAW_SOCKET_UNSUPPORTED_ERROR,
                            "Linux raw socket adapter is only available on Linux");
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_adapter_implemented(void)
{
  raw_socket_unsupported_error();
  return 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_list_interfaces_text(void)
{
  raw_socket_unsupported_error();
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
  raw_socket_unsupported_error();
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_send_packet(int32_t fd, moonbit_bytes_t frame)
{
  (void)fd;
  (void)frame;
  raw_socket_unsupported_error();
  return -1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_capture_one(int32_t fd,
                                                       int32_t timeout_ms)
{
  (void)fd;
  (void)timeout_ms;
  raw_socket_unsupported_error();
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_close(int32_t fd)
{
  (void)fd;
  raw_socket_unsupported_error();
  return -1;
}

#endif
