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
#include <string.h>

#pragma comment(lib, "Iphlpapi.lib")
#pragma comment(lib, "Ole32.lib")

#define LOCKWIRE_MAX_LISTED_INTERFACES 128

struct interface_text_entry
{
  char name[128];
  char description[512];
};

static size_t append_text(char *buffer, size_t capacity, size_t used,
                          const char *text)
{
  size_t length;
  if (!text || used >= capacity)
  {
    return used;
  }
  length = strlen(text);
  if (used + length >= capacity)
  {
    length = capacity - used - 1;
  }
  if (length > 0)
  {
    memcpy(buffer + used, text, length);
    used += length;
    buffer[used] = '\0';
  }
  return used;
}

static void format_npf_name(const GUID *guid, char *output, size_t capacity)
{
  static const char prefix[] = "\\Device\\NPF_";
  wchar_t wide[64];
  char utf8[64];
  int length;
  if (StringFromGUID2(guid, wide,
                      (int)(sizeof(wide) / sizeof(wide[0]))) <= 0)
  {
    output[0] = '\0';
    return;
  }
  length = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, wide, -1, utf8,
                               (int)sizeof(utf8), NULL, NULL);
  if (length <= 0 || sizeof(prefix) - 1 + (size_t)length > capacity)
  {
    output[0] = '\0';
    return;
  }
  memcpy(output, prefix, sizeof(prefix) - 1);
  memcpy(output + sizeof(prefix) - 1, utf8, (size_t)length);
}

static void sort_entries(struct interface_text_entry *entries, int count)
{
  int index;
  for (index = 1; index < count; ++index)
  {
    struct interface_text_entry value = entries[index];
    int cursor = index;
    while (cursor > 0 && _stricmp(entries[cursor - 1].name, value.name) > 0)
    {
      entries[cursor] = entries[cursor - 1];
      cursor -= 1;
    }
    entries[cursor] = value;
  }
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_list_interfaces_text(void)
{
  MIB_IF_TABLE2 *table = NULL;
  struct interface_text_entry entries[LOCKWIRE_MAX_LISTED_INTERFACES];
  char listing[65536] = {0};
  int count = 0;
  ULONG index;
  size_t used = 0;
  moonbit_bytes_t bytes;
  if (GetIfTable2(&table) != NO_ERROR || !table)
  {
    lockwire_native_set_error(-33, "GetIfTable2 failed");
    return moonbit_make_bytes(0, 0);
  }
  memset(entries, 0, sizeof(entries));
  for (index = 0; index < table->NumEntries &&
                  count < LOCKWIRE_MAX_LISTED_INTERFACES;
       ++index)
  {
    MIB_IF_ROW2 *row = &table->Table[index];
    if (row->Type != IF_TYPE_ETHERNET_CSMACD)
    {
      continue;
    }
    format_npf_name(&row->InterfaceGuid, entries[count].name,
                    sizeof(entries[count].name));
    if (WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, row->Description,
                            -1, entries[count].description,
                            (int)sizeof(entries[count].description), NULL,
                            NULL) <= 0)
    {
      entries[count].description[0] = '\0';
    }
    count += 1;
  }
  FreeMibTable(table);
  sort_entries(entries, count);
  for (index = 0; index < (ULONG)count; ++index)
  {
    used = append_text(listing, sizeof(listing), used, entries[index].name);
    used = append_text(listing, sizeof(listing), used, "\t");
    used = append_text(listing, sizeof(listing), used,
                       entries[index].description);
    used = append_text(listing, sizeof(listing), used, "\n");
  }
  bytes = moonbit_make_bytes((int32_t)used, 0);
  memcpy(bytes, listing, used);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return bytes;
}

#endif
