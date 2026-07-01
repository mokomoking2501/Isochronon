#ifndef LOCKWIRE_NATIVE_STUB_PCAP_H
#define LOCKWIRE_NATIVE_STUB_PCAP_H

#include "stub_common.h"

#include <stdio.h>

#define LOCKWIRE_MAX_PCAP_HANDLES 32

FILE *lockwire_native_pcap_handle_get(int fd);
int lockwire_native_pcap_handle_alloc(FILE *file);
void lockwire_native_pcap_handle_release(int fd);
void lockwire_native_pcap_ensure_parent_dir(const char *path);
void lockwire_native_pcap_timestamp(uint32_t *sec, uint32_t *usec);
void lockwire_native_pcap_write_u16_le(FILE *file, uint16_t value);
void lockwire_native_pcap_write_u32_le(FILE *file, uint32_t value);

#endif
