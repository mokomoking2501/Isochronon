#include "stub_common.h"

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>

/* Windows realtime thread affinity + priority wrapper.
 * mask: CPU affinity bitmask (bit n set => allow CPU n).
 * priority: Win32 thread priority constant (16..31 for realtime class).
 * Returns 0 on success, negative on failure. Non-Windows targets return -3.
 */
MOONBIT_FFI_EXPORT
int32_t lockwire_native_win_rt_set_affinity(uint32_t mask, int32_t priority)
{
  HANDLE thread = GetCurrentThread();
  DWORD_PTR prev = SetThreadAffinityMask(thread, (DWORD_PTR)mask);
  if (prev == 0)
  {
    lockwire_native_set_error(-81, "SetThreadAffinityMask failed");
    return -81;
  }
  if (priority != 0)
  {
    if (!SetThreadPriority(thread, priority))
    {
      lockwire_native_set_error(-82, "SetThreadPriority failed");
      return -82;
    }
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_win_rt_supported(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}
#endif
