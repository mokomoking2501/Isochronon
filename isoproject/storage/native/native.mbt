///|
/// Host directory implementation of the storage filesystem capability. The
/// root is supplied by composition and never selected from ProjectDocument.
pub struct NativeDirectoryStorageFileSystem {
  priv root : Bytes
}

///|
pub fn NativeDirectoryStorageFileSystem::open(
  root : String,
) -> NativeDirectoryStorageFileSystem raise @storage.ProjectStorageError {
  if root.is_empty() || root.contains("\u{0000}") {
    raise @storage.StorageIoFailure("native storage root is invalid")
  }
  let encoded = @utf8.encode(root)
  require_native_success(ffi_native_storage_open(encoded), "open root")
  { root: encoded }
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn write_file(
  self,
  key,
  bytes,
) -> Unit raise @storage.ProjectStorageError {
  @storage.validate_storage_file_key(key)
  require_native_success(
    ffi_native_storage_write(self.root, @utf8.encode(key), bytes),
    "write file",
  )
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn flush_file(
  self,
  key,
) -> Unit raise @storage.ProjectStorageError {
  @storage.validate_storage_file_key(key)
  require_native_success(
    ffi_native_storage_flush(self.root, @utf8.encode(key)),
    "flush file",
  )
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn read_file(
  self,
  key,
) -> Bytes? raise @storage.ProjectStorageError {
  @storage.validate_storage_file_key(key)
  let encoded = @utf8.encode(key)
  let status = ffi_native_storage_exists(self.root, encoded)
  if status < 0 {
    require_native_success(status, "stat file")
  }
  if status == 0 {
    return None
  }
  let bytes = ffi_native_storage_read(self.root, encoded)
  if bytes.length() == 0 {
    let code = ffi_native_storage_last_error_code()
    if code != 0 {
      require_native_success(code, "read file")
    }
  }
  Some(Bytes::from_array(bytes.to_array()))
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn list_files(
  self,
  prefix,
) -> Array[String] raise @storage.ProjectStorageError {
  @storage.validate_storage_file_prefix(prefix)
  let encoded = ffi_native_storage_list(self.root, @utf8.encode(prefix))
  let code = ffi_native_storage_last_error_code()
  if code != 0 {
    require_native_success(code, "list files")
  }
  if encoded.length() == 0 {
    return []
  }
  let text = @utf8.decode(encoded) catch {
    _ => raise @storage.StorageIoFailure("native file list is not UTF-8")
  }
  let values : Array[String] = []
  for value in text.split("\n") {
    if !value.is_empty() {
      let key = value.to_owned()
      @storage.validate_storage_file_key(key)
      if !key.has_prefix(prefix) {
        raise @storage.StorageIoFailure(
          "native file list escaped requested prefix",
        )
      }
      values.push(key)
    }
  }
  values.sort()
  values
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn remove_file(
  self,
  key,
) -> Unit raise @storage.ProjectStorageError {
  @storage.validate_storage_file_key(key)
  require_native_success(
    ffi_native_storage_remove(self.root, @utf8.encode(key)),
    "remove file",
  )
}

///|
fn require_native_success(
  status : Int,
  operation : String,
) -> Unit raise @storage.ProjectStorageError {
  if status != 0 {
    raise @storage.StorageIoFailure(
      "native storage " + operation + " failed (" + status.to_string() + ")",
    )
  }
}
