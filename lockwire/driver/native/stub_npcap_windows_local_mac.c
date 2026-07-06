#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* Minimal canonical Win32 IP_ADAPTER_INFO definition so we can resolve a NIC
 * MAC without statically linking iphapi.  Field order and sizes mirror the
 * Windows SDK (MAX_ADAPTER_NAME_LENGTH=256, MAX_ADAPTER_DESCRIPTION_LENGTH=128,
 * MAX_ADAPTER_ADDRESS_LENGTH=8, IP_ADDRESS_STRING=char[16]). */

#define LOCKWIRE_MAX_ADAPTER_NAME_LENGTH 256
#define LOCKWIRE_MAX_ADAPTER_DESCRIPTION_LENGTH 128
#define LOCKWIRE_MAX_ADAPTER_ADDRESS_LENGTH 8

typedef struct _lockwire_ip_addr_string {
  struct _lockwire_ip_addr_string *next;
  char ip_address[16];
  char ip_mask[16];
  uint32_t context;
} lockwire_ip_addr_string;

typedef struct _lockwire_ip_adapter_info {
  struct _lockwire_ip_adapter_info *next;
  uint32_t combo_index;
  char adapter_name[LOCKWIRE_MAX_ADAPTER_NAME_LENGTH + 1];
  char description[LOCKWIRE_MAX_ADAPTER_DESCRIPTION_LENGTH + 1];
  uint32_t address_length;
  uint32_t index;
  uint32_t type;
  uint32_t dhcp_enabled;
  lockwire_ip_addr_string *current_ip_address;
  lockwire_ip_addr_string ip_address_list;
  lockwire_ip_addr_string gateway_list;
  lockwire_ip_addr_string dhcp_server;
  uint32_t have_wins;
  lockwire_ip_addr_string primary_wins_server;
  lockwire_ip_addr_string secondary_wins_server;
  int64_t lease_obtained;
  int64_t lease_expires;
  unsigned char address[LOCKWIRE_MAX_ADAPTER_ADDRESS_LENGTH];
} lockwire_ip_adapter_info;

typedef DWORD(WINAPI *lockwire_get_adapters_info_fn)(
    lockwire_ip_adapter_info *, ULONG *);

/* Extract the "{GUID}" token from a "\Device\NPF_{GUID}" style pcap name.
 * Returns the number of bytes written into out_guid (0 if no GUID found). */
static int extract_guid_token(const char *pcap_name, char *out_guid,
                              int capacity)
{
  const char *start = strchr(pcap_name, '{');
  const char *end;
  int len;
  if (!start || capacity <= 0)
  {
    return 0;
  }
  end = strchr(start, '}');
  if (!end || end <= start)
  {
    return 0;
  }
  len = (int)(end - start) + 1;
  if (len >= capacity)
  {
    len = capacity - 1;
  }
  memcpy(out_guid, start, (size_t)len);
  out_guid[len] = '\0';
  return len;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_local_mac(const char *name)
{
  HMODULE iphlpapi;
  lockwire_get_adapters_info_fn get_adapters_info;
  lockwire_ip_adapter_info *info = NULL;
  lockwire_ip_adapter_info *cursor;
  ULONG size = 0;
  DWORD rc;
  char guid_a[128] = {0};
  char guid_b[128] = {0};
  moonbit_bytes_t out;
  int found = 0;
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  if (!name || !lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
                   name, guid_a, (int32_t)sizeof(guid_a)))
  {
    lockwire_native_set_error(-83, "invalid Npcap local_mac name");
    return moonbit_make_bytes(0, 0);
  }
  if (!extract_guid_token(guid_a, guid_a, (int)sizeof(guid_a)))
  {
    /* Fall back to the raw name if it is not an NPF device path. */
  }
  iphlpapi = LoadLibraryA("iphlpapi.dll");
  if (!iphlpapi)
  {
    lockwire_native_set_error(-84, "LoadLibrary(iphlpapi.dll) failed");
    return moonbit_make_bytes(0, 0);
  }
  get_adapters_info = (lockwire_get_adapters_info_fn)GetProcAddress(
      iphlpapi, "GetAdaptersInfo");
  if (!get_adapters_info)
  {
    FreeLibrary(iphlpapi);
    lockwire_native_set_error(-85, "GetAdaptersInfo unavailable");
    return moonbit_make_bytes(0, 0);
  }
  rc = get_adapters_info(NULL, &size);
  if (rc != 111 /* ERROR_BUFFER_OVERFLOW */ && size == 0)
  {
    FreeLibrary(iphlpapi);
    lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
    return moonbit_make_bytes(0, 0);
  }
  info = (lockwire_ip_adapter_info *)malloc(size ? size : 1);
  if (!info)
  {
    FreeLibrary(iphlpapi);
    lockwire_native_set_error(-86, "malloc failed for adapter info");
    return moonbit_make_bytes(0, 0);
  }
  if (get_adapters_info(info, &size) != 0)
  {
    free(info);
    FreeLibrary(iphlpapi);
    lockwire_native_set_error(-87, "GetAdaptersInfo failed");
    return moonbit_make_bytes(0, 0);
  }
  for (cursor = info; cursor != NULL; cursor = cursor->next)
  {
    if (guid_a[0] != '\0')
    {
      extract_guid_token(cursor->adapter_name, guid_b, (int)sizeof(guid_b));
      if (guid_b[0] == '\0' || strcmp(guid_a, guid_b) != 0)
      {
        continue;
      }
    }
    if (cursor->address_length >= 6)
    {
      out = moonbit_make_bytes(6, 0);
      memcpy(out, cursor->address, 6);
      found = 1;
      break;
    }
  }
  free(info);
  FreeLibrary(iphlpapi);
  if (!found)
  {
    lockwire_native_set_error(-88, "adapter MAC not found");
    return moonbit_make_bytes(0, 0);
  }
  return out;
}

#endif
