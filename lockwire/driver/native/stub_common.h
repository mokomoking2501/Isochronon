#ifndef LOCKWIRE_NATIVE_STUB_COMMON_H
#define LOCKWIRE_NATIVE_STUB_COMMON_H

#include <moonbit.h>
#include <stdint.h>

#define LOCKWIRE_NATIVE_OK 1

void lockwire_native_set_error(int32_t code, const char *message);
int lockwire_native_handle_alloc(int *used, int max_handles);
int lockwire_native_handle_is_valid(const int *used, int max_handles, int fd);
uint16_t lockwire_native_u16_to_network(int32_t value);
uint16_t lockwire_native_u16_from_network(uint16_t value);

#endif
