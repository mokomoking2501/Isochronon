#include "stub_common.h"

#include <stdlib.h>
#include <string.h>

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

static int g_frame_pool_used[LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS];
static LockwireNativeFramePool
    g_frame_pools[LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS];

static LockwireNativeFramePool *lockwire_native_frame_pool_get(int32_t pool_id)
{
  if (!lockwire_native_handle_is_valid(
          g_frame_pool_used, LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS, pool_id))
  {
    lockwire_native_set_error(-40, "frame pool handle is invalid");
    return NULL;
  }
  return &g_frame_pools[pool_id];
}

static int lockwire_native_frame_pool_slot_is_valid(
    LockwireNativeFramePool *pool, int32_t slot)
{
  return pool != NULL && slot >= 0 && slot < pool->capacity;
}

static uint8_t *lockwire_native_frame_pool_slot_ptr(
    LockwireNativeFramePool *pool, int32_t slot)
{
  return pool->frames + ((size_t)slot * (size_t)pool->frame_size);
}

static int lockwire_native_frame_pool_bounds_ok(
    LockwireNativeFramePool *pool, int32_t offset, int32_t count)
{
  return pool != NULL && offset >= 0 && count >= 0 &&
         offset <= pool->frame_size && count <= pool->frame_size - offset;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_create(int32_t capacity, int32_t frame_size)
{
  int fd;
  LockwireNativeFramePool *pool;
  size_t frame_bytes;

  if (capacity <= 0 || capacity > LOCKWIRE_NATIVE_FRAME_POOL_MAX_CAPACITY)
  {
    lockwire_native_set_error(-41, "frame pool capacity is out of range");
    return -1;
  }
  if (frame_size <= 0 ||
      frame_size > LOCKWIRE_NATIVE_FRAME_POOL_MAX_FRAME_SIZE)
  {
    lockwire_native_set_error(-42, "frame pool frame size is out of range");
    return -1;
  }

  fd = lockwire_native_handle_alloc(
      g_frame_pool_used, LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS);
  if (fd < 0)
  {
    lockwire_native_set_error(-43, "frame pool handle table is full");
    return -1;
  }

  pool = &g_frame_pools[fd];
  memset(pool, 0, sizeof(*pool));
  frame_bytes = (size_t)capacity * (size_t)frame_size;
  pool->frames = (uint8_t *)calloc(frame_bytes, sizeof(uint8_t));
  pool->states = (int32_t *)calloc((size_t)capacity, sizeof(int32_t));
  pool->lengths = (int32_t *)calloc((size_t)capacity, sizeof(int32_t));
  if (pool->frames == NULL || pool->states == NULL || pool->lengths == NULL)
  {
    free(pool->frames);
    free(pool->states);
    free(pool->lengths);
    memset(pool, 0, sizeof(*pool));
    g_frame_pool_used[fd] = 0;
    lockwire_native_set_error(-44, "frame pool allocation failed");
    return -1;
  }

  pool->capacity = capacity;
  pool->frame_size = frame_size;
  pool->next_scan = 0;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return fd;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_destroy(int32_t pool_id)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (pool == NULL)
  {
    return -1;
  }
  free(pool->frames);
  free(pool->states);
  free(pool->lengths);
  memset(pool, 0, sizeof(*pool));
  g_frame_pool_used[pool_id] = 0;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return LOCKWIRE_NATIVE_OK;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_acquire(int32_t pool_id)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  int32_t start;
  int32_t i;
  if (pool == NULL)
  {
    return -1;
  }
  start = pool->next_scan;
  for (i = 0; i < pool->capacity; i++)
  {
    int32_t slot = (start + i) % pool->capacity;
    if (pool->states[slot] == LOCKWIRE_NATIVE_FRAME_FREE)
    {
      pool->states[slot] = LOCKWIRE_NATIVE_FRAME_ACQUIRED;
      pool->lengths[slot] = 0;
      pool->next_scan = (slot + 1) % pool->capacity;
      lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
      return slot;
    }
  }
  lockwire_native_set_error(-45, "frame pool has no free slot");
  return -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_acquire_rx(int32_t pool_id)
{
  int32_t slot = lockwire_native_frame_pool_acquire(pool_id);
  LockwireNativeFramePool *pool;
  if (slot < 0)
  {
    return -1;
  }
  pool = &g_frame_pools[pool_id];
  pool->states[slot] = LOCKWIRE_NATIVE_FRAME_RECEIVING;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return slot;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_release(int32_t pool_id, int32_t slot)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot))
  {
    lockwire_native_set_error(-46, "frame pool slot is invalid");
    return -1;
  }
  pool->states[slot] = LOCKWIRE_NATIVE_FRAME_FREE;
  pool->lengths[slot] = 0;
  memset(lockwire_native_frame_pool_slot_ptr(pool, slot), 0,
         (size_t)pool->frame_size);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return LOCKWIRE_NATIVE_OK;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_mark_filled(
    int32_t pool_id, int32_t slot, int32_t length)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot) ||
      !lockwire_native_frame_pool_bounds_ok(pool, 0, length))
  {
    lockwire_native_set_error(-47, "frame pool filled length is invalid");
    return -1;
  }
  if (pool->states[slot] != LOCKWIRE_NATIVE_FRAME_ACQUIRED)
  {
    lockwire_native_set_error(-48, "frame pool slot is not acquired");
    return -1;
  }
  pool->states[slot] = LOCKWIRE_NATIVE_FRAME_FILLED;
  pool->lengths[slot] = length;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return LOCKWIRE_NATIVE_OK;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_mark_sending(int32_t pool_id, int32_t slot)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot))
  {
    lockwire_native_set_error(-46, "frame pool slot is invalid");
    return -1;
  }
  if (pool->states[slot] != LOCKWIRE_NATIVE_FRAME_FILLED)
  {
    lockwire_native_set_error(-49, "frame pool slot is not filled");
    return -1;
  }
  pool->states[slot] = LOCKWIRE_NATIVE_FRAME_SENDING;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return LOCKWIRE_NATIVE_OK;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_mark_sent(int32_t pool_id, int32_t slot)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot))
  {
    lockwire_native_set_error(-46, "frame pool slot is invalid");
    return -1;
  }
  if (pool->states[slot] != LOCKWIRE_NATIVE_FRAME_SENDING)
  {
    lockwire_native_set_error(-50, "frame pool slot is not sending");
    return -1;
  }
  pool->states[slot] = LOCKWIRE_NATIVE_FRAME_SENT;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return LOCKWIRE_NATIVE_OK;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_mark_received(
    int32_t pool_id, int32_t slot, int32_t length)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot) ||
      !lockwire_native_frame_pool_bounds_ok(pool, 0, length))
  {
    lockwire_native_set_error(-51, "frame pool received length is invalid");
    return -1;
  }
  if (pool->states[slot] != LOCKWIRE_NATIVE_FRAME_RECEIVING)
  {
    lockwire_native_set_error(-52, "frame pool slot is not receiving");
    return -1;
  }
  pool->states[slot] = LOCKWIRE_NATIVE_FRAME_RECEIVED;
  pool->lengths[slot] = length;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return LOCKWIRE_NATIVE_OK;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_free_count(int32_t pool_id)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  int32_t count = 0;
  int32_t i;
  if (pool == NULL)
  {
    return -1;
  }
  for (i = 0; i < pool->capacity; i++)
  {
    if (pool->states[i] == LOCKWIRE_NATIVE_FRAME_FREE)
    {
      count++;
    }
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return count;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_slot_state(int32_t pool_id, int32_t slot)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot))
  {
    lockwire_native_set_error(-46, "frame pool slot is invalid");
    return -1;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return pool->states[slot];
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_slot_length(int32_t pool_id, int32_t slot)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot))
  {
    lockwire_native_set_error(-46, "frame pool slot is invalid");
    return -1;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return pool->lengths[slot];
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_write(
    int32_t pool_id, int32_t slot, int32_t offset, moonbit_bytes_t src,
    int32_t count)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot) ||
      !lockwire_native_frame_pool_bounds_ok(pool, offset, count))
  {
    lockwire_native_set_error(-53, "frame pool write bounds are invalid");
    return -1;
  }
  if (src == NULL || count > Moonbit_array_length(src))
  {
    lockwire_native_set_error(-54, "frame pool write source is invalid");
    return -1;
  }
  if (pool->states[slot] != LOCKWIRE_NATIVE_FRAME_ACQUIRED &&
      pool->states[slot] != LOCKWIRE_NATIVE_FRAME_RECEIVING)
  {
    lockwire_native_set_error(-55, "frame pool slot is not writable");
    return -1;
  }
  memcpy(lockwire_native_frame_pool_slot_ptr(pool, slot) + offset, src,
         (size_t)count);
  if (offset + count > pool->lengths[slot])
  {
    pool->lengths[slot] = offset + count;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return count;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_read_into(
    int32_t pool_id, int32_t slot, int32_t offset, moonbit_bytes_t dst,
    int32_t count)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, slot) ||
      !lockwire_native_frame_pool_bounds_ok(pool, offset, count))
  {
    lockwire_native_set_error(-56, "frame pool read bounds are invalid");
    return -1;
  }
  if (dst == NULL || count > Moonbit_array_length(dst))
  {
    lockwire_native_set_error(-57, "frame pool read destination is invalid");
    return -1;
  }
  if (offset + count > pool->lengths[slot])
  {
    lockwire_native_set_error(-58, "frame pool read exceeds data length");
    return -1;
  }
  memcpy(dst, lockwire_native_frame_pool_slot_ptr(pool, slot) + offset,
         (size_t)count);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return count;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_copy(
    int32_t pool_id, int32_t src_slot, int32_t dst_slot, int32_t count)
{
  LockwireNativeFramePool *pool =
      lockwire_native_frame_pool_get(pool_id);
  if (!lockwire_native_frame_pool_slot_is_valid(pool, src_slot) ||
      !lockwire_native_frame_pool_slot_is_valid(pool, dst_slot) ||
      !lockwire_native_frame_pool_bounds_ok(pool, 0, count))
  {
    lockwire_native_set_error(-59, "frame pool copy bounds are invalid");
    return -1;
  }
  if (pool->states[src_slot] == LOCKWIRE_NATIVE_FRAME_FREE ||
      pool->states[dst_slot] == LOCKWIRE_NATIVE_FRAME_FREE)
  {
    lockwire_native_set_error(-60, "frame pool copy slot state is invalid");
    return -1;
  }
  if (count > pool->lengths[src_slot])
  {
    lockwire_native_set_error(-61, "frame pool copy exceeds source length");
    return -1;
  }
  memcpy(lockwire_native_frame_pool_slot_ptr(pool, dst_slot),
         lockwire_native_frame_pool_slot_ptr(pool, src_slot), (size_t)count);
  pool->lengths[dst_slot] = count;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return count;
}
