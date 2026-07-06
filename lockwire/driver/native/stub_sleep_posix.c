#include "stub_common.h"

#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)
#include <time.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_sleep_until_micros(int64_t deadline_micros)
{
#if defined(CLOCK_MONOTONIC) && defined(TIMER_ABSTIME)
  struct timespec ts;
  int rc;
  ts.tv_sec = (time_t)(deadline_micros / 1000000LL);
  ts.tv_nsec = (long)((deadline_micros % 1000000LL) * 1000L);
  if (ts.tv_nsec < 0)
  {
    ts.tv_sec -= 1;
    ts.tv_nsec += 1000000000L;
  }
  rc = clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &ts, NULL);
  if (rc != 0)
  {
    lockwire_native_set_error(-2, "clock_nanosleep failed");
    return -2;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
#else
  lockwire_native_set_error(-3, "absolute sleep unsupported");
  return -3;
#endif
}
#endif
