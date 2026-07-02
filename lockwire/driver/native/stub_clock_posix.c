#include "stub_common.h"

#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
#include <time.h>

MOONBIT_FFI_EXPORT
int64_t lockwire_native_highres_micros(void)
{
#if defined(CLOCK_MONOTONIC_RAW)
  struct timespec ts;
  if (clock_gettime(CLOCK_MONOTONIC_RAW, &ts) != 0)
  {
    lockwire_native_set_error(-2, "clock_gettime failed");
    return 0;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return (int64_t)ts.tv_sec * 1000000LL + (int64_t)(ts.tv_nsec / 1000L);
#elif defined(CLOCK_MONOTONIC)
  struct timespec ts;
  if (clock_gettime(CLOCK_MONOTONIC, &ts) != 0)
  {
    lockwire_native_set_error(-2, "clock_gettime failed");
    return 0;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return (int64_t)ts.tv_sec * 1000000LL + (int64_t)(ts.tv_nsec / 1000L);
#else
  lockwire_native_set_error(-2, "high resolution clock unavailable");
  return 0;
#endif
}
#endif
