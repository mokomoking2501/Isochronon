#include "stub_common.h"

#if defined(__linux__)

#include <errno.h>
#include <linux/if_ether.h>
#include <linux/if_packet.h>
#include <net/if.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <unistd.h>

#define LOCKWIRE_MAX_RAW_SOCKET_HANDLES 32
#define LOCKWIRE_RAW_SOCKET_MAX_FRAME_SIZE 65535

static int g_raw_socket_fds[LOCKWIRE_MAX_RAW_SOCKET_HANDLES];
static int g_raw_socket_used[LOCKWIRE_MAX_RAW_SOCKET_HANDLES];

static int raw_socket_handle_get(int fd)
{
  if (!lockwire_native_handle_is_valid(g_raw_socket_used,
                                       LOCKWIRE_MAX_RAW_SOCKET_HANDLES, fd))
  {
    lockwire_native_set_error(-95, "invalid raw socket handle");
    return -1;
  }
  return g_raw_socket_fds[fd];
}

static int raw_socket_handle_alloc(int socket_fd)
{
  int fd = lockwire_native_handle_alloc(g_raw_socket_used,
                                        LOCKWIRE_MAX_RAW_SOCKET_HANDLES);
  if (fd >= 0)
  {
    g_raw_socket_fds[fd] = socket_fd;
  }
  return fd;
}

static int raw_socket_copy_interface_name(const char *name, char *out,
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
  memcpy(out, name, len);
  out[len] = '\0';
  return 1;
}

static void raw_socket_set_errno_error(int32_t code, const char *fallback)
{
  const char *message = strerror(errno);
  lockwire_native_set_error(code, message == NULL ? fallback : message);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_adapter_implemented(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_list_interfaces_text(void)
{
  struct if_nameindex *interfaces = if_nameindex();
  struct if_nameindex *cursor;
  char listing[8192] = {0};
  size_t used = 0;
  if (interfaces == NULL)
  {
    raw_socket_set_errno_error(-90, "raw socket interface listing failed");
    return moonbit_make_bytes(0, 0);
  }
  for (cursor = interfaces; cursor->if_index != 0 || cursor->if_name != NULL;
       cursor++)
  {
    char line[256];
    int written = snprintf(line, sizeof(line), "%s\tindex=%u\n",
                           cursor->if_name, cursor->if_index);
    if (written <= 0)
    {
      continue;
    }
    if (used + (size_t)written >= sizeof(listing))
    {
      break;
    }
    memcpy(listing + used, line, (size_t)written);
    used += (size_t)written;
  }
  if_freenameindex(interfaces);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  {
    moonbit_bytes_t bytes = moonbit_make_bytes((int32_t)used, 0);
    memcpy(bytes, listing, used);
    return bytes;
  }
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
  if (!raw_socket_copy_interface_name(name, ifname, sizeof(ifname)))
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
    raw_socket_set_errno_error(-96, "raw socket open failed");
    return -1;
  }
  tv.tv_sec = timeout_ms / 1000;
  tv.tv_usec = (timeout_ms % 1000) * 1000;
  if (setsockopt(socket_fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv)) != 0)
  {
    raw_socket_set_errno_error(-97, "raw socket timeout setup failed");
    close(socket_fd);
    return -1;
  }
  memset(&addr, 0, sizeof(addr));
  addr.sll_family = AF_PACKET;
  addr.sll_protocol = lockwire_native_u16_to_network(ethertype);
  addr.sll_ifindex = (int)ifindex;
  if (bind(socket_fd, (struct sockaddr *)&addr, sizeof(addr)) != 0)
  {
    raw_socket_set_errno_error(-98, "raw socket bind failed");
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
      raw_socket_set_errno_error(-99, "raw socket promiscuous setup failed");
      close(socket_fd);
      return -1;
    }
  }
  handle = raw_socket_handle_alloc(socket_fd);
  if (handle < 0)
  {
    lockwire_native_set_error(-100, "raw socket handle table full");
    close(socket_fd);
    return -1;
  }
  return handle;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_send_packet(int32_t fd,
                                               moonbit_bytes_t frame)
{
  int socket_fd;
  int32_t len = (int32_t)Moonbit_array_length(frame);
  ssize_t sent;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  socket_fd = raw_socket_handle_get(fd);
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
    raw_socket_set_errno_error(-102, "raw socket send failed");
    return -1;
  }
  return (int32_t)sent;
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
  socket_fd = raw_socket_handle_get(fd);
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
    raw_socket_set_errno_error(-103, "raw socket poll failed");
    return moonbit_make_bytes(0, 0);
  }
  captured = recv(socket_fd, buffer, sizeof(buffer), 0);
  if (captured > 0)
  {
    moonbit_bytes_t bytes = moonbit_make_bytes((int32_t)captured, 0);
    memcpy(bytes, buffer, (size_t)captured);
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
  raw_socket_set_errno_error(-104, "raw socket receive failed");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_close(int32_t fd)
{
  int socket_fd;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  socket_fd = raw_socket_handle_get(fd);
  if (socket_fd < 0)
  {
    return -1;
  }
  if (close(socket_fd) != 0)
  {
    raw_socket_set_errno_error(-105, "raw socket close failed");
    return -1;
  }
  g_raw_socket_used[fd] = 0;
  g_raw_socket_fds[fd] = 0;
  return 0;
}

#else

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_adapter_implemented(void)
{
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_list_interfaces_text(void)
{
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_open(const char *name, int32_t ethertype,
                                        int32_t promiscuous,
                                        int32_t timeout_ms)
{
  (void)name;
  (void)ethertype;
  (void)promiscuous;
  (void)timeout_ms;
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_send_packet(int32_t fd,
                                               moonbit_bytes_t frame)
{
  (void)fd;
  (void)frame;
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return -1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_raw_socket_capture_one(int32_t fd,
                                                       int32_t timeout_ms)
{
  (void)fd;
  (void)timeout_ms;
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_raw_socket_close(int32_t fd)
{
  (void)fd;
  lockwire_native_set_error(-90,
                            "Linux raw socket adapter is only available on Linux");
  return -1;
}

#endif
