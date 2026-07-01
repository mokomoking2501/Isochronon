#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>
#include <string.h>

#define LOCKWIRE_MAX_NPCAP_LIVE_HANDLES 32
#define LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE 65536
#define LOCKWIRE_NPCAP_FILTER_MAX_EXPR_SIZE 4096

static struct lockwire_pcap
    *g_npcap_live_handles[LOCKWIRE_MAX_NPCAP_LIVE_HANDLES];
static int g_npcap_live_used[LOCKWIRE_MAX_NPCAP_LIVE_HANDLES];

static struct lockwire_pcap *npcap_live_handle_get(int32_t fd)
{
  if (!lockwire_native_handle_is_valid(
          g_npcap_live_used, LOCKWIRE_MAX_NPCAP_LIVE_HANDLES, fd))
  {
    lockwire_native_set_error(-73, "invalid Npcap live adapter handle");
    return NULL;
  }
  return g_npcap_live_handles[fd];
}

static int npcap_live_handle_alloc(struct lockwire_pcap *handle)
{
  int fd = lockwire_native_handle_alloc(
      g_npcap_live_used, LOCKWIRE_MAX_NPCAP_LIVE_HANDLES);
  if (fd >= 0)
  {
    g_npcap_live_handles[fd] = handle;
  }
  return fd;
}

static int copy_moonbit_bytes_to_c_string(const char *src, char *dst,
                                          int32_t capacity)
{
  int32_t len = (int32_t)Moonbit_array_length((const uint8_t *)src);
  if (len <= 0 || len >= capacity)
  {
    return 0;
  }
  memcpy(dst, src, (size_t)len);
  dst[len] = '\0';
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_live_adapter_implemented(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_open_live(const char *name, int32_t snaplen,
                                        int32_t promiscuous,
                                        int32_t timeout_ms)
{
  char namebuf[1024];
  char errbuf[LOCKWIRE_PCAP_ERRBUF_SIZE + 1] = {0};
  struct lockwire_pcap *handle;
  int fd;

  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (!copy_moonbit_bytes_to_c_string(name, namebuf, (int32_t)sizeof(namebuf)))
  {
    lockwire_native_set_error(-70, "invalid Npcap live adapter name");
    return -1;
  }
  if (snaplen <= 0 || snaplen > LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE)
  {
    lockwire_native_set_error(-71, "invalid Npcap live adapter snaplen");
    return -1;
  }
  if (timeout_ms < 0)
  {
    lockwire_native_set_error(-72, "invalid Npcap live adapter timeout");
    return -1;
  }

  handle = lockwire_native_npcap_open_live_handle(
      namebuf, snaplen, promiscuous ? 1 : 0, timeout_ms, errbuf);
  if (!handle)
  {
    lockwire_native_set_error(-74,
                              errbuf[0] ? errbuf : "pcap_open_live failed");
    return -1;
  }

  fd = npcap_live_handle_alloc(handle);
  if (fd < 0)
  {
    lockwire_native_npcap_close_handle(handle);
    lockwire_native_set_error(-75, "Npcap live adapter handle table full");
    return -1;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return fd;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_send_packet(int32_t fd, moonbit_bytes_t frame)
{
  struct lockwire_pcap *handle = npcap_live_handle_get(fd);
  int32_t len;
  if (!handle)
  {
    return -1;
  }
  len = (int32_t)Moonbit_array_length(frame);
  if (len <= 0 || len > LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE)
  {
    lockwire_native_set_error(-76, "invalid Npcap live frame length");
    return -1;
  }
  if (lockwire_native_npcap_sendpacket_handle(
          handle, (const unsigned char *)frame, len) != 0)
  {
    lockwire_native_set_error(
        -77, lockwire_native_npcap_geterr_handle(handle));
    return -1;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return len;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_set_filter(int32_t fd, const char *expression,
                                         int32_t optimize, int32_t netmask)
{
  struct lockwire_pcap *handle = npcap_live_handle_get(fd);
  struct lockwire_bpf_program program = {0};
  char exprbuf[LOCKWIRE_NPCAP_FILTER_MAX_EXPR_SIZE];
  if (!handle)
  {
    return -1;
  }
  if (!copy_moonbit_bytes_to_c_string(
          expression, exprbuf, (int32_t)sizeof(exprbuf)))
  {
    lockwire_native_set_error(-80, "invalid Npcap filter expression");
    return -1;
  }
  if (lockwire_native_npcap_compile_filter_handle(
          handle, &program, exprbuf, optimize ? 1 : 0,
          (unsigned int)netmask) != 0)
  {
    lockwire_native_set_error(
        -81, lockwire_native_npcap_geterr_handle(handle));
    return -1;
  }
  if (lockwire_native_npcap_setfilter_handle(handle, &program) != 0)
  {
    lockwire_native_npcap_freecode_handle(&program);
    lockwire_native_set_error(
        -82, lockwire_native_npcap_geterr_handle(handle));
    return -1;
  }
  lockwire_native_npcap_freecode_handle(&program);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_capture_one(int32_t fd,
                                                  int32_t timeout_ms)
{
  struct lockwire_pcap *handle = npcap_live_handle_get(fd);
  DWORD start;
  if (!handle)
  {
    return moonbit_make_bytes(0, 0);
  }
  if (timeout_ms < 0)
  {
    lockwire_native_set_error(-72, "invalid Npcap live adapter timeout");
    return moonbit_make_bytes(0, 0);
  }

  start = GetTickCount();
  for (;;)
  {
    struct lockwire_pcap_pkthdr *header = NULL;
    const unsigned char *packet = NULL;
    int rc = lockwire_native_npcap_next_ex_handle(handle, &header, &packet);
    if (rc == 1 && header && packet)
    {
      int32_t len = (int32_t)header->caplen;
      moonbit_bytes_t bytes;
      if (len < 0 || len > LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE)
      {
        lockwire_native_set_error(-78, "Npcap live captured frame too large");
        return moonbit_make_bytes(0, 0);
      }
      bytes = moonbit_make_bytes(len, 0);
      memcpy(bytes, packet, (size_t)len);
      lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
      return bytes;
    }
    if (rc == 0)
    {
      DWORD elapsed = GetTickCount() - start;
      if (timeout_ms == 0 || (int32_t)elapsed >= timeout_ms)
      {
        lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
        return moonbit_make_bytes(0, 0);
      }
      continue;
    }
    lockwire_native_set_error(
        -79, lockwire_native_npcap_geterr_handle(handle));
    return moonbit_make_bytes(0, 0);
  }
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_close_live(int32_t fd)
{
  struct lockwire_pcap *handle = npcap_live_handle_get(fd);
  if (!handle)
  {
    return -1;
  }
  lockwire_native_npcap_close_handle(handle);
  g_npcap_live_used[fd] = 0;
  g_npcap_live_handles[fd] = NULL;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
}

#endif
