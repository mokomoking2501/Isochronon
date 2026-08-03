#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <bcrypt.h>

#include <stdint.h>
#include <stddef.h>
#include <string.h>

#pragma comment(lib, "Bcrypt.lib")

#ifndef LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR
#define LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR 0x00000100
#endif
#ifndef LOAD_LIBRARY_SEARCH_SYSTEM32
#define LOAD_LIBRARY_SEARCH_SYSTEM32 0x00000800
#endif

typedef int(__cdecl *lockwire_pcap_init_fn)(unsigned int, char *);
typedef int(__cdecl *lockwire_pcap_findalldevs_fn)(struct lockwire_pcap_if **,
                                                   char *);
typedef void(__cdecl *lockwire_pcap_freealldevs_fn)(struct lockwire_pcap_if *);
typedef struct lockwire_pcap *(__cdecl *lockwire_pcap_create_fn)(
    const char *, char *);
typedef int(__cdecl *lockwire_pcap_set_int_fn)(struct lockwire_pcap *, int);
typedef int(__cdecl *lockwire_pcap_activate_fn)(struct lockwire_pcap *);
typedef int(__cdecl *lockwire_pcap_datalink_fn)(struct lockwire_pcap *);
typedef int(__cdecl *lockwire_pcap_setnonblock_fn)(struct lockwire_pcap *, int,
                                                   char *);
typedef void(__cdecl *lockwire_pcap_close_fn)(struct lockwire_pcap *);
typedef int(__cdecl *lockwire_pcap_sendpacket_fn)(struct lockwire_pcap *,
                                                  const unsigned char *, int);
typedef int(__cdecl *lockwire_pcap_next_ex_fn)(
    struct lockwire_pcap *, struct lockwire_pcap_pkthdr **,
    const unsigned char **);
typedef const char *(__cdecl *lockwire_pcap_geterr_fn)(struct lockwire_pcap *);
typedef int(__cdecl *lockwire_pcap_compile_fn)(
    struct lockwire_pcap *, struct lockwire_bpf_program *, const char *, int,
    unsigned int);
typedef int(__cdecl *lockwire_pcap_setfilter_fn)(
    struct lockwire_pcap *, struct lockwire_bpf_program *);
typedef void(__cdecl *lockwire_pcap_freecode_fn)(
    struct lockwire_bpf_program *);

static SRWLOCK g_npcap_loader_lock = SRWLOCK_INIT;
static int g_npcap_initialized;
static HMODULE g_packet;
static HMODULE g_wpcap;
static wchar_t g_packet_path[1024];
static wchar_t g_wpcap_path[1024];
static char g_packet_digest[65];
static char g_wpcap_digest[65];
static lockwire_pcap_init_fn g_pcap_init;
static lockwire_pcap_findalldevs_fn g_pcap_findalldevs;
static lockwire_pcap_freealldevs_fn g_pcap_freealldevs;
static lockwire_pcap_create_fn g_pcap_create;
static lockwire_pcap_set_int_fn g_pcap_set_snaplen;
static lockwire_pcap_set_int_fn g_pcap_set_promisc;
static lockwire_pcap_set_int_fn g_pcap_set_timeout;
static lockwire_pcap_set_int_fn g_pcap_set_buffer_size;
static lockwire_pcap_set_int_fn g_pcap_set_immediate_mode;
static lockwire_pcap_set_int_fn g_pcap_set_tstamp_type;
static lockwire_pcap_activate_fn g_pcap_activate;
static lockwire_pcap_datalink_fn g_pcap_datalink;
static lockwire_pcap_setnonblock_fn g_pcap_setnonblock;
static lockwire_pcap_close_fn g_pcap_close;
static lockwire_pcap_sendpacket_fn g_pcap_sendpacket;
static lockwire_pcap_next_ex_fn g_pcap_next_ex;
static lockwire_pcap_geterr_fn g_pcap_geterr;
static lockwire_pcap_compile_fn g_pcap_compile;
static lockwire_pcap_setfilter_fn g_pcap_setfilter;
static lockwire_pcap_freecode_fn g_pcap_freecode;

