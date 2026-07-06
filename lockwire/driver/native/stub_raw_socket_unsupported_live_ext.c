/* Copyright (c) 2026 Lockwire contributors */
#include "stub_raw_socket_linux.h"

#if !defined(__linux__)
#include "stub_common.h"

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_local_mac(const char *name)
{
  (void)name;
  lockwire_native_set_error(-3,
                            "raw socket local_mac unsupported on this platform");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_raw_socket_last_capture_micros(void)
{
  lockwire_native_set_error(-3, "raw socket last_capture_micros unsupported");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_set_nonblock(int32_t fd, int32_t enable)
{
  (void)fd;
  (void)enable;
  lockwire_native_set_error(-3,
                            "raw socket set_nonblock unsupported on this platform");
  return -1;
}
#endif
