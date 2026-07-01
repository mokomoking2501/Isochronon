#include "stub_common.h"

uint16_t lockwire_native_u16_to_network(int32_t value)
{
  uint16_t normalized = (uint16_t)(value & 0xffff);
  return (uint16_t)(((normalized & 0xff) << 8) | ((normalized >> 8) & 0xff));
}

uint16_t lockwire_native_u16_from_network(uint16_t value)
{
  return (uint16_t)(((value & 0xff) << 8) | ((value >> 8) & 0xff));
}
