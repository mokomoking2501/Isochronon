///|
pub(all) suberror NativeLeaseError {
  InvalidLeaseName(String)
  LeaseUnavailable(String)
  LeaseAlreadyReleased(String)
  LeaseReleaseFailed(String)
  SecureRandomUnavailable
  UtcClockUnavailable
} derive(Eq, Debug)

///|
pub struct NativeNamedMutexLease {
  priv name : String
  priv handle : NativeNamedMutexHandle
  priv mut released : Bool
}

///|
pub fn native_secure_random_32() -> Bytes raise NativeLeaseError {
  let value = ffi_native_secure_random_32()
  if value.length() != 32 {
    raise SecureRandomUnavailable
  }
  Bytes::from_array(value.to_array())
}

///|
/// Returns the host wall clock as nanoseconds since the Unix epoch.
///
/// This clock is suitable for persisted expiry metadata. It is not monotonic
/// and must not be used for process deadlines or runtime event ordering.
pub fn native_utc_now_ns() -> Int64 raise NativeLeaseError {
  let value = ffi_native_utc_now_ns()
  if value < 0L {
    raise UtcClockUnavailable
  }
  value
}

///|
pub fn NativeNamedMutexLease::acquire(
  name : String,
) -> NativeNamedMutexLease raise NativeLeaseError {
  let bytes = @utf8.encode(name)
  if bytes.is_empty() || bytes.length() > 240 || !valid_native_lease_name(bytes) {
    raise InvalidLeaseName(name)
  }
  let handle = ffi_named_mutex_acquire(bytes)
  if ffi_named_mutex_status(handle) != 1 {
    raise LeaseUnavailable(name)
  }
  { name, handle, released: false }
}

///|
pub fn NativeNamedMutexLease::name(self : NativeNamedMutexLease) -> String {
  self.name
}

///|
pub fn NativeNamedMutexLease::is_active(self : NativeNamedMutexLease) -> Bool {
  !self.released && ffi_named_mutex_status(self.handle) == 1
}

///|
pub fn NativeNamedMutexLease::release(
  self : NativeNamedMutexLease,
) -> Unit raise NativeLeaseError {
  if self.released {
    raise LeaseAlreadyReleased(self.name)
  }
  if ffi_named_mutex_release(self.handle) != 1 {
    raise LeaseReleaseFailed(self.name)
  }
  self.released = true
}

///|
fn valid_native_lease_name(bytes : Bytes) -> Bool {
  for byte in bytes {
    if !((byte >= b'a' && byte <= b'z') ||
      (byte >= b'A' && byte <= b'Z') ||
      (byte >= b'0' && byte <= b'9') ||
      byte == b'.' ||
      byte == b'-' ||
      byte == b'_' ||
      byte == b'\\') {
      return false
    }
  }
  true
}
