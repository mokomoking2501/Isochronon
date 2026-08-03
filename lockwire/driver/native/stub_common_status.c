#include "stub_common.h"

#include <string.h>

#if defined(_MSC_VER)
#define LOCKWIRE_THREAD_LOCAL __declspec(thread)
#else
#define LOCKWIRE_THREAD_LOCAL _Thread_local
#endif

static LOCKWIRE_THREAD_LOCAL int32_t g_last_error_code = LOCKWIRE_NATIVE_OK;
static LOCKWIRE_THREAD_LOCAL char g_last_error_message[512] = "ok";

void lockwire_native_set_error(int32_t code, const char *message)
{
  g_last_error_code = code;
  if (message == NULL)
  {
    g_last_error_message[0] = '\0';
    return;
  }
  strncpy(g_last_error_message, message, sizeof(g_last_error_message) - 1);
  g_last_error_message[sizeof(g_last_error_message) - 1] = '\0';
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_stub_version(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_last_error_code(void)
{
  return g_last_error_code;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_last_error_message(void)
{
  int32_t len = (int32_t)strlen(g_last_error_message);
  moonbit_bytes_t bytes = moonbit_make_bytes(len, 0);
  memcpy(bytes, g_last_error_message, len);
  return bytes;
}
