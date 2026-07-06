#include "stub_common.h"

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

MOONBIT_FFI_EXPORT
int64_t lockwire_native_monotonic_millis(void)
{
  ULONGLONG ticks = GetTickCount64();
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return (int64_t)ticks;
}
#endif
