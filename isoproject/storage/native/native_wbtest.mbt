///|
extern "c" fn native_storage_temp_root_test_ffi() -> Bytes = "isochronon_native_storage_temp_root"

///|
#borrow(root)
extern "c" fn native_storage_cleanup_test_ffi(root : Bytes) -> Int = "isochronon_native_storage_cleanup"

///|
fn native_storage_test_root() -> (String, Bytes) {
  let encoded = native_storage_temp_root_test_ffi()
  if encoded.length() == 0 {
    abort(
      "native storage temp root failed: " +
      ffi_native_storage_last_error_code().to_string(),
    )
  }
  let root = try! @utf8.decode(encoded)
  (root, encoded)
}

///|
test "native host directory satisfies filesystem and artifact graph contract" {
  let (root, encoded_root) = native_storage_test_root()
  let filesystem = try! NativeDirectoryStorageFileSystem::open(root)
  @storage.StorageFileSystem::write_file(
    filesystem, "contract/value.frame", b"host-bytes",
  )
  @storage.StorageFileSystem::flush_file(filesystem, "contract/value.frame")
  assert_eq(
    @storage.StorageFileSystem::read_file(filesystem, "contract/value.frame"),
    Some(b"host-bytes"),
  )
  assert_eq(@storage.StorageFileSystem::list_files(filesystem, "contract/"), [
    "contract/value.frame",
  ])
  let storage = @storage.FileStorage::new(filesystem)
  let blob_digest = "6".repeat(64)
  let claim_digest = "7".repeat(64)
  @storage.ArtifactStore::put(
    storage,
    try! @storage.ArtifactGraphNode::evidence_blob(
      artifact_digest=blob_digest,
      canonical_payload=b"host-blob",
    ),
  )
  @storage.ArtifactStore::put(
    storage,
    try! @storage.ArtifactGraphNode::verification_claim(
      artifact_digest=claim_digest,
      references=[blob_digest],
      canonical_payload=b"host-claim",
    ),
  )
  @storage.ArtifactStore::pin_claim(storage, claim_digest)
  let reopened_filesystem = try! NativeDirectoryStorageFileSystem::open(root)
  let reopened = @storage.FileStorage::new(reopened_filesystem)
  assert_eq(
    @storage.ArtifactStore::resolve_claim_graph(reopened, claim_digest).reachable_digests(),
    [blob_digest, claim_digest],
  )
  @storage.StorageFileSystem::remove_file(
    reopened_filesystem, "contract/value.frame",
  )
  assert_true(
    @storage.StorageFileSystem::read_file(
      reopened_filesystem, "contract/value.frame",
    )
    is None,
  )
  assert_eq(native_storage_cleanup_test_ffi(encoded_root), 0)
}
