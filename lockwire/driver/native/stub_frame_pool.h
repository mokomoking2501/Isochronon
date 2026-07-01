#ifndef LOCKWIRE_NATIVE_STUB_FRAME_POOL_H
#define LOCKWIRE_NATIVE_STUB_FRAME_POOL_H

#include "stub_common.h"

#define LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS 16
#define LOCKWIRE_NATIVE_FRAME_POOL_MAX_CAPACITY 128
#define LOCKWIRE_NATIVE_FRAME_POOL_MAX_FRAME_SIZE 65536

#define LOCKWIRE_NATIVE_FRAME_FREE 0
#define LOCKWIRE_NATIVE_FRAME_ACQUIRED 1
#define LOCKWIRE_NATIVE_FRAME_FILLED 2
#define LOCKWIRE_NATIVE_FRAME_SENDING 3
#define LOCKWIRE_NATIVE_FRAME_SENT 4
#define LOCKWIRE_NATIVE_FRAME_RECEIVING 5
#define LOCKWIRE_NATIVE_FRAME_RECEIVED 6

typedef struct
{
  uint8_t *frames;
  int32_t *states;
  int32_t *lengths;
  int32_t capacity;
  int32_t frame_size;
  int32_t next_scan;
} LockwireNativeFramePool;

int32_t lockwire_native_frame_pool_handle_alloc(void);
void lockwire_native_frame_pool_handle_release(int32_t pool_id);
LockwireNativeFramePool *lockwire_native_frame_pool_get(int32_t pool_id);
int lockwire_native_frame_pool_slot_is_valid(
    LockwireNativeFramePool *pool, int32_t slot);
uint8_t *lockwire_native_frame_pool_slot_ptr(
    LockwireNativeFramePool *pool, int32_t slot);
int lockwire_native_frame_pool_bounds_ok(
    LockwireNativeFramePool *pool, int32_t offset, int32_t count);

#endif
