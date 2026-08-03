///|
/// Minimal infrastructure capability required by the three file-backed domain
/// stores. It carries no project, journal, artifact, or assurance semantics and
/// is therefore not a fourth domain storage port.
pub(open) trait StorageFileSystem {
  fn write_file(Self, String, Bytes) -> Unit raise ProjectStorageError
  fn flush_file(Self, String) -> Unit raise ProjectStorageError
  fn read_file(Self, String) -> Bytes? raise ProjectStorageError
  fn list_files(Self, String) -> Array[String] raise ProjectStorageError
  fn remove_file(Self, String) -> Unit raise ProjectStorageError
}

///|
const STORAGE_FILE_LIST_MAX_ENTRIES : Int = 65_536

///|
fn[F : StorageFileSystem] list_bounded_storage_files(
  filesystem : F,
  prefix : String,
) -> Array[String] raise ProjectStorageError {
  validate_storage_prefix(prefix)
  let listed = filesystem.list_files(prefix)
  if listed.length() > STORAGE_FILE_LIST_MAX_ENTRIES {
    raise StorageIoFailure("storage file listing exceeds bounded entry count")
  }
  let canonical = listed.copy()
  canonical.sort()
  for index in 0..<canonical.length() {
    let key = canonical[index]
    validate_storage_relative_key(key)
    if !key.has_prefix(prefix) || (index > 0 && canonical[index - 1] == key) {
      raise StorageIoFailure("storage file listing is invalid or duplicate")
    }
  }
  canonical
}

///|
priv struct MemoryStorageFile {
  key : String
  mut visible : Bytes
  mut durable : Bytes?
}

///|
/// Deterministic all-target basic filesystem used by embedded adapters and
/// power-loss contract tests. `reboot` retains only explicitly flushed bytes.
pub struct MemoryStorageFileSystem {
  priv files : Array[MemoryStorageFile]
  priv mut remaining_mutations_before_interrupt : Int?
}

///|
pub fn MemoryStorageFileSystem::new() -> MemoryStorageFileSystem {
  { files: [], remaining_mutations_before_interrupt: None }
}

///|
pub fn MemoryStorageFileSystem::interrupt_after_mutations(
  self : MemoryStorageFileSystem,
  successful_mutations : Int,
) -> Unit raise ProjectStorageError {
  if successful_mutations < 0 {
    raise InvalidStorageRecord("filesystem interruption count is negative")
  }
  self.remaining_mutations_before_interrupt = Some(successful_mutations)
}

///|
pub fn MemoryStorageFileSystem::clear_interruption(
  self : MemoryStorageFileSystem,
) -> Unit {
  self.remaining_mutations_before_interrupt = None
}

///|
pub fn MemoryStorageFileSystem::reboot(
  self : MemoryStorageFileSystem,
) -> MemoryStorageFileSystem {
  let rebooted = MemoryStorageFileSystem::new()
  for file in self.files {
    match file.durable {
      Some(bytes) =>
        rebooted.files.push({
          key: file.key,
          visible: copy_storage_bytes(bytes),
          durable: Some(copy_storage_bytes(bytes)),
        })
      None => ()
    }
  }
  rebooted
}

///|
pub fn MemoryStorageFileSystem::corrupt_durable_file(
  self : MemoryStorageFileSystem,
  key : String,
  replacement : Bytes,
) -> Unit raise ProjectStorageError {
  validate_storage_relative_key(key)
  for file in self.files {
    if file.key == key {
      file.visible = copy_storage_bytes(replacement)
      file.durable = Some(copy_storage_bytes(replacement))
      return
    }
  }
  raise StorageIoFailure("cannot corrupt missing memory file")
}

///|
pub fn MemoryStorageFileSystem::durable_paths(
  self : MemoryStorageFileSystem,
  prefix : String,
) -> Array[String] raise ProjectStorageError {
  validate_storage_prefix(prefix)
  let paths : Array[String] = []
  for file in self.files {
    if file.durable is Some(_) && file.key.has_prefix(prefix) {
      paths.push(file.key)
    }
  }
  paths.sort()
  paths
}

///|
fn MemoryStorageFileSystem::before_mutation(
  self : MemoryStorageFileSystem,
) -> Unit raise ProjectStorageError {
  match self.remaining_mutations_before_interrupt {
    Some(0) =>
      raise StorageTransactionInterrupted("injected filesystem interruption")
    Some(remaining) =>
      self.remaining_mutations_before_interrupt = Some(remaining - 1)
    None => ()
  }
}

///|
pub impl StorageFileSystem for MemoryStorageFileSystem with fn write_file(
  self,
  key,
  bytes,
) -> Unit raise ProjectStorageError {
  validate_storage_relative_key(key)
  self.before_mutation()
  for file in self.files {
    if file.key == key {
      file.visible = copy_storage_bytes(bytes)
      return
    }
  }
  self.files.push({ key, visible: copy_storage_bytes(bytes), durable: None })
}

///|
pub impl StorageFileSystem for MemoryStorageFileSystem with fn flush_file(
  self,
  key,
) -> Unit raise ProjectStorageError {
  validate_storage_relative_key(key)
  self.before_mutation()
  for file in self.files {
    if file.key == key {
      file.durable = Some(copy_storage_bytes(file.visible))
      return
    }
  }
  raise StorageIoFailure("cannot flush missing memory file")
}

///|
pub impl StorageFileSystem for MemoryStorageFileSystem with fn read_file(
  self,
  key,
) -> Bytes? raise ProjectStorageError {
  validate_storage_relative_key(key)
  for file in self.files {
    if file.key == key {
      return Some(copy_storage_bytes(file.visible))
    }
  }
  None
}

///|
pub impl StorageFileSystem for MemoryStorageFileSystem with fn list_files(
  self,
  prefix,
) -> Array[String] raise ProjectStorageError {
  validate_storage_prefix(prefix)
  let paths : Array[String] = []
  for file in self.files {
    if file.key.has_prefix(prefix) {
      paths.push(file.key)
    }
  }
  paths.sort()
  paths
}

///|
pub impl StorageFileSystem for MemoryStorageFileSystem with fn remove_file(
  self,
  key,
) -> Unit raise ProjectStorageError {
  validate_storage_relative_key(key)
  self.before_mutation()
  let retained : Array[MemoryStorageFile] = []
  for file in self.files {
    if file.key != key {
      retained.push(file)
    }
  }
  self.files.clear()
  self.files.push_iter(retained.iter())
}

///|
fn validate_storage_relative_key(
  key : String,
) -> Unit raise ProjectStorageError {
  if key.is_empty() ||
    key.length() > 512 ||
    key.has_prefix("/") ||
    key.has_suffix("/") ||
    key.contains("\\") {
    raise StorageIoFailure("invalid relative storage key")
  }
  let segments = key.split("/")
  for segment in segments {
    if !valid_storage_key_component(segment.to_owned()) {
      raise StorageIoFailure("invalid storage key component")
    }
  }
}

///|
pub fn validate_storage_file_key(
  key : String,
) -> Unit raise ProjectStorageError {
  validate_storage_relative_key(key)
}

///|
fn validate_storage_prefix(prefix : String) -> Unit raise ProjectStorageError {
  if prefix.is_empty() {
    return
  }
  let normalized = if prefix.has_suffix("/") {
    prefix[0:prefix.length() - 1].to_owned()
  } else {
    prefix
  }
  validate_storage_relative_key(normalized)
}

///|
pub fn validate_storage_file_prefix(
  prefix : String,
) -> Unit raise ProjectStorageError {
  validate_storage_prefix(prefix)
}
