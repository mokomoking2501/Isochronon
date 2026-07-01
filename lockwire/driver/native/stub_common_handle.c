#include "stub_common.h"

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
