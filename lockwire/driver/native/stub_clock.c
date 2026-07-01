#include "stub_common.h"

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#elif defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
#include <time.h>
#endif

MOONBIT_FFI_EXPORT
int64_t lockwire_native_highres_micros(void)
{
#if defined(_WIN32)
  LARGE_INTEGER frequency;
  LARGE_INTEGER counter;
  if (!QueryPerformanceFrequency(&frequency) ||
      !QueryPerformanceCounter(&counter) || frequency.QuadPart <= 0)
  {
    lockwire_native_set_error(-2, "QueryPerformanceCounter failed");
    return 0;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return (int64_t)((counter.QuadPart * 1000000LL) / frequency.QuadPart);
#elif defined(CLOCK_MONOTONIC_RAW)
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
