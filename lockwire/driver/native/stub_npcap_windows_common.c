#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <limits.h>
#include <string.h>

struct lockwire_npcap_live_slot
{
  struct lockwire_pcap *handle;
  DWORD owner_thread_id;
  int generation;
  int active;
  int64_t last_timestamp_micros;
  int32_t last_captured_length;
  int32_t last_original_length;
  int32_t last_direction;
};

static SRWLOCK g_npcap_handle_lock = SRWLOCK_INIT;
static struct lockwire_npcap_live_slot
    g_npcap_live_slots[LOCKWIRE_MAX_NPCAP_LIVE_HANDLES];

static int decode_fd(int32_t fd, int *index, int *generation)
{
  if (fd < 0)
  {
    return 0;
  }
  *index = fd % LOCKWIRE_MAX_NPCAP_LIVE_HANDLES;
  *generation = fd / LOCKWIRE_MAX_NPCAP_LIVE_HANDLES;
  return *index >= 0 && *index < LOCKWIRE_MAX_NPCAP_LIVE_HANDLES &&
         *generation > 0;
}

static struct lockwire_npcap_live_slot *slot_for_fd(int32_t fd,
                                                    int require_active,
                                                    int require_owner)
{
  int index;
  int generation;
  struct lockwire_npcap_live_slot *slot;
  if (!decode_fd(fd, &index, &generation))
  {
    lockwire_native_set_error(-73, "invalid Npcap handle token");
    return NULL;
  }
  slot = &g_npcap_live_slots[index];
  if (slot->generation != generation || (require_active && !slot->active))
  {
    lockwire_native_set_error(-73, "stale or closed Npcap handle token");
    return NULL;
  }
  if (require_owner && slot->owner_thread_id != GetCurrentThreadId())
  {
    lockwire_native_set_error(-93, "Npcap handle operation is not on owner thread");
    return NULL;
  }
  return slot;
}

struct lockwire_pcap *lockwire_native_npcap_live_handle_get(int32_t fd)
{
  struct lockwire_pcap *handle = NULL;
  struct lockwire_npcap_live_slot *slot;
  AcquireSRWLockShared(&g_npcap_handle_lock);
  slot = slot_for_fd(fd, 1, 1);
  if (slot)
  {
    handle = slot->handle;
  }
  ReleaseSRWLockShared(&g_npcap_handle_lock);
  return handle;
}

int lockwire_native_npcap_live_handle_alloc(struct lockwire_pcap *handle)
{
  int index;
  int fd = -1;
  AcquireSRWLockExclusive(&g_npcap_handle_lock);
  for (index = 0; index < LOCKWIRE_MAX_NPCAP_LIVE_HANDLES; ++index)
  {
    struct lockwire_npcap_live_slot *slot = &g_npcap_live_slots[index];
    if (!slot->active)
    {
      if (slot->generation >= INT_MAX / LOCKWIRE_MAX_NPCAP_LIVE_HANDLES)
      {
        slot->generation = 1;
      }
      else
      {
        slot->generation += 1;
      }
      slot->handle = handle;
      slot->owner_thread_id = GetCurrentThreadId();
      slot->active = 1;
      slot->last_timestamp_micros = 0;
      slot->last_captured_length = 0;
      slot->last_original_length = 0;
      slot->last_direction = 0;
      fd = slot->generation * LOCKWIRE_MAX_NPCAP_LIVE_HANDLES + index;
      break;
    }
  }
  ReleaseSRWLockExclusive(&g_npcap_handle_lock);
  return fd;
}

int lockwire_native_npcap_live_handle_close(int32_t fd)
{
  int index;
  int generation;
  struct lockwire_npcap_live_slot *slot;
  if (!decode_fd(fd, &index, &generation))
  {
    lockwire_native_set_error(-73, "invalid Npcap close token");
    return -1;
  }
  AcquireSRWLockExclusive(&g_npcap_handle_lock);
  slot = &g_npcap_live_slots[index];
  if (slot->generation != generation)
  {
    ReleaseSRWLockExclusive(&g_npcap_handle_lock);
    lockwire_native_set_error(-73, "stale Npcap close token");
    return -1;
  }
  if (slot->owner_thread_id != GetCurrentThreadId())
  {
    ReleaseSRWLockExclusive(&g_npcap_handle_lock);
    lockwire_native_set_error(-93, "Npcap close is not on owner thread");
    return -1;
  }
  if (!slot->active)
  {
    ReleaseSRWLockExclusive(&g_npcap_handle_lock);
    lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
    return 0;
  }
  lockwire_native_npcap_close_handle(slot->handle);
  slot->handle = NULL;
  slot->active = 0;
  ReleaseSRWLockExclusive(&g_npcap_handle_lock);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
}

int lockwire_native_npcap_live_record_rx(int32_t fd, int64_t timestamp_micros,
                                         int32_t captured_length,
                                         int32_t original_length,
                                         int32_t direction)
{
  struct lockwire_npcap_live_slot *slot;
  AcquireSRWLockExclusive(&g_npcap_handle_lock);
  slot = slot_for_fd(fd, 1, 1);
  if (!slot || timestamp_micros < 0 || captured_length <= 0 ||
      original_length < captured_length)
  {
    ReleaseSRWLockExclusive(&g_npcap_handle_lock);
    return 0;
  }
  slot->last_timestamp_micros = timestamp_micros;
  slot->last_captured_length = captured_length;
  slot->last_original_length = original_length;
  slot->last_direction = direction;
  ReleaseSRWLockExclusive(&g_npcap_handle_lock);
  return 1;
}

int64_t lockwire_native_npcap_live_last_timestamp(int32_t fd)
{
  int64_t timestamp = 0;
  struct lockwire_npcap_live_slot *slot;
  AcquireSRWLockShared(&g_npcap_handle_lock);
  slot = slot_for_fd(fd, 1, 1);
  if (slot)
  {
    timestamp = slot->last_timestamp_micros;
  }
  ReleaseSRWLockShared(&g_npcap_handle_lock);
  return timestamp;
}

int32_t lockwire_native_npcap_live_last_original_length(int32_t fd)
{
  int32_t length = 0;
  struct lockwire_npcap_live_slot *slot;
  AcquireSRWLockShared(&g_npcap_handle_lock);
  slot = slot_for_fd(fd, 1, 1);
  if (slot)
  {
    length = slot->last_original_length;
  }
  ReleaseSRWLockShared(&g_npcap_handle_lock);
  return length;
}

int32_t lockwire_native_npcap_live_last_direction(int32_t fd)
{
  int32_t direction = 0;
  struct lockwire_npcap_live_slot *slot;
  AcquireSRWLockShared(&g_npcap_handle_lock);
  slot = slot_for_fd(fd, 1, 1);
  if (slot)
  {
    direction = slot->last_direction;
  }
  ReleaseSRWLockShared(&g_npcap_handle_lock);
  return direction;
}

int lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
    const char *src, char *dst, int32_t capacity)
{
  int32_t len = (int32_t)Moonbit_array_length((const uint8_t *)src);
  if (len <= 0 || len >= capacity)
  {
    return 0;
  }
  memcpy(dst, src, (size_t)len);
  dst[len] = '\0';
  return 1;
}

#endif
