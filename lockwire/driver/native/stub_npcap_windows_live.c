#include "stub_npcap_windows.h"

#if defined(_WIN32)

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_live_adapter_implemented(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_open_live(
    const char *name, int32_t snaplen, int32_t promiscuous,
    int32_t timeout_ms, int32_t buffer_octets, int32_t immediate_mode,
    int32_t timestamp_type, const char *wpcap_path,
    const char *wpcap_sha256, const char *packet_path,
    const char *packet_sha256, const char *interface_guid,
    const char *interface_luid, int32_t interface_index,
    const char *current_mac, const char *permanent_mac,
    int32_t physical_medium, int32_t media_connect_state,
    int64_t transmit_speed_bps,
    int64_t receive_speed_bps)
{
  char name_buffer[1024];
  char wpcap_path_buffer[1024];
  char wpcap_digest_buffer[65];
  char packet_path_buffer[1024];
  char packet_digest_buffer[65];
  char guid_buffer[64];
  char luid_buffer[32];
  char current_mac_buffer[32];
  char permanent_mac_buffer[32];
  char errbuf[LOCKWIRE_PCAP_ERRBUF_SIZE + 1] = {0};
  struct lockwire_pcap *handle;
  int fd;
#define COPY_ARGUMENT(source, target)                                           \
  if (!lockwire_native_npcap_copy_moonbit_bytes_to_c_string(                   \
          source, target, (int32_t)sizeof(target)))                             \
  {                                                                             \
    lockwire_native_set_error(-70, "invalid resolved Npcap string argument");  \
    return -1;                                                                  \
  }
  COPY_ARGUMENT(name, name_buffer);
  COPY_ARGUMENT(wpcap_path, wpcap_path_buffer);
  COPY_ARGUMENT(wpcap_sha256, wpcap_digest_buffer);
  COPY_ARGUMENT(packet_path, packet_path_buffer);
  COPY_ARGUMENT(packet_sha256, packet_digest_buffer);
  COPY_ARGUMENT(interface_guid, guid_buffer);
  COPY_ARGUMENT(interface_luid, luid_buffer);
  COPY_ARGUMENT(current_mac, current_mac_buffer);
  COPY_ARGUMENT(permanent_mac, permanent_mac_buffer);
#undef COPY_ARGUMENT
  if (snaplen <= 0 || snaplen > LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE ||
      timeout_ms < 0 || buffer_octets <= 0 || interface_index <= 0 ||
      media_connect_state != 1 ||
      transmit_speed_bps <= 0 || receive_speed_bps <= 0)
  {
    lockwire_native_set_error(-71, "invalid resolved Npcap numeric argument");
    return -1;
  }
  if (!lockwire_native_npcap_configure_loader(
          wpcap_path_buffer, wpcap_digest_buffer, packet_path_buffer,
          packet_digest_buffer) ||
      !lockwire_native_npcap_verify_interface_identity(
          name_buffer, guid_buffer, luid_buffer, interface_index,
          current_mac_buffer, permanent_mac_buffer, physical_medium,
          media_connect_state,
          transmit_speed_bps, receive_speed_bps))
  {
    return -1;
  }
  handle = lockwire_native_npcap_open_live_handle(
      name_buffer, snaplen, promiscuous ? 1 : 0, timeout_ms, buffer_octets,
      immediate_mode ? 1 : 0, timestamp_type, errbuf);
  if (!handle)
  {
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
  return lockwire_native_npcap_live_handle_close(fd);
}

#endif
