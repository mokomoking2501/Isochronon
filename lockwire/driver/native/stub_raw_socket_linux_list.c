/* Copyright (c) 2026 Lockwire contributors */
#include "stub_raw_socket_linux.h"

#if defined(__linux__)

#include <net/if.h>
#include <stdio.h>
#include <string.h>

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_list_interfaces_text(void)
{
  struct if_nameindex *interfaces = if_nameindex();
  struct if_nameindex *cursor;
  char listing[8192] = {0};
  size_t used = 0;
  if (interfaces == NULL)
  {
    lockwire_native_set_error(-90, "raw socket interface listing failed");
    return moonbit_make_bytes(0, 0);
  }
  for (cursor = interfaces; cursor->if_index != 0 || cursor->if_name != NULL;
       cursor++)
  {
    char line[256];
    int written = snprintf(line, sizeof(line), "%s\tindex=%u\n",
                           cursor->if_name, cursor->if_index);
    if (written <= 0)
       continue;
    if (used + (size_t)written >= sizeof(listing))
    {
      break;
    }
    memcpy(listing + used, line, (size_t)written);
    used += (size_t)written;
  }
  if_freenameindex(interfaces);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  {
    moonbit_bytes_t bytes = moonbit_make_bytes((int32_t)used, 0);
    memcpy(bytes, listing, used);
    return bytes;
  }
}

#endif
