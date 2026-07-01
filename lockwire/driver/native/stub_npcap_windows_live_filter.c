#include "stub_npcap_windows.h"

#if defined(_WIN32)

#include <stdint.h>

MOONBIT_FFI_EXPORT
int32_t lockwire_native_npcap_set_filter(int32_t fd, const char *expression,
                                         int32_t optimize, int32_t netmask)
{
  struct lockwire_pcap *handle = lockwire_native_npcap_live_handle_get(fd);
  struct lockwire_bpf_program program = {0};
  char exprbuf[LOCKWIRE_NPCAP_FILTER_MAX_EXPR_SIZE];
  if (!handle)
  {
    return -1;
  }
  if (!lockwire_native_npcap_copy_moonbit_bytes_to_c_string(
          expression, exprbuf, (int32_t)sizeof(exprbuf)))
  {
    lockwire_native_set_error(-80, "invalid Npcap filter expression");
    return -1;
  }
  if (lockwire_native_npcap_compile_filter_handle(
          handle, &program, exprbuf, optimize ? 1 : 0,
          (unsigned int)netmask) != 0)
  {
    lockwire_native_set_error(
        -81, lockwire_native_npcap_geterr_handle(handle));
    return -1;
  }
  if (lockwire_native_npcap_setfilter_handle(handle, &program) != 0)
  {
    lockwire_native_npcap_freecode_handle(&program);
    lockwire_native_set_error(
        -82, lockwire_native_npcap_geterr_handle(handle));
    return -1;
  }
  lockwire_native_npcap_freecode_handle(&program);
  lockwire_native_set_error(LOCKWIRE_NATIVE_OK, "ok");
  return 0;
}

#endif
