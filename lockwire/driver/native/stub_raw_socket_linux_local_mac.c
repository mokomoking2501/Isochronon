/* Copyright (c) 2026 Lockwire contributors */
#include "stub_raw_socket_linux.h"

#if defined(__linux__)

#include <ctype.h>
#include <stdio.h>
#include <string.h>

/* Read the NIC MAC from /sys/class/net/<iface>/address ("aa:bb:cc:dd:ee:ff").
 * Returns a 6-byte buffer or an empty buffer if the interface is not found. */
MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_local_mac(const char *name)
{
  char iface[256] = {0};
  char path[512];
  char line[64];
  unsigned char mac[6];
  FILE *fp;
  int parsed;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (!lockwire_native_raw_socket_copy_interface_name(name, iface,
                                                       sizeof(iface)))
  {
    lockwire_native_set_error(-105, "invalid raw socket local_mac name");
    return moonbit_make_bytes(0, 0);
  }
  if (snprintf(path, sizeof(path), "/sys/class/net/%s/address", iface) >=
      (int)sizeof(path))
  {
    lockwire_native_set_error(-106, "raw socket local_mac path too long");
    return moonbit_make_bytes(0, 0);
  }
  fp = fopen(path, "r");
  if (!fp)
  {
    lockwire_native_set_error(-107, "raw socket MAC sysfs entry not found");
    return moonbit_make_bytes(0, 0);
  }
  parsed = fscanf(fp, "%hhx:%hhx:%hhx:%hhx:%hhx:%hhx", &mac[0], &mac[1],
                  &mac[2], &mac[3], &mac[4], &mac[5]);
  fclose(fp);
  if (parsed != 6)
  {
    lockwire_native_set_error(-108, "raw socket MAC parse failed");
    return moonbit_make_bytes(0, 0);
  }
  {
    moonbit_bytes_t bytes = moonbit_make_bytes(6, 0);
    memcpy(bytes, mac, 6);
    return bytes;
  }
}

#endif