static int utf8_to_absolute_wide(const char *input, wchar_t *output,
                                 DWORD capacity)
{
  wchar_t converted[1024];
  DWORD length;
  int count;
  if (!input || !output || capacity == 0)
  {
    return 0;
  }
  count = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, input, -1,
                              converted, (int)(sizeof(converted) /
                                               sizeof(converted[0])));
  if (count <= 0 || !converted[0] || converted[1] != L':' ||
      (converted[2] != L'\\' && converted[2] != L'/'))
  {
    return 0;
  }
  length = GetFullPathNameW(converted, capacity, output, NULL);
  return length > 0 && length < capacity;
}

static int lowercase_hex_digest(const char *digest)
{
  int index;
  if (!digest || strlen(digest) != 64)
  {
    return 0;
  }
  for (index = 0; index < 64; ++index)
  {
    char ch = digest[index];
    if (!((ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'f')))
    {
      return 0;
    }
  }
  return 1;
}

static void digest_to_hex(const unsigned char *digest, char *hex)
{
  static const char digits[] = "0123456789abcdef";
  int index;
  for (index = 0; index < 32; ++index)
  {
    hex[index * 2] = digits[digest[index] >> 4];
    hex[index * 2 + 1] = digits[digest[index] & 0x0f];
  }
  hex[64] = '\0';
}

static int sha256_file(const wchar_t *path, char *hex)
{
  HANDLE file = INVALID_HANDLE_VALUE;
  BCRYPT_ALG_HANDLE algorithm = NULL;
  BCRYPT_HASH_HANDLE hash = NULL;
  unsigned char *object = NULL;
  unsigned char digest[32];
  unsigned char buffer[65536];
  DWORD object_length = 0;
  DWORD hash_length = 0;
  DWORD result_length = 0;
  DWORD read = 0;
  int ok = 0;
  file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ, NULL, OPEN_EXISTING,
                     FILE_ATTRIBUTE_NORMAL | FILE_FLAG_SEQUENTIAL_SCAN, NULL);
  if (file == INVALID_HANDLE_VALUE)
  {
    goto cleanup;
  }
  if (BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_SHA256_ALGORITHM, NULL, 0) <
      0)
  {
    goto cleanup;
  }
  if (BCryptGetProperty(algorithm, BCRYPT_OBJECT_LENGTH,
                        (PUCHAR)&object_length, sizeof(object_length),
                        &result_length, 0) < 0 ||
      BCryptGetProperty(algorithm, BCRYPT_HASH_LENGTH, (PUCHAR)&hash_length,
                        sizeof(hash_length), &result_length, 0) < 0 ||
      hash_length != sizeof(digest))
  {
    goto cleanup;
  }
  object = (unsigned char *)HeapAlloc(GetProcessHeap(), 0, object_length);
  if (!object || BCryptCreateHash(algorithm, &hash, object, object_length, NULL,
                                  0, 0) < 0)
  {
    goto cleanup;
  }
  for (;;)
  {
    if (!ReadFile(file, buffer, sizeof(buffer), &read, NULL))
    {
      goto cleanup;
    }
    if (read == 0)
    {
      break;
    }
    if (BCryptHashData(hash, buffer, read, 0) < 0)
    {
      goto cleanup;
    }
  }
  if (BCryptFinishHash(hash, digest, sizeof(digest), 0) < 0)
  {
    goto cleanup;
  }
  digest_to_hex(digest, hex);
  ok = 1;
cleanup:
  if (hash)
  {
    BCryptDestroyHash(hash);
  }
  if (object)
  {
    HeapFree(GetProcessHeap(), 0, object);
  }
  if (algorithm)
  {
    BCryptCloseAlgorithmProvider(algorithm, 0);
  }
  if (file != INVALID_HANDLE_VALUE)
  {
    CloseHandle(file);
  }
  return ok;
}

