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

struct lockwire_pcap;

struct lockwire_pcap_timeval
{
  long tv_sec;
  long tv_usec;
};

struct lockwire_pcap_pkthdr
{
  struct lockwire_pcap_timeval ts;
  unsigned int caplen;
  unsigned int len;
};

int lockwire_native_npcap_ensure(void);
int lockwire_native_npcap_findalldevs(struct lockwire_pcap_if **alldevs,
                                      char *errbuf);
void lockwire_native_npcap_freealldevs(struct lockwire_pcap_if *alldevs);
int lockwire_native_npcap_live_ensure(void);
struct lockwire_pcap *lockwire_native_npcap_open_live_handle(
    const char *name, int snaplen, int promiscuous, int timeout_ms,
    char *errbuf);
void lockwire_native_npcap_close_handle(struct lockwire_pcap *handle);
int lockwire_native_npcap_sendpacket_handle(struct lockwire_pcap *handle,
                                            const unsigned char *data,
                                            int length);
int lockwire_native_npcap_next_ex_handle(
    struct lockwire_pcap *handle, struct lockwire_pcap_pkthdr **header,
    const unsigned char **data);
const char *lockwire_native_npcap_geterr_handle(
    struct lockwire_pcap *handle);

#endif

#endif
