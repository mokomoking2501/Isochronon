#include "stub_common.h"

#if !defined(_WIN32)
MOONBIT_FFI_EXPORT
int32_t lockwire_native_win_rt_set_affinity(uint32_t mask, int32_t priority)
{
  (void)mask;
  (void)priority;
  lockwire_native_set_error(-3, "win_rt affinity unsupported on this platform");
  return -3;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_win_rt_supported(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
}
#endif
