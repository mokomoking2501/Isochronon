#include "stub_frame_pool.h"

#include <stdlib.h>
#include <string.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_frame_pool_create(int32_t capacity, int32_t frame_size)
{
  int32_t fd;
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

  fd = lockwire_native_frame_pool_handle_alloc();
  if (fd < 0)
  {
    lockwire_native_set_error(-43, "frame pool handle table is full");
    return -1;
  }

  pool = lockwire_native_frame_pool_get(fd);
  if (pool == NULL)
  {
    lockwire_native_frame_pool_handle_release(fd);
    return -1;
  }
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
    lockwire_native_frame_pool_handle_release(fd);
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
  lockwire_native_frame_pool_handle_release(pool_id);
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
  pool = lockwire_native_frame_pool_get(pool_id);
  if (pool == NULL)
  {
    return -1;
  }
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
