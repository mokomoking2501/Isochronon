#include "stub_frame_pool.h"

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
