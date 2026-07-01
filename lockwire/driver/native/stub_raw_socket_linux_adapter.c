/* Copyright (c) 2026 Lockwire contributors */
#include "stub_raw_socket_linux.h"

#if defined(__linux__)

#include <errno.h>
#include <linux/if_ether.h>
#include <linux/if_packet.h>
#include <net/if.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <unistd.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_adapter_implemented(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_open(const char *name, int32_t ethertype,
                                        int32_t promiscuous,
                                        int32_t timeout_ms)
{
  char ifname[IFNAMSIZ];
  unsigned int ifindex;
  int socket_fd;
  int handle;
  struct sockaddr_ll addr;
  struct timeval tv;

  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (!lockwire_native_raw_socket_copy_interface_name(name, ifname, sizeof(ifname)))
  {
    lockwire_native_set_error(-91, "invalid raw socket interface name");
    return -1;
  }
  if (ethertype < 0 || ethertype > 0xffff)
  {
    lockwire_native_set_error(-92, "invalid raw socket ethertype");
    return -1;
  }
  if (timeout_ms < 0)
  {
    lockwire_native_set_error(-93, "invalid raw socket timeout");
    return -1;
  }
  ifindex = if_nametoindex(ifname);
  if (ifindex == 0)
  {
    lockwire_native_set_error(-94, "raw socket interface not found");
    return -1;
  }
  socket_fd = socket(AF_PACKET, SOCK_RAW,
                     lockwire_native_u16_to_network(ethertype));
  if (socket_fd < 0)
  {
    lockwire_native_raw_socket_set_errno_error(-96, "raw socket open failed");
    return -1;
  }
  tv.tv_sec = timeout_ms / 1000;
  tv.tv_usec = (timeout_ms % 1000) * 1000;
  if (setsockopt(socket_fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv)) != 0)
  {
    lockwire_native_raw_socket_set_errno_error(-97,
                                               "raw socket timeout setup failed");
    close(socket_fd);
    return -1;
  }
  memset(&addr, 0, sizeof(addr));
  addr.sll_family = AF_PACKET;
  addr.sll_protocol = lockwire_native_u16_to_network(ethertype);
  addr.sll_ifindex = (int)ifindex;
  if (bind(socket_fd, (struct sockaddr *)&addr, sizeof(addr)) != 0)
  {
    lockwire_native_raw_socket_set_errno_error(-98, "raw socket bind failed");
    close(socket_fd);
    return -1;
  }
  if (promiscuous)
  {
    struct packet_mreq mreq;
    memset(&mreq, 0, sizeof(mreq));
    mreq.mr_ifindex = (int)ifindex;
    mreq.mr_type = PACKET_MR_PROMISC;
    if (setsockopt(socket_fd, SOL_PACKET, PACKET_ADD_MEMBERSHIP, &mreq,
                   sizeof(mreq)) != 0)
    {
      lockwire_native_raw_socket_set_errno_error(-99,
                                                "raw socket promiscuous setup failed");
      close(socket_fd);
      return -1;
    }
  }
  handle = lockwire_native_raw_socket_handle_alloc(socket_fd);
  if (handle < 0)
  {
    lockwire_native_set_error(-100, "raw socket handle table full");
    close(socket_fd);
    return -1;
  }
  return handle;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_close(int32_t fd)
{
  int socket_fd;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  socket_fd = lockwire_native_raw_socket_handle_get(fd);
  if (socket_fd < 0)
  {
    return -1;
  }
  if (close(socket_fd) != 0)
  {
    lockwire_native_raw_socket_set_errno_error(-105, "raw socket close failed");
    return -1;
  }
  lockwire_native_raw_socket_handle_release(fd);
  return 0;
}

#endif
