/* Copyright (c) 2026 Lockwire contributors */
#include "stub_raw_socket_linux.h"

#if defined(__linux__)

#include <sys/socket.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_send_packet(int32_t fd,
                                               moonbit_bytes_t frame)
{
  int socket_fd;
  int32_t len = (int32_t)Moonbit_array_length(frame);
  ssize_t sent;

  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  socket_fd = lockwire_native_raw_socket_handle_get(fd);
  if (socket_fd < 0)
  {
    return -1;
  }
  if (len < 14 || len > LOCKWIRE_RAW_SOCKET_MAX_FRAME_SIZE)
  {
    lockwire_native_set_error(-101, "invalid raw socket frame length");
    return -1;
  }
  sent = send(socket_fd, frame, (size_t)len, 0);
  if (sent < 0)
  {
    lockwire_native_raw_socket_set_errno_error(-102, "raw socket send failed");
    return -1;
  }
  return (int32_t)sent;
}

#endif