static int loaded_path_matches(HMODULE module, const wchar_t *expected)
{
  wchar_t actual[1024];
  DWORD length = GetModuleFileNameW(module, actual,
                                    (DWORD)(sizeof(actual) / sizeof(actual[0])));
  return length > 0 && length < sizeof(actual) / sizeof(actual[0]) &&
         _wcsicmp(actual, expected) == 0;
}

static int load_exact_module(const wchar_t *path, const char *digest,
                             HMODULE *module)
{
  char actual_digest[65];
  if (!sha256_file(path, actual_digest) || strcmp(actual_digest, digest) != 0)
  {
    lockwire_native_set_error(-30, "Npcap DLL SHA-256 mismatch");
    return 0;
  }
  *module = LoadLibraryExW(path, NULL, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR |
                                          LOAD_LIBRARY_SEARCH_SYSTEM32);
  if (!*module || !loaded_path_matches(*module, path) ||
      !sha256_file(path, actual_digest) || strcmp(actual_digest, digest) != 0)
  {
    if (*module)
    {
      FreeLibrary(*module);
      *module = NULL;
    }
    lockwire_native_set_error(
        -31, "Npcap loaded DLL path/post-load digest check failed");
    return 0;
  }
  return 1;
}

static int load_required_symbols(void)
{
#define LOAD_SYMBOL(target, type, name)                                         \
  target = (type)GetProcAddress(g_wpcap, name)
  LOAD_SYMBOL(g_pcap_init, lockwire_pcap_init_fn, "pcap_init");
  LOAD_SYMBOL(g_pcap_findalldevs, lockwire_pcap_findalldevs_fn,
              "pcap_findalldevs");
  LOAD_SYMBOL(g_pcap_freealldevs, lockwire_pcap_freealldevs_fn,
              "pcap_freealldevs");
  LOAD_SYMBOL(g_pcap_create, lockwire_pcap_create_fn, "pcap_create");
  LOAD_SYMBOL(g_pcap_set_snaplen, lockwire_pcap_set_int_fn,
              "pcap_set_snaplen");
  LOAD_SYMBOL(g_pcap_set_promisc, lockwire_pcap_set_int_fn,
              "pcap_set_promisc");
  LOAD_SYMBOL(g_pcap_set_timeout, lockwire_pcap_set_int_fn,
              "pcap_set_timeout");
  LOAD_SYMBOL(g_pcap_set_buffer_size, lockwire_pcap_set_int_fn,
              "pcap_set_buffer_size");
  LOAD_SYMBOL(g_pcap_set_immediate_mode, lockwire_pcap_set_int_fn,
              "pcap_set_immediate_mode");
  LOAD_SYMBOL(g_pcap_set_tstamp_type, lockwire_pcap_set_int_fn,
              "pcap_set_tstamp_type");
  LOAD_SYMBOL(g_pcap_activate, lockwire_pcap_activate_fn, "pcap_activate");
  LOAD_SYMBOL(g_pcap_datalink, lockwire_pcap_datalink_fn, "pcap_datalink");
  LOAD_SYMBOL(g_pcap_setnonblock, lockwire_pcap_setnonblock_fn,
              "pcap_setnonblock");
  LOAD_SYMBOL(g_pcap_close, lockwire_pcap_close_fn, "pcap_close");
  LOAD_SYMBOL(g_pcap_sendpacket, lockwire_pcap_sendpacket_fn,
              "pcap_sendpacket");
  LOAD_SYMBOL(g_pcap_next_ex, lockwire_pcap_next_ex_fn, "pcap_next_ex");
  LOAD_SYMBOL(g_pcap_geterr, lockwire_pcap_geterr_fn, "pcap_geterr");
  LOAD_SYMBOL(g_pcap_compile, lockwire_pcap_compile_fn, "pcap_compile");
  LOAD_SYMBOL(g_pcap_setfilter, lockwire_pcap_setfilter_fn, "pcap_setfilter");
  LOAD_SYMBOL(g_pcap_freecode, lockwire_pcap_freecode_fn, "pcap_freecode");
#undef LOAD_SYMBOL
  if (!g_pcap_init || !g_pcap_findalldevs || !g_pcap_freealldevs ||
      !g_pcap_create || !g_pcap_set_snaplen || !g_pcap_set_promisc ||
      !g_pcap_set_timeout || !g_pcap_set_buffer_size ||
      !g_pcap_set_immediate_mode || !g_pcap_set_tstamp_type ||
      !g_pcap_activate || !g_pcap_datalink || !g_pcap_setnonblock ||
      !g_pcap_close || !g_pcap_sendpacket || !g_pcap_next_ex ||
      !g_pcap_geterr || !g_pcap_compile || !g_pcap_setfilter ||
      !g_pcap_freecode)
  {
    lockwire_native_set_error(-32, "Npcap required symbols unavailable");
    return 0;
  }
  return 1;
}

