/* Copyright (c) 2026 Lockwire contributors */
#ifndef LOCKWIRE_NATIVE_STUB_RAW_SOCKET_LINUX_H
#define LOCKWIRE_NATIVE_STUB_RAW_SOCKET_LINUX_H

/* Linux-only raw socket FFI ABI declarations.
 * Linux-only implementation lives in *_linux_*.c and exports:
 * - adapter/close/open/send/capture interface
 * - interface listing helper
 * - internal handle + error helpers for shared state reuse
 * Non-Linux entry points are intentionally stubbed in
 * stub_raw_socket_unsupported.c and must preserve this contract:
 * same symbol set, same return/error shape, no live I/O side effects.
 */

#include "stub_common.h"

#include <stddef.h>
#include <stdint.h>

#define LOCKWIRE_MAX_RAW_SOCKET_HANDLES 32
#define LOCKWIRE_RAW_SOCKET_MAX_FRAME_SIZE 65535

int lockwire_native_raw_socket_handle_get(int fd);

int lockwire_native_raw_socket_handle_alloc(int socket_fd);

int lockwire_native_raw_socket_copy_interface_name(const char *name, char *out,
                                                  size_t capacity);

void lockwire_native_raw_socket_set_errno_error(int32_t code,
                                               const char *fallback);

void lockwire_native_raw_socket_handle_release(int fd);

#endif
