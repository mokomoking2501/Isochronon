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
#define LOCKWIRE_PCAP_CHAR_ENC_UTF_8 1
#define LOCKWIRE_DLT_EN10MB 1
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
int lockwire_native_npcap_configure_loader(
    const char *wpcap_path, const char *wpcap_digest,
    const char *packet_path, const char *packet_digest);
struct lockwire_pcap *lockwire_native_npcap_open_live_handle(
    const char *name, int snaplen, int promiscuous, int timeout_ms,
    int buffer_octets, int immediate_mode, int timestamp_type, char *errbuf);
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
int lockwire_native_npcap_setnonblock_handle(
    struct lockwire_pcap *handle, int enable, char *errbuf);
struct lockwire_pcap *lockwire_native_npcap_live_handle_get(int32_t fd);
int lockwire_native_npcap_live_handle_alloc(struct lockwire_pcap *handle);
int lockwire_native_npcap_live_handle_close(int32_t fd);
int lockwire_native_npcap_live_record_rx(int32_t fd, int64_t timestamp_micros,
                                         int32_t captured_length,
                                         int32_t original_length,
                                         int32_t direction);
int64_t lockwire_native_npcap_live_last_timestamp(int32_t fd);
int32_t lockwire_native_npcap_live_last_original_length(int32_t fd);
int32_t lockwire_native_npcap_live_last_direction(int32_t fd);
int lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
    const char *src, char *dst, int32_t capacity);
int lockwire_native_npcap_verify_interface_identity(
    const char *name, const char *guid, const char *luid,
    int32_t interface_index, const char *current_mac,
    const char *permanent_mac, int32_t physical_medium,
    int32_t media_connect_state,
    int64_t transmit_speed_bps, int64_t receive_speed_bps);

#endif

#endif