int lockwire_native_npcap_configure_loader(
    const char *wpcap_path, const char *wpcap_digest, const char *packet_path,
    const char *packet_digest)
{
  wchar_t requested_wpcap[1024];
  wchar_t requested_packet[1024];
  char errbuf[LOCKWIRE_PCAP_ERRBUF_SIZE + 1] = {0};
  int ok = 0;
  if (!utf8_to_absolute_wide(wpcap_path, requested_wpcap,
                             sizeof(requested_wpcap) /
                                 sizeof(requested_wpcap[0])) ||
      !utf8_to_absolute_wide(packet_path, requested_packet,
                             sizeof(requested_packet) /
                                 sizeof(requested_packet[0])) ||
      !lowercase_hex_digest(wpcap_digest) ||
      !lowercase_hex_digest(packet_digest))
  {
    lockwire_native_set_error(-33, "Npcap loader identity is invalid");
    return 0;
  }
  AcquireSRWLockExclusive(&g_npcap_loader_lock);
  if (g_npcap_initialized)
  {
    ok = _wcsicmp(g_wpcap_path, requested_wpcap) == 0 &&
         _wcsicmp(g_packet_path, requested_packet) == 0 &&
         strcmp(g_wpcap_digest, wpcap_digest) == 0 &&
         strcmp(g_packet_digest, packet_digest) == 0;
    if (!ok)
    {
      lockwire_native_set_error(-34,
                                "Npcap process loader identity is already pinned");
    }
    ReleaseSRWLockExclusive(&g_npcap_loader_lock);
    return ok;
  }
  if (!load_exact_module(requested_packet, packet_digest, &g_packet) ||
      !load_exact_module(requested_wpcap, wpcap_digest, &g_wpcap) ||
      !load_required_symbols() ||
      g_pcap_init(LOCKWIRE_PCAP_CHAR_ENC_UTF_8, errbuf) != 0)
  {
    if (errbuf[0])
    {
      lockwire_native_set_error(-35, errbuf);
    }
    if (g_wpcap)
    {
      FreeLibrary(g_wpcap);
      g_wpcap = NULL;
    }
    if (g_packet)
    {
      FreeLibrary(g_packet);
      g_packet = NULL;
    }
    ReleaseSRWLockExclusive(&g_npcap_loader_lock);
    return 0;
  }
  wcscpy_s(g_wpcap_path, sizeof(g_wpcap_path) / sizeof(g_wpcap_path[0]),
           requested_wpcap);
  wcscpy_s(g_packet_path, sizeof(g_packet_path) / sizeof(g_packet_path[0]),
           requested_packet);
  strcpy_s(g_wpcap_digest, sizeof(g_wpcap_digest), wpcap_digest);
  strcpy_s(g_packet_digest, sizeof(g_packet_digest), packet_digest);
  g_npcap_initialized = 1;
  ok = 1;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  ReleaseSRWLockExclusive(&g_npcap_loader_lock);
  return ok;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_configure_resolved_loader(
    const char *wpcap_path, const char *wpcap_digest, const char *packet_path,
    const char *packet_digest)
{
  char wpcap_path_buffer[1024];
  char wpcap_digest_buffer[65];
  char packet_path_buffer[1024];
  char packet_digest_buffer[65];
#define COPY_LOADER_ARGUMENT(source, target)                                   \
  if (!lockwire_native_npcap_copy_moonbit_bytes_to_c_string(                  \
          source, target, (int32_t)sizeof(target)))                            \
  {                                                                            \
    lockwire_native_set_error(-37, "invalid resolved Npcap loader argument"); \
    return 0;                                                                  \
  }
  COPY_LOADER_ARGUMENT(wpcap_path, wpcap_path_buffer);
  COPY_LOADER_ARGUMENT(wpcap_digest, wpcap_digest_buffer);
  COPY_LOADER_ARGUMENT(packet_path, packet_path_buffer);
  COPY_LOADER_ARGUMENT(packet_digest, packet_digest_buffer);
#undef COPY_LOADER_ARGUMENT
  return lockwire_native_npcap_configure_loader(
      wpcap_path_buffer, wpcap_digest_buffer, packet_path_buffer,
      packet_digest_buffer);
}

int lockwire_native_npcap_ensure(void)
{
  int initialized;
  AcquireSRWLockShared(&g_npcap_loader_lock);
  initialized = g_npcap_initialized;
  ReleaseSRWLockShared(&g_npcap_loader_lock);
  if (!initialized)
  {
    lockwire_native_set_error(-36,
                              "Npcap resolved loader binding is not configured");
    return 0;
  }
  return 1;
}

int lockwire_native_npcap_live_ensure(void)
{
  return lockwire_native_npcap_ensure();
}

int lockwire_native_npcap_findalldevs(struct lockwire_pcap_if **alldevs,
                                      char *errbuf)
{
  if (!lockwire_native_npcap_ensure())
  {
    return -1;
  }
  return g_pcap_findalldevs(alldevs, errbuf);
}

void lockwire_native_npcap_freealldevs(struct lockwire_pcap_if *alldevs)
{
  if (g_pcap_freealldevs)
  {
    g_pcap_freealldevs(alldevs);
  }
}

struct lockwire_pcap *lockwire_native_npcap_open_live_handle(
    const char *name, int snaplen, int promiscuous, int timeout_ms,
    int buffer_octets, int immediate_mode, int timestamp_type, char *errbuf)
{
  struct lockwire_pcap *handle;
  int rc;
  if (!lockwire_native_npcap_live_ensure())
  {
    return NULL;
  }
  handle = g_pcap_create(name, errbuf);
  if (!handle)
  {
    lockwire_native_set_error(-39,
                              errbuf[0] ? errbuf : "pcap_create failed");
    return NULL;
  }
#define CONFIGURE(call, label)                                                  \
  do                                                                            \
  {                                                                             \
    if ((call) != 0)                                                            \
    {                                                                           \
      lockwire_native_set_error(-40, label);                                    \
      g_pcap_close(handle);                                                      \
      return NULL;                                                              \
    }                                                                           \
  } while (0)
  CONFIGURE(g_pcap_set_snaplen(handle, snaplen), "pcap_set_snaplen failed");
  CONFIGURE(g_pcap_set_promisc(handle, promiscuous),
            "pcap_set_promisc failed");
  CONFIGURE(g_pcap_set_timeout(handle, timeout_ms),
            "pcap_set_timeout failed");
  CONFIGURE(g_pcap_set_buffer_size(handle, buffer_octets),
            "pcap_set_buffer_size failed");
  CONFIGURE(g_pcap_set_immediate_mode(handle, immediate_mode),
            "pcap_set_immediate_mode failed");
  CONFIGURE(g_pcap_set_tstamp_type(handle, timestamp_type),
            "pcap_set_tstamp_type failed");
#undef CONFIGURE
  rc = g_pcap_activate(handle);
  if (rc != 0)
  {
    lockwire_native_set_error(-41,
                              rc < 0 ? g_pcap_geterr(handle)
                                     : "pcap_activate warning rejected");
    g_pcap_close(handle);
    return NULL;
  }
  if (g_pcap_datalink(handle) != LOCKWIRE_DLT_EN10MB)
  {
    lockwire_native_set_error(-42, "Npcap link type is not DLT_EN10MB");
    g_pcap_close(handle);
    return NULL;
  }
  if (g_pcap_setnonblock(handle, 1, errbuf) != 0)
  {
    lockwire_native_set_error(-43,
                              errbuf[0] ? errbuf : "pcap_setnonblock failed");
    g_pcap_close(handle);
    return NULL;
  }
  return handle;
}

void lockwire_native_npcap_close_handle(struct lockwire_pcap *handle)
{
  if (g_pcap_close && handle)
  {
    g_pcap_close(handle);
  }
}

int lockwire_native_npcap_setnonblock_handle(struct lockwire_pcap *handle,
                                             int enable, char *errbuf)
{
  if (!g_pcap_setnonblock || !handle)
  {
    lockwire_native_set_error(-44, "Npcap nonblock handle unavailable");
    return -1;
  }
  return g_pcap_setnonblock(handle, enable, errbuf);
}

int lockwire_native_npcap_sendpacket_handle(struct lockwire_pcap *handle,
                                            const unsigned char *data,
                                            int length)
{
  if (!g_pcap_sendpacket || !handle)
  {
    lockwire_native_set_error(-45, "Npcap send handle unavailable");
    return -1;
  }
  return g_pcap_sendpacket(handle, data, length);
}

int lockwire_native_npcap_next_ex_handle(
    struct lockwire_pcap *handle, struct lockwire_pcap_pkthdr **header,
    const unsigned char **data)
{
  if (!g_pcap_next_ex || !handle)
  {
    lockwire_native_set_error(-46, "Npcap capture handle unavailable");
    return -1;
  }
  return g_pcap_next_ex(handle, header, data);
}

const char *lockwire_native_npcap_geterr_handle(struct lockwire_pcap *handle)
{
  return g_pcap_geterr && handle ? g_pcap_geterr(handle)
                                 : "Npcap handle unavailable";
}

int lockwire_native_npcap_compile_filter_handle(
    struct lockwire_pcap *handle, struct lockwire_bpf_program *program,
    const char *expression, int optimize, unsigned int netmask)
{
  if (!g_pcap_compile || !handle || !program || !expression)
  {
    lockwire_native_set_error(-47, "Npcap filter compile handle unavailable");
    return -1;
  }
  return g_pcap_compile(handle, program, expression, optimize, netmask);
}

int lockwire_native_npcap_setfilter_handle(
    struct lockwire_pcap *handle, struct lockwire_bpf_program *program)
{
  if (!g_pcap_setfilter || !handle || !program)
  {
    lockwire_native_set_error(-48, "Npcap filter handle unavailable");
    return -1;
  }
  return g_pcap_setfilter(handle, program);
}

void lockwire_native_npcap_freecode_handle(struct lockwire_bpf_program *program)
{
  if (g_pcap_freecode && program)
  {
    g_pcap_freecode(program);
  }
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_probe_implemented(void)
{
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_runtime_available(void)
{
  int initialized;
  AcquireSRWLockShared(&g_npcap_loader_lock);
  initialized = g_npcap_initialized;
  ReleaseSRWLockShared(&g_npcap_loader_lock);
  return initialized ? 1 : 0;
}

#endif
