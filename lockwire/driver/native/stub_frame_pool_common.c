#include "stub_frame_pool.h"

static int g_frame_pool_used[LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS];
static LockwireNativeFramePool
    g_frame_pools[LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS];

int32_t lockwire_native_frame_pool_handle_alloc(void)
{
  return lockwire_native_handle_alloc(
      g_frame_pool_used, LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS);
}

void lockwire_native_frame_pool_handle_release(int32_t pool_id)
{
  if (pool_id >= 0 && pool_id < LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS)
  {
    g_frame_pool_used[pool_id] = 0;
  }
}

LockwireNativeFramePool *lockwire_native_frame_pool_get(int32_t pool_id)
{
  if (!lockwire_native_handle_is_valid(
          g_frame_pool_used, LOCKWIRE_NATIVE_FRAME_POOL_MAX_POOLS, pool_id))
  {
    lockwire_native_set_error(-40, "frame pool handle is invalid");
    return NULL;
  }
  return &g_frame_pools[pool_id];
}

int lockwire_native_frame_pool_slot_is_valid(
    LockwireNativeFramePool *pool, int32_t slot)
{
  return pool != NULL && slot >= 0 && slot < pool->capacity;
}

uint8_t *lockwire_native_frame_pool_slot_ptr(
    LockwireNativeFramePool *pool, int32_t slot)
{
  return pool->frames + ((size_t)slot * (size_t)pool->frame_size);
}

int lockwire_native_frame_pool_bounds_ok(
    LockwireNativeFramePool *pool, int32_t offset, int32_t count)
{
  return pool != NULL && offset >= 0 && count >= 0 &&
         offset <= pool->frame_size && count <= pool->frame_size - offset;
}
