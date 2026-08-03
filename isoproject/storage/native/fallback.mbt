///|
/// Non-native shape of the host directory adapter. It preserves one public
/// interface across targets but fails closed before any filesystem effect.
pub struct NativeDirectoryStorageFileSystem {
  priv root : Bytes
}

///|
pub fn NativeDirectoryStorageFileSystem::open(
  root : String,
) -> NativeDirectoryStorageFileSystem raise @storage.ProjectStorageError {
  let unavailable : NativeDirectoryStorageFileSystem = {
    root: @utf8.encode(root),
  }
  ignore(unavailable)
  raise @storage.StorageIoFailure(
    "native directory storage is unavailable on this target",
  )
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn write_file(
  self,
  key,
  bytes,
) -> Unit raise @storage.ProjectStorageError {
  ignore(self.root)
  ignore(key)
  ignore(bytes)
  unavailable_native_directory_storage()
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn flush_file(
  self,
  key,
) -> Unit raise @storage.ProjectStorageError {
  ignore(self.root)
  ignore(key)
  unavailable_native_directory_storage()
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn read_file(
  self,
  key,
) -> Bytes? raise @storage.ProjectStorageError {
  ignore(self.root)
  ignore(key)
  unavailable_native_directory_storage()
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn list_files(
  self,
  prefix,
) -> Array[String] raise @storage.ProjectStorageError {
  ignore(self.root)
  ignore(prefix)
  unavailable_native_directory_storage()
}

///|
pub impl @storage.StorageFileSystem for NativeDirectoryStorageFileSystem with fn remove_file(
  self,
  key,
) -> Unit raise @storage.ProjectStorageError {
  ignore(self.root)
  ignore(key)
  unavailable_native_directory_storage()
}

///|
fn[T] unavailable_native_directory_storage() -> T raise @storage.ProjectStorageError {
  raise @storage.StorageIoFailure(
    "native directory storage is unavailable on this target",
  )
}
