#include "stub_common.h"

#if !defined(_WIN32) && !defined(__linux__) && !defined(__APPLE__) && !defined(__FreeBSD__)
MOONBIT_FFI_EXPORT
int64_t lockwire_native_highres_micros(void)
{
  lockwire_native_set_error(-2, "high resolution clock unavailable");
  return 0;
}
#endif
