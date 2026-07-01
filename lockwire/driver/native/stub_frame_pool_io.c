#include "stub_frame_pool.h"

#include <string.h>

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
