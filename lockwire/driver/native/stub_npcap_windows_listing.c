#include "stub_npcap_windows.h"

#if defined(_WIN32)

#include <stdint.h>
#include <string.h>

static size_t append_text(char *buffer, size_t capacity, size_t used,
                          const char *text)
{
  size_t len;
  if (text == NULL || used >= capacity)
  {
    return used;
  }
  len = strlen(text);
  if (used + len >= capacity)
  {
    len = capacity - used - 1;
  }
  if (len > 0)
  {
    memcpy(buffer + used, text, len);
    used += len;
    buffer[used] = '\0';
  }
  return used;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_list_interfaces_text(void)
{
  struct lockwire_pcap_if *alldevs = NULL;
  struct lockwire_pcap_if *dev;
  char errbuf[LOCKWIRE_PCAP_ERRBUF_SIZE + 1] = {0};
  char listing[16384] = {0};
  size_t used = 0;
  moonbit_bytes_t bytes;
  if (!lockwire_native_npcap_ensure())
  {
    return moonbit_make_bytes(0, 0);
  }
  if (lockwire_native_npcap_findalldevs(&alldevs, errbuf) != 0)
  {
    lockwire_native_set_error(-33,
                              errbuf[0] ? errbuf : "pcap_findalldevs failed");
    return moonbit_make_bytes(0, 0);
  }
  for (dev = alldevs; dev != NULL; dev = dev->next)
  {
    used = append_text(listing, sizeof(listing), used, dev->name);
    used = append_text(listing, sizeof(listing), used, "\t");
    used = append_text(listing, sizeof(listing), used, dev->description);
    used = append_text(listing, sizeof(listing), used, "\n");
    if (used + 1 >= sizeof(listing))
    {
      break;
    }
  }
  lockwire_native_npcap_freealldevs(alldevs);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  bytes = moonbit_make_bytes((int32_t)used, 0);
  memcpy(bytes, listing, used);
  return bytes;
}

#endif
