/* Copyright (c) 2026 Lockwire contributors */
#include "stub_raw_socket_linux.h"

#if defined(__linux__)

#include <errno.h>
#include <fcntl.h>

/* Toggle non-blocking mode on an already-open raw socket fd. */
MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_set_nonblock(int32_t fd, int32_t enable)
{
  int socket_fd;
  int flags;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  socket_fd = lockwire_native_raw_socket_handle_get(fd);
  if (socket_fd < 0)
  {
    return -1;
  }
  flags = fcntl(socket_fd, F_GETFL, 0);
  if (flags < 0)
  {
    lockwire_native_raw_socket_set_errno_error(-109,
                                               "raw socket F_GETFL failed");
    return -1;
  }
  if (enable)
  {
    flags |= O_NONBLOCK;
  }
  else
  {
    flags &= ~O_NONBLOCK;
  }
  if (fcntl(socket_fd, F_SETFL, flags) < 0)
  {
    lockwire_native_raw_socket_set_errno_error(-110,
                                               "raw socket F_SETFL failed");
    return -1;
  }
  return 0;
}

#endif
