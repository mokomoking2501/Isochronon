#include "stub_npcap_windows.h"

#if defined(_WIN32)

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
  if (!lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
          name, namebuf, (int32_t)sizeof(namebuf)))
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

  fd = lockwire_native_npcap_live_handle_alloc(handle);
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
int32_t lockwire_native_npcap_close_live(int32_t fd)
{
  struct lockwire_pcap *handle = lockwire_native_npcap_live_handle_get(fd);
  if (!handle)
  {
    return -1;
  }
  lockwire_native_npcap_close_handle(handle);
  lockwire_native_npcap_live_handle_release(fd);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
}

#endif
