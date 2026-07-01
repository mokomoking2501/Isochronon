/* Copyright (c) 2026 Lockwire contributors */
#ifndef LOCKWIRE_NATIVE_STUB_UDP_WINDOWS_H
#define LOCKWIRE_NATIVE_STUB_UDP_WINDOWS_H

/* Windows-only UDP shared helper contract.
 * Public FFI ABI symbols stay in their owning *_windows_*.c files.
 * This header centralizes Winsock dynamic symbols, socket handle state,
 * sockaddr construction, and platform constants for adapter/send/recv split.
 */

#include "stub_common.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>

#define LOCKWIRE_MAX_UDP_HANDLES 32
#define LOCKWIRE_UDP_INVALID_SOCKET (~(lockwire_udp_socket_t)0)
#define LOCKWIRE_UDP_AF_INET 2
#define LOCKWIRE_UDP_SOCK_DGRAM 2
#define LOCKWIRE_UDP_SOL_SOCKET 0xffff
#define LOCKWIRE_UDP_SO_RCVTIMEO 0x1006
#define LOCKWIRE_UDP_SO_BROADCAST 0x0020
#define LOCKWIRE_UDP_WSAETIMEDOUT 10060

typedef uintptr_t lockwire_udp_socket_t;

struct lockwire_udp_sockaddr_in
{
  short sin_family;
  unsigned short sin_port;
  unsigned int sin_addr;
  char sin_zero[8];
};

typedef int(WINAPI *lockwire_udp_WSAStartup_t)(WORD, void *);
typedef lockwire_udp_socket_t(WINAPI *lockwire_udp_socket_fn_t)(int, int, int);
typedef int(WINAPI *lockwire_udp_bind_fn_t)(
    lockwire_udp_socket_t, const struct lockwire_udp_sockaddr_in *, int);
typedef int(WINAPI *lockwire_udp_sendto_fn_t)(
    lockwire_udp_socket_t, const char *, int, int,
    const struct lockwire_udp_sockaddr_in *, int);
typedef int(WINAPI *lockwire_udp_recvfrom_fn_t)(
    lockwire_udp_socket_t, char *, int, int, struct lockwire_udp_sockaddr_in *,
    int *);
typedef int(WINAPI *lockwire_udp_setsockopt_fn_t)(lockwire_udp_socket_t, int,
                                                  int, const char *, int);
typedef int(WINAPI *lockwire_udp_getsockname_fn_t)(
    lockwire_udp_socket_t, struct lockwire_udp_sockaddr_in *, int *);
typedef int(WINAPI *lockwire_udp_closesocket_fn_t)(lockwire_udp_socket_t);
typedef int(WINAPI *lockwire_udp_WSAGetLastError_t)(void);

extern lockwire_udp_socket_fn_t lockwire_udp_windows_socket;
extern lockwire_udp_bind_fn_t lockwire_udp_windows_bind;
extern lockwire_udp_sendto_fn_t lockwire_udp_windows_sendto;
extern lockwire_udp_recvfrom_fn_t lockwire_udp_windows_recvfrom;
extern lockwire_udp_setsockopt_fn_t lockwire_udp_windows_setsockopt;
extern lockwire_udp_getsockname_fn_t lockwire_udp_windows_getsockname;
extern lockwire_udp_closesocket_fn_t lockwire_udp_windows_closesocket;
extern lockwire_udp_WSAGetLastError_t lockwire_udp_windows_WSAGetLastError;

int lockwire_native_udp_windows_ensure(void);

void lockwire_native_udp_windows_fill_sockaddr(
    struct lockwire_udp_sockaddr_in *addr, const uint8_t *ip4, int32_t port);

lockwire_udp_socket_t lockwire_native_udp_windows_handle_get(int fd);

int lockwire_native_udp_windows_handle_alloc(lockwire_udp_socket_t socket_value);

void lockwire_native_udp_windows_handle_release(int fd);

#endif

#endif
