/* Copyright (c) 2026 Lockwire contributors */
#include "stub_udp_posix.h"

#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)

#include <errno.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/types.h>

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_udp_receive(int32_t fd, int32_t timeout_ms)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  int s = lockwire_native_udp_posix_handle_get(fd);
  struct timeval tv;
  static char buffer[65536];
  ssize_t rc;
  if (s < 0)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return moonbit_make_bytes(0, 0);
  }
  tv.tv_sec = timeout_ms < 0 ? 0 : timeout_ms / 1000;
  tv.tv_usec = timeout_ms < 0 ? 0 : (timeout_ms % 1000) * 1000;
  setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
  rc = recvfrom(s, buffer, sizeof(buffer), 0, NULL, NULL);
  if (rc > 0)
  {
    moonbit_bytes_t bytes = moonbit_make_bytes((int32_t)rc, 0);
    memcpy(bytes, buffer, (size_t)rc);
    return bytes;
  }
  if (rc == 0)
  {
    return moonbit_make_bytes(0, 0);
  }
  if (errno == EAGAIN || errno == EWOULDBLOCK)
  {
    lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
    return moonbit_make_bytes(0, 0);
  }
  lockwire_native_set_error(-27, "udp receive failed");
  return moonbit_make_bytes(0, 0);
}

#endif
