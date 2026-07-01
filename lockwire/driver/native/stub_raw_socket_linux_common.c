/* Copyright (c) 2026 Lockwire contributors */
#include "stub_raw_socket_linux.h"

#if defined(__linux__)

#include <errno.h>
#include <string.h>

static int g_raw_socket_fds[LOCKWIRE_MAX_RAW_SOCKET_HANDLES];
static int g_raw_socket_used[LOCKWIRE_MAX_RAW_SOCKET_HANDLES];

int lockwire_native_raw_socket_handle_get(int fd)
{
  if (!lockwire_native_handle_is_valid(g_raw_socket_used,
                                       LOCKWIRE_MAX_RAW_SOCKET_HANDLES, fd))
  {
    lockwire_native_set_error(-95, "invalid raw socket handle");
    return -1;
  }
  return g_raw_socket_fds[fd];
}

int lockwire_native_raw_socket_handle_alloc(int socket_fd)
{
  int fd = lockwire_native_handle_alloc(g_raw_socket_used,
                                        LOCKWIRE_MAX_RAW_SOCKET_HANDLES);
  if (fd >= 0)
  {
    g_raw_socket_fds[fd] = socket_fd;
  }
  return fd;
}

int lockwire_native_raw_socket_copy_interface_name(const char *name, char *out,
                                                  size_t capacity)
{
  uint32_t len;
  if (name == NULL || capacity == 0)
  {
    return 0;
  }
  len = Moonbit_array_length((uint8_t *)name);
  if (len == 0 || len >= capacity)
  {
    return 0;
  }
  memcpy(out, name, (size_t)len);
  out[len] = '\0';
  return 1;
}

void lockwire_native_raw_socket_set_errno_error(int32_t code, const char *fallback)
{
  const char *message = strerror(errno);
  lockwire_native_set_error(code, message == NULL ? fallback : message);
}

void lockwire_native_raw_socket_handle_release(int fd)
{
  g_raw_socket_fds[fd] = 0;
  g_raw_socket_used[fd] = 0;
}

#endif
