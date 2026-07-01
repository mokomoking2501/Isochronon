#include "stub_common.h"

#if !defined(_WIN32)

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_probe_implemented(void)
{
  lockwire_native_set_error(-30, "Npcap probe is only available on Windows");
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_runtime_available(void)
{
  lockwire_native_set_error(-30, "Npcap runtime is only available on Windows");
  return 0;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_npcap_list_interfaces_text(void)
{
  lockwire_native_set_error(-30, "Npcap listing is only available on Windows");
  return moonbit_make_bytes(0, 0);
}

#endif
