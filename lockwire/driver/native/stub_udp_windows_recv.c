/* Copyright (c) 2026 Lockwire contributors */
#include "stub_udp_windows.h"

#if defined(_WIN32)

#include <string.h>

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_udp_receive(int32_t fd, int32_t timeout_ms)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  lockwire_udp_socket_t s = lockwire_native_udp_windows_handle_get(fd);
  DWORD timeout = (DWORD)(timeout_ms < 0 ? 0 : timeout_ms);
  static char buffer[65536];
  struct lockwire_udp_sockaddr_in from;
  int from_len = (int)sizeof(from);
  int rc;
  if (s == LOCKWIRE_UDP_INVALID_SOCKET)
  {
    lockwire_native_set_error(-25, "invalid udp handle");
    return moonbit_make_bytes(0, 0);
  }
  lockwire_udp_windows_setsockopt(s, LOCKWIRE_UDP_SOL_SOCKET,
                                  LOCKWIRE_UDP_SO_RCVTIMEO,
                                  (const char *)&timeout,
                                  (int)sizeof(timeout));
  rc = lockwire_udp_windows_recvfrom(s, buffer, (int)sizeof(buffer), 0, &from,
                                     &from_len);
  if (rc > 0)
  {
    moonbit_bytes_t bytes = moonbit_make_bytes(rc, 0);
    memcpy(bytes, buffer, (size_t)rc);
    return bytes;
  }
  if (rc == 0)
  {
    return moonbit_make_bytes(0, 0);
  }
  {
    int werr = lockwire_udp_windows_WSAGetLastError
                   ? lockwire_udp_windows_WSAGetLastError()
                   : 0;
    if (werr == LOCKWIRE_UDP_WSAETIMEDOUT)
    {
      lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
      return moonbit_make_bytes(0, 0);
    }
  }
  lockwire_native_set_error(-27, "udp receive failed");
  return moonbit_make_bytes(0, 0);
}

#endif
