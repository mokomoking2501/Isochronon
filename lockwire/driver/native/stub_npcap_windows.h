#ifndef LOCKWIRE_NATIVE_STUB_NPCAP_WINDOWS_H
#define LOCKWIRE_NATIVE_STUB_NPCAP_WINDOWS_H

/* Windows-only Npcap shared helper contract.
 * Public FFI ABI symbols stay in their owning stub_npcap_windows_*.c files.
 * This header centralizes dynamic pcap wrappers, live handle helpers, and
 * platform constants used by the loader/list/live/send/filter/capture split.
 */

#include "stub_common.h"

#if defined(_WIN32)

#define LOCKWIRE_PCAP_ERRBUF_SIZE 256
#define LOCKWIRE_PCAP_CHAR_ENC_LOCAL 0
#define LOCKWIRE_MAX_NPCAP_LIVE_HANDLES 32
#define LOCKWIRE_NPCAP_LIVE_MAX_FRAME_SIZE 65536
#define LOCKWIRE_NPCAP_FILTER_MAX_EXPR_SIZE 4096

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

struct lockwire_bpf_program
{
  unsigned int bf_len;
  void *bf_insns;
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
int lockwire_native_npcap_compile_filter_handle(
    struct lockwire_pcap *handle, struct lockwire_bpf_program *program,
    const char *expression, int optimize, unsigned int netmask);
int lockwire_native_npcap_setfilter_handle(
    struct lockwire_pcap *handle, struct lockwire_bpf_program *program);
void lockwire_native_npcap_freecode_handle(
    struct lockwire_bpf_program *program);
struct lockwire_pcap *lockwire_native_npcap_live_handle_get(int32_t fd);
int lockwire_native_npcap_live_handle_alloc(struct lockwire_pcap *handle);
void lockwire_native_npcap_live_handle_release(int32_t fd);
int lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
    const char *src, char *dst, int32_t capacity);

#endif

#endif
