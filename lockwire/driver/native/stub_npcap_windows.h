#ifndef LOCKWIRE_NATIVE_STUB_NPCAP_WINDOWS_H
#define LOCKWIRE_NATIVE_STUB_NPCAP_WINDOWS_H

#include "stub_common.h"

#if defined(_WIN32)

#define LOCKWIRE_PCAP_ERRBUF_SIZE 256
#define LOCKWIRE_PCAP_CHAR_ENC_LOCAL 0

struct lockwire_pcap_if
{
  struct lockwire_pcap_if *next;
  char *name;
  char *description;
  void *addresses;
  unsigned int flags;
};

int lockwire_native_npcap_ensure(void);
int lockwire_native_npcap_findalldevs(struct lockwire_pcap_if **alldevs,
                                      char *errbuf);
void lockwire_native_npcap_freealldevs(struct lockwire_pcap_if *alldevs);

#endif

#endif
