#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <bcrypt.h>

#pragma comment(lib, "bcrypt.lib")

typedef struct lockwire_named_mutex {
  HANDLE handle;
  int32_t status;
  int owned;
  char name[241];
} lockwire_named_mutex;

static SRWLOCK g_named_mutex_lock = SRWLOCK_INIT;
static char g_named_mutex_names[16][241];
static int g_named_mutex_count = 0;

static int lockwire_named_mutex_local_contains(const char *name)
{
  int found = 0;
  AcquireSRWLockShared(&g_named_mutex_lock);
  for (int index = 0; index < g_named_mutex_count; ++index) {
    if (strcmp(g_named_mutex_names[index], name) == 0) {
      found = 1;
      break;
    }
  }
  ReleaseSRWLockShared(&g_named_mutex_lock);
  return found;
}

static int lockwire_named_mutex_local_add(const char *name)
{
  int added = 0;
  AcquireSRWLockExclusive(&g_named_mutex_lock);
  if (g_named_mutex_count < 16) {
    strcpy_s(g_named_mutex_names[g_named_mutex_count], 241, name);
    g_named_mutex_count += 1;
    added = 1;
  }
  ReleaseSRWLockExclusive(&g_named_mutex_lock);
  return added;
}

static void lockwire_named_mutex_local_remove(const char *name)
{
  AcquireSRWLockExclusive(&g_named_mutex_lock);
  for (int index = 0; index < g_named_mutex_count; ++index) {
    if (strcmp(g_named_mutex_names[index], name) == 0) {
      g_named_mutex_count -= 1;
      if (index != g_named_mutex_count) {
        strcpy_s(g_named_mutex_names[index], 241,
                 g_named_mutex_names[g_named_mutex_count]);
      }
      g_named_mutex_names[g_named_mutex_count][0] = '\0';
      break;
    }
  }
  ReleaseSRWLockExclusive(&g_named_mutex_lock);
}

static void lockwire_named_mutex_destroy(void *value)
{
  lockwire_named_mutex *lease = (lockwire_named_mutex *)value;
  if (!lease) {
    return;
  }
  if (lease->owned && lease->handle) {
    ReleaseMutex(lease->handle);
    lockwire_named_mutex_local_remove(lease->name);
    lease->owned = 0;
  }
  if (lease->handle) {
    CloseHandle(lease->handle);
    lease->handle = NULL;
  }
}

MOONBIT_FFI_EXPORT
lockwire_named_mutex *lockwire_native_named_mutex_acquire(moonbit_bytes_t name_bytes)
{
  lockwire_named_mutex *lease =
      (lockwire_named_mutex *)moonbit_make_external_object(
          lockwire_named_mutex_destroy, sizeof(lockwire_named_mutex));
  size_t length = Moonbit_array_length(name_bytes);
  char name[241];
  DWORD wait_result;
  memset(lease, 0, sizeof(*lease));
  if (length == 0 || length > 240) {
    lease->status = -2;
    return lease;
  }
  memcpy(name, name_bytes, length);
  name[length] = '\0';
  strcpy_s(lease->name, sizeof(lease->name), name);
  if (lockwire_named_mutex_local_contains(name)) {
    lease->status = 0;
    return lease;
  }
  lease->handle = CreateMutexA(NULL, FALSE, name);
  if (!lease->handle) {
    lease->status = -2;
    return lease;
  }
  wait_result = WaitForSingleObject(lease->handle, 0);
  if (wait_result == WAIT_OBJECT_0 || wait_result == WAIT_ABANDONED) {
    if (lockwire_named_mutex_local_add(name)) {
      lease->owned = 1;
      lease->status = 1;
    } else {
      ReleaseMutex(lease->handle);
      lease->status = -2;
    }
  } else if (wait_result == WAIT_TIMEOUT) {
    lease->status = 0;
  } else {
    lease->status = -2;
  }
  return lease;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_named_mutex_status(lockwire_named_mutex *lease)
{
  return lease ? lease->status : -2;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_named_mutex_release(lockwire_named_mutex *lease)
{
  if (!lease || lease->status != 1 || !lease->owned || !lease->handle) {
    return -2;
  }
  if (!ReleaseMutex(lease->handle)) {
    return -2;
  }
  lockwire_named_mutex_local_remove(lease->name);
  lease->owned = 0;
  lease->status = 2;
  return 1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_secure_random_32(void)
{
  moonbit_bytes_t output = moonbit_make_bytes(32, 0);
  if (BCryptGenRandom(NULL, output, 32, BCRYPT_USE_SYSTEM_PREFERRED_RNG) != 0) {
    moonbit_decref(output);
    return moonbit_make_bytes(0, 0);
  }
  return output;
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_utc_now_ns(void)
{
  const uint64_t windows_to_unix_100ns = 116444736000000000ULL;
  FILETIME file_time;
  ULARGE_INTEGER value;
  uint64_t unix_100ns;
  GetSystemTimePreciseAsFileTime(&file_time);
  value.LowPart = file_time.dwLowDateTime;
  value.HighPart = file_time.dwHighDateTime;
  if (value.QuadPart < windows_to_unix_100ns) {
    return -1;
  }
  unix_100ns = value.QuadPart - windows_to_unix_100ns;
  if (unix_100ns > ((uint64_t)INT64_MAX / 100ULL)) {
    return -1;
  }
  return (int64_t)(unix_100ns * 100ULL);
}

#else

typedef struct lockwire_named_mutex {
  int32_t status;
} lockwire_named_mutex;

static void lockwire_named_mutex_destroy(void *value)
{
  (void)value;
}

MOONBIT_FFI_EXPORT
lockwire_named_mutex *lockwire_native_named_mutex_acquire(moonbit_bytes_t name)
{
  lockwire_named_mutex *lease =
      (lockwire_named_mutex *)moonbit_make_external_object(
          lockwire_named_mutex_destroy, sizeof(lockwire_named_mutex));
  (void)name;
  lease->status = -3;
  return lease;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_named_mutex_status(lockwire_named_mutex *lease)
{
  return lease ? lease->status : -3;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_named_mutex_release(lockwire_named_mutex *lease)
{
  (void)lease;
  return -3;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_secure_random_32(void)
{
  return moonbit_make_bytes(0, 0);
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_utc_now_ns(void)
{
  return -1;
}

#endif
