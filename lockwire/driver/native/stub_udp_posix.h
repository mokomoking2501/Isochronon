/* Copyright (c) 2026 Lockwire contributors */
#ifndef LOCKWIRE_NATIVE_STUB_UDP_POSIX_H
#define LOCKWIRE_NATIVE_STUB_UDP_POSIX_H

/* POSIX-like UDP shared helper contract.
 * Public FFI ABI symbols stay in their owning *_posix_*.c files.
 * Unsupported non-Windows/non-POSIX native targets are mirrored in
 * stub_udp_unsupported.c.
 */

#include "stub_common.h"

#if defined(__linux__) || defined(__APPLE__) || defined(__FreeBSD__)

#include <netinet/in.h>
#include <stdint.h>

#define LOCKWIRE_MAX_UDP_HANDLES 32

void lockwire_native_udp_posix_fill_sockaddr(struct sockaddr_in *addr,
                                             const uint8_t *ip4, int32_t port);

int lockwire_native_udp_posix_handle_get(int fd);

int lockwire_native_udp_posix_handle_alloc(int socket_value);

void lockwire_native_udp_posix_handle_release(int fd);

#endif

#endif
