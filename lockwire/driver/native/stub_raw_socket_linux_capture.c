/* Copyright (c) 2026 Lockwire contributors */
#include "stub_raw_socket_linux.h"

#if defined(__linux__)

#include <errno.h>
#include <poll.h>
#include <string.h>
#include <sys/socket.h>
#include <time.h>

/* Side-channel for the receive timestamp of the last capture_one call.
 * Recorded with CLOCK_MONOTONIC_RAW at the moment a frame is captured. */
int64_t g_lockwire_raw_socket_last_capture_micros = 0;

static int64_t now_monotonic_micros(void)
{
#if defined(CLOCK_MONOTONIC_RAW)
  struct timespec ts;
  if (clock_gettime(CLOCK_MONOTONIC_RAW, &ts) == 0)
  {
    return (int64_t)ts.tv_sec * 1000000LL + (int64_t)(ts.tv_nsec / 1000L);
  }
#endif
  return 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_capture_one(int32_t fd,
                                                       int32_t timeout_ms)
{
  int socket_fd;
  struct pollfd pfd;
  unsigned char buffer[LOCKWIRE_RAW_SOCKET_MAX_FRAME_SIZE];
  int ready;
  ssize_t captured;

  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  socket_fd = lockwire_native_raw_socket_handle_get(fd);
  if (socket_fd < 0)
  {
    return moonbit_make_bytes(0, 0);
  }
  if (timeout_ms < 0)
  {
    lockwire_native_set_error(-93, "invalid raw socket timeout");
    return moonbit_make_bytes(0, 0);
  }
  pfd.fd = socket_fd;
  pfd.events = POLLIN;
  pfd.revents = 0;
  ready = poll(&pfd, 1, timeout_ms);
  if (ready == 0)
  {
    lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
    return moonbit_make_bytes(0, 0);
  }
  if (ready < 0)
  {
    lockwire_native_raw_socket_set_errno_error(-103, "raw socket poll failed");
    return moonbit_make_bytes(0, 0);
  }
  captured = recv(socket_fd, buffer, sizeof(buffer), 0);
  if (captured > 0)
  {
    moonbit_bytes_t bytes = moonbit_make_bytes((int32_t)captured, 0);
    memcpy(bytes, buffer, (size_t)captured);
    g_lockwire_raw_socket_last_capture_micros = now_monotonic_micros();
    return bytes;
  }
  if (captured == 0)
  {
    lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
    return moonbit_make_bytes(0, 0);
  }
  if (errno == EAGAIN || errno == EWOULDBLOCK)
  {
    lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
    return moonbit_make_bytes(0, 0);
  }
  lockwire_native_raw_socket_set_errno_error(-104, "raw socket receive failed");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_raw_socket_last_capture_micros(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return g_lockwire_raw_socket_last_capture_micros;
}

#endif
