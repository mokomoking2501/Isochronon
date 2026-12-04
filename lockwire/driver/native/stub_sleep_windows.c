#include "stub_common.h"

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

/* 计数换算成微秒：先整除再算余数，与 stub_clock_windows.c 同一写法。
 * 直接 counter * 1000000 在 10 MHz 计数下开机约 10.7 天后溢出成负数，
 * 剩余时间变成极大正数，sleep_until_micros 就再也不返回。 */
static int64_t lockwire_native_qpc_to_micros(LARGE_INTEGER counter,
                                             LARGE_INTEGER frequency)
{
  return (int64_t)(counter.QuadPart / frequency.QuadPart) * 1000000LL +
         (int64_t)((counter.QuadPart % frequency.QuadPart) * 1000000LL /
                   frequency.QuadPart);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_sleep_until_micros(int64_t deadline_micros)
{
  LARGE_INTEGER frequency;
  LARGE_INTEGER counter;
  int64_t now_micros;
  int64_t delta_micros;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (!QueryPerformanceFrequency(&frequency) || frequency.QuadPart <= 0)
  {
    lockwire_native_set_error(-2, "QueryPerformanceFrequency failed");
    return -2;
  }
  if (!QueryPerformanceCounter(&counter))
  {
    lockwire_native_set_error(-2, "QueryPerformanceCounter failed");
    return -2;
  }
  now_micros = lockwire_native_qpc_to_micros(counter, frequency);
  delta_micros = deadline_micros - now_micros;
  if (delta_micros <= 0)
  {
    return 0;
  }
  /* Coarse sleep in 1 ms slices to avoid oversleep, then spin the tail. */
  while (delta_micros > 1500)
  {
    Sleep(1);
    if (!QueryPerformanceCounter(&counter))
    {
      lockwire_native_set_error(-2, "QueryPerformanceCounter failed");
      return -2;
    }
    now_micros = lockwire_native_qpc_to_micros(counter, frequency);
    delta_micros = deadline_micros - now_micros;
  }
  while (delta_micros > 0)
  {
    if (!QueryPerformanceCounter(&counter))
    {
      lockwire_native_set_error(-2, "QueryPerformanceCounter failed");
      return -2;
    }
    now_micros = lockwire_native_qpc_to_micros(counter, frequency);
    delta_micros = deadline_micros - now_micros;
  }
  return 0;
}
#endif
