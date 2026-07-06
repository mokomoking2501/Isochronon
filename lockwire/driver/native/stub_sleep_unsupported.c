#include "stub_common.h"

#if !defined(_WIN32) && !defined(__linux__) && !defined(__APPLE__) && !defined(__FreeBSD__)
MOONBIT_FFI_EXPORT
int32_t lockwire_native_sleep_until_micros(int64_t deadline_micros)
{
  (void)deadline_micros;
  lockwire_native_set_error(-3, "sleep_until_micros unsupported");
  return -3;
}
#endif
