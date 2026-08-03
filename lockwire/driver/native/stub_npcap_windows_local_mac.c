#if !defined(_WIN32_WINNT) || _WIN32_WINNT < 0x0600
#undef _WIN32_WINNT
#define _WIN32_WINNT 0x0600
#endif
#if !defined(NTDDI_VERSION) || NTDDI_VERSION < 0x06000000
#undef NTDDI_VERSION
#define NTDDI_VERSION 0x06000000
#endif

#include "stub_npcap_windows.h"

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <winsock2.h>
#include <ws2ipdef.h>
#include <windows.h>
#include <iphlpapi.h>
#include <netioapi.h>
#include <ipifcons.h>
#include <objbase.h>

#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#pragma comment(lib, "Iphlpapi.lib")
#pragma comment(lib, "Ole32.lib")

static int guid_from_utf8(const char *text, GUID *guid)
{
  wchar_t wide[64];
  int count = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, text, -1,
                                  wide, (int)(sizeof(wide) / sizeof(wide[0])));
  return count > 0 && CLSIDFromString(wide, guid) == S_OK;
}

static int row_for_guid(const char *guid_text, MIB_IF_ROW2 *row)
{
  GUID guid;
  NET_LUID luid;
  if (!guid_from_utf8(guid_text, &guid) ||
      ConvertInterfaceGuidToLuid(&guid, &luid) != NO_ERROR)
  {
    return 0;
  }
  memset(row, 0, sizeof(*row));
  row->InterfaceLuid = luid;
  return GetIfEntry2(row) == NO_ERROR;
}

static int parse_mac(const char *text, unsigned char output[6])
{
  int index;
  if (!text || strlen(text) != 17)
  {
    return 0;
  }
  for (index = 0; index < 6; ++index)
  {
    char pair[3];
    char *end = NULL;
    unsigned long value;
    if (index < 5 && text[index * 3 + 2] != ':')
    {
      return 0;
    }
    pair[0] = text[index * 3];
    pair[1] = text[index * 3 + 1];
    pair[2] = '\0';
    value = strtoul(pair, &end, 16);
    if (!end || *end != '\0' || value > 255)
    {
      return 0;
    }
    output[index] = (unsigned char)value;
  }
  return 1;
}

static int extract_guid_token(const char *pcap_name, char *out_guid,
                              int capacity)
{
  const char *start = strchr(pcap_name, '{');
  const char *end;
  int length;
  if (!start || capacity <= 0)
  {
    return 0;
  }
  end = strchr(start, '}');
  if (!end || end <= start)
  {
    return 0;
  }
  length = (int)(end - start) + 1;
  if (length >= capacity)
  {
    return 0;
  }
  memcpy(out_guid, start, (size_t)length);
  out_guid[length] = '\0';
  return length;
}

int lockwire_native_npcap_verify_interface_identity(
    const char *name, const char *guid, const char *luid_text,
    int32_t interface_index, const char *current_mac,
    const char *permanent_mac, int32_t physical_medium,
    int32_t media_connect_state,
    int64_t transmit_speed_bps, int64_t receive_speed_bps)
{
  MIB_IF_ROW2 row;
  GUID expected_guid;
  unsigned char expected_current[6];
  unsigned char expected_permanent[6];
  unsigned __int64 expected_luid;
  char *end = NULL;
  char expected_name[128];
  static const char prefix[] = "\\Device\\NPF_";
  size_t guid_length = guid ? strlen(guid) : 0;
  if (!name || !guid || !luid_text || guid_length == 0 ||
      sizeof(prefix) + guid_length > sizeof(expected_name) ||
      !guid_from_utf8(guid, &expected_guid) ||
      media_connect_state != MediaConnectStateConnected ||
      !parse_mac(current_mac, expected_current) ||
      !parse_mac(permanent_mac, expected_permanent))
  {
    lockwire_native_set_error(-83, "invalid declared Npcap interface identity");
    return 0;
  }
  memcpy(expected_name, prefix, sizeof(prefix) - 1);
  memcpy(expected_name + sizeof(prefix) - 1, guid, guid_length + 1);
  if (_stricmp(name, expected_name) != 0)
  {
    lockwire_native_set_error(-83, "Npcap name/GUID identity mismatch");
    return 0;
  }
  expected_luid = _strtoui64(luid_text, &end, 10);
  if (!end || *end != '\0' || expected_luid == 0 ||
      !row_for_guid(guid, &row))
  {
    lockwire_native_set_error(-84, "GetIfEntry2 interface lookup failed");
    return 0;
  }
  if (row.InterfaceLuid.Value != expected_luid ||
      row.InterfaceIndex != (NET_IFINDEX)interface_index ||
      memcmp(&row.InterfaceGuid, &expected_guid, sizeof(GUID)) != 0 ||
      row.PhysicalAddressLength != 6 ||
      memcmp(row.PhysicalAddress, expected_current, 6) != 0 ||
      memcmp(row.PermanentPhysicalAddress, expected_permanent, 6) != 0 ||
      memcmp(row.PhysicalAddress, row.PermanentPhysicalAddress, 6) != 0 ||
      row.Type != IF_TYPE_ETHERNET_CSMACD ||
      (int)row.PhysicalMediumType != physical_medium ||
      (int)row.MediaConnectState != media_connect_state ||
      row.OperStatus != IfOperStatusUp ||
      row.TransmitLinkSpeed != (ULONG64)transmit_speed_bps ||
      row.ReceiveLinkSpeed != (ULONG64)receive_speed_bps)
  {
    lockwire_native_set_error(-85,
                              "actual Windows interface facts do not match binding");
    return 0;
  }
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_local_mac(const char *name)
{
  char name_buffer[1024];
  char guid[64];
  MIB_IF_ROW2 row;
  moonbit_bytes_t output;
  if (!lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
          name, name_buffer, (int32_t)sizeof(name_buffer)) ||
      !extract_guid_token(name_buffer, guid, (int)sizeof(guid)) ||
      !row_for_guid(guid, &row) || row.PhysicalAddressLength != 6)
  {
    lockwire_native_set_error(-86, "GetIfEntry2 local MAC lookup failed");
    return moonbit_make_bytes(0, 0);
  }
  output = moonbit_make_bytes(6, 0);
  memcpy(output, row.PhysicalAddress, 6);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return output;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_reobserve_binding(
    const char *name, const char *guid, const char *luid_text,
    int32_t interface_index, const char *current_mac,
    const char *permanent_mac, int32_t physical_medium,
    int32_t media_connect_state, int64_t transmit_speed_bps,
    int64_t receive_speed_bps)
{
  char name_buffer[1024];
  char guid_buffer[64];
  char luid_buffer[64];
  char current_mac_buffer[32];
  char permanent_mac_buffer[32];
  if (!lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
          name, name_buffer, (int32_t)sizeof(name_buffer)) ||
      !lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
          guid, guid_buffer, (int32_t)sizeof(guid_buffer)) ||
      !lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
          luid_text, luid_buffer, (int32_t)sizeof(luid_buffer)) ||
      !lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
          current_mac, current_mac_buffer,
          (int32_t)sizeof(current_mac_buffer)) ||
      !lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
          permanent_mac, permanent_mac_buffer,
          (int32_t)sizeof(permanent_mac_buffer))) {
    lockwire_native_set_error(-83, "Npcap re-observation text is invalid");
    return 0;
  }
  return lockwire_native_npcap_verify_interface_identity(
      name_buffer, guid_buffer, luid_buffer, interface_index,
      current_mac_buffer, permanent_mac_buffer, physical_medium,
      media_connect_state, transmit_speed_bps, receive_speed_bps);
}

#endif
