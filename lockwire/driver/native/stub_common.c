#include "stub_common.h"

#include <string.h>

static int32_t g_last_error_code = LOCKWIRE_NATIVE_OK;
static char g_last_error_message[512] = "ok";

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

int lockwire_native_handle_alloc(int *used, int max_handles)
{
  int i;
  for (i = 0; i < max_handles; i++)
  {
    if (!used[i])
    {
      used[i] = 1;
      return i;
    }
  }
  return -1;
}

int lockwire_native_handle_is_valid(const int *used, int max_handles, int fd)
{
  return fd >= 0 && fd < max_handles && used[fd];
}

uint16_t lockwire_native_u16_to_network(int32_t value)
{
  uint16_t normalized = (uint16_t)(value & 0xffff);
  return (uint16_t)(((normalized & 0xff) << 8) | ((normalized >> 8) & 0xff));
}

uint16_t lockwire_native_u16_from_network(uint16_t value)
{
  return (uint16_t)(((value & 0xff) << 8) | ((value >> 8) & 0xff));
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
