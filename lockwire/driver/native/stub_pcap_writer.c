#include "stub_pcap.h"

#include <string.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_open(const char *path, int32_t snaplen,
                                  int32_t linktype)
{
  uint32_t path_len;
  char pathbuf[1024];
  FILE *file;
  int fd;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  path_len = Moonbit_array_length((const uint8_t *)path);
  if (path_len == 0 || path_len >= sizeof(pathbuf))
  {
    lockwire_native_set_error(-10, "invalid pcap path");
    return -1;
  }
  memcpy(pathbuf, path, path_len);
  pathbuf[path_len] = '\0';
  lockwire_native_pcap_ensure_parent_dir(pathbuf);
  file = fopen(pathbuf, "wb");
  if (!file)
  {
    lockwire_native_set_error(-11, "failed to open pcap file");
    return -1;
  }
  lockwire_native_pcap_write_u32_le(file, 0xa1b2c3d4U);
  lockwire_native_pcap_write_u16_le(file, 2);
  lockwire_native_pcap_write_u16_le(file, 4);
  lockwire_native_pcap_write_u32_le(file, 0);
  lockwire_native_pcap_write_u32_le(file, 0);
  lockwire_native_pcap_write_u32_le(file,
                                    snaplen > 0 ? (uint32_t)snaplen : 65535U);
  lockwire_native_pcap_write_u32_le(file,
                                    linktype > 0 ? (uint32_t)linktype : 1U);
  if (ferror(file))
  {
    fclose(file);
    lockwire_native_set_error(-12, "failed to write pcap header");
    return -1;
  }
  fd = lockwire_native_pcap_handle_alloc(file);
  if (fd < 0)
  {
    fclose(file);
    lockwire_native_set_error(-13, "pcap handle table full");
    return -1;
  }
  return fd;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_write_packet_at(int32_t fd, moonbit_bytes_t frame,
                                             int32_t sec, int32_t usec)
{
  FILE *file;
  uint32_t len;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  file = lockwire_native_pcap_handle_get(fd);
  if (!file)
  {
    lockwire_native_set_error(-14, "invalid pcap handle");
    return -1;
  }
  len = (uint32_t)Moonbit_array_length(frame);
  lockwire_native_pcap_write_u32_le(file, (uint32_t)sec);
  lockwire_native_pcap_write_u32_le(file, (uint32_t)usec);
  lockwire_native_pcap_write_u32_le(file, len);
  lockwire_native_pcap_write_u32_le(file, len);
  if (len > 0)
  {
    fwrite((const unsigned char *)frame, 1, len, file);
  }
  if (ferror(file))
  {
    lockwire_native_set_error(-15, "failed to write pcap packet");
    return -1;
  }
  return (int32_t)len;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_write_packet(int32_t fd, moonbit_bytes_t frame)
{
  uint32_t sec = 0;
  uint32_t usec = 0;
  lockwire_native_pcap_timestamp(&sec, &usec);
  return lockwire_native_pcap_write_packet_at(fd, frame, (int32_t)sec,
                                              (int32_t)usec);
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_pcap_close(int32_t fd)
{
  FILE *file;
  int rc;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  file = lockwire_native_pcap_handle_get(fd);
  if (!file)
  {
    lockwire_native_set_error(-14, "invalid pcap handle");
    return -1;
  }
  rc = fclose(file);
  lockwire_native_pcap_handle_release(fd);
  if (rc != 0)
  {
    lockwire_native_set_error(-16, "failed to close pcap file");
    return -1;
  }
  return 0;
}
