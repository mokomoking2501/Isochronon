#include "stub_common.h"

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

MOONBIT_FFI_EXPORT
int64_t lockwire_native_highres_micros(void)
{
  LARGE_INTEGER frequency;
  LARGE_INTEGER counter;
  if (!QueryPerformanceFrequency(&frequency) ||
      !QueryPerformanceCounter(&counter) || frequency.QuadPart <= 0)
  {
    lockwire_native_set_error(-2, "QueryPerformanceCounter failed");
    return 0;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return (int64_t)(counter.QuadPart / frequency.QuadPart) * 1000000LL +
         (int64_t)((counter.QuadPart % frequency.QuadPart) * 1000000LL /
                   frequency.QuadPart);
}
#endif
