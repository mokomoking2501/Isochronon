#include <moonbit.h>
#include <limits.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <bcrypt.h>
#include <winver.h>

#pragma comment(lib, "Bcrypt.lib")
#pragma comment(lib, "Version.lib")

typedef struct lockwire_native_process {
  HANDLE process;
  HANDLE thread;
  HANDLE job;
  HANDLE stdout_read;
  HANDLE stderr_read;
  HANDLE stdin_thread;
  DWORD pid;
  DWORD exit_code;
  int valid;
  int terminated;
  int stdout_eof;
  int stderr_eof;
  int32_t stdout_limit;
  int32_t stderr_limit;
  int32_t stdout_total;
  int32_t stderr_total;
  SRWLOCK error_lock;
  int stdin_failed;
  int32_t error_code;
  char error_message[512];
} lockwire_native_process;

typedef struct lockwire_stdin_writer {
  HANDLE pipe;
  uint8_t *bytes;
  DWORD length;
  lockwire_native_process *owner;
} lockwire_stdin_writer;

static void lockwire_process_set_error(lockwire_native_process *process,
                                       int32_t code,
                                       const char *message)
{
  if (!process) {
    return;
  }
  AcquireSRWLockExclusive(&process->error_lock);
  process->error_code = code;
  if (!message) {
    process->error_message[0] = '\0';
  } else {
    strncpy_s(process->error_message, sizeof(process->error_message), message,
              _TRUNCATE);
  }
  ReleaseSRWLockExclusive(&process->error_lock);
}

static void lockwire_process_clear_error(lockwire_native_process *process)
{
  if (!process) {
    return;
  }
  AcquireSRWLockExclusive(&process->error_lock);
  if (!process->stdin_failed) {
    process->error_code = 0;
    process->error_message[0] = '\0';
  }
  ReleaseSRWLockExclusive(&process->error_lock);
}

static void lockwire_process_set_stdin_error(lockwire_native_process *process,
                                             int32_t code,
                                             const char *message)
{
  if (!process) {
    return;
  }
  AcquireSRWLockExclusive(&process->error_lock);
  process->stdin_failed = 1;
  process->error_code = code;
  strncpy_s(process->error_message, sizeof(process->error_message), message,
            _TRUNCATE);
  ReleaseSRWLockExclusive(&process->error_lock);
}

static int lockwire_process_has_stdin_error(lockwire_native_process *process)
{
  int failed;
  if (!process) {
    return 0;
  }
  AcquireSRWLockShared(&process->error_lock);
  failed = process->stdin_failed;
  ReleaseSRWLockShared(&process->error_lock);
  return failed;
}

static void lockwire_process_close_handle(HANDLE *handle)
{
  if (handle && *handle && *handle != INVALID_HANDLE_VALUE) {
    CloseHandle(*handle);
    *handle = NULL;
  }
}

static int lockwire_process_is_running(lockwire_native_process *process)
{
  DWORD code = 0;
  if (!process || !process->process ||
      !GetExitCodeProcess(process->process, &code)) {
    return 0;
  }
  if (code == STILL_ACTIVE) {
    return 1;
  }
  process->exit_code = code;
  return 0;
}

static void lockwire_process_destroy(void *value)
{
  lockwire_native_process *process = (lockwire_native_process *)value;
  int terminated = 0;
  if (!process) {
    return;
  }
  if (lockwire_process_is_running(process)) {
    if (process->job) {
      terminated = TerminateJobObject(process->job, 0xC000013AL) != 0;
    }
    if (!terminated && process->process) {
      TerminateProcess(process->process, 0xC000013AL);
    }
    WaitForSingleObject(process->process, INFINITE);
  }
  if (process->stdin_thread) {
    CancelSynchronousIo(process->stdin_thread);
    WaitForSingleObject(process->stdin_thread, INFINITE);
  }
  lockwire_process_close_handle(&process->stdin_thread);
  lockwire_process_close_handle(&process->stdout_read);
  lockwire_process_close_handle(&process->stderr_read);
  lockwire_process_close_handle(&process->thread);
  lockwire_process_close_handle(&process->process);
  lockwire_process_close_handle(&process->job);
}

static int lockwire_utf8_to_wide(const char *input, size_t input_length,
                                 wchar_t *output, DWORD capacity)
{
  int count;
  if (!input || input_length == 0 || input_length > INT_MAX || !output ||
      capacity < 2) {
    return 0;
  }
  count = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, input,
                              (int)input_length, output, (int)capacity - 1);
  if (count <= 0) {
    return 0;
  }
  for (int index = 0; index < count; index++) {
    if (output[index] == L'\0') {
      return 0;
    }
  }
  output[count] = L'\0';
  return 1;
}

static int lockwire_sha256_file(const wchar_t *path, char output[65])
{
  HANDLE file = INVALID_HANDLE_VALUE;
  BCRYPT_ALG_HANDLE algorithm = NULL;
  BCRYPT_HASH_HANDLE hash = NULL;
  PUCHAR object = NULL;
  DWORD object_length = 0;
  DWORD hash_length = 0;
  DWORD result_length = 0;
  uint8_t digest[32];
  uint8_t buffer[65536];
  DWORD read = 0;
  int ok = 0;
  static const char hex[] = "0123456789abcdef";

  file = CreateFileW(path, GENERIC_READ,
                     FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE,
                     NULL, OPEN_EXISTING,
                     FILE_ATTRIBUTE_NORMAL | FILE_FLAG_SEQUENTIAL_SCAN, NULL);
  if (file == INVALID_HANDLE_VALUE) {
    goto cleanup;
  }
  if (BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_SHA256_ALGORITHM, NULL, 0) <
      0) {
    goto cleanup;
  }
  if (BCryptGetProperty(algorithm, BCRYPT_OBJECT_LENGTH,
                        (PUCHAR)&object_length, sizeof(object_length),
                        &result_length, 0) < 0 ||
      BCryptGetProperty(algorithm, BCRYPT_HASH_LENGTH, (PUCHAR)&hash_length,
                        sizeof(hash_length), &result_length, 0) < 0 ||
      hash_length != sizeof(digest)) {
    goto cleanup;
  }
  object = (PUCHAR)HeapAlloc(GetProcessHeap(), 0, object_length);
  if (!object || BCryptCreateHash(algorithm, &hash, object, object_length, NULL,
                                  0, 0) < 0) {
    goto cleanup;
  }
  for (;;) {
    if (!ReadFile(file, buffer, sizeof(buffer), &read, NULL)) {
      goto cleanup;
    }
    if (read == 0) {
      break;
    }
    if (BCryptHashData(hash, buffer, read, 0) < 0) {
      goto cleanup;
    }
  }
  if (BCryptFinishHash(hash, digest, sizeof(digest), 0) < 0) {
    goto cleanup;
  }
  for (int i = 0; i < 32; i++) {
    output[i * 2] = hex[digest[i] >> 4];
    output[i * 2 + 1] = hex[digest[i] & 0x0F];
  }
  output[64] = '\0';
  ok = 1;

cleanup:
  if (hash) {
    BCryptDestroyHash(hash);
  }
  if (object) {
    HeapFree(GetProcessHeap(), 0, object);
  }
  if (algorithm) {
    BCryptCloseAlgorithmProvider(algorithm, 0);
  }
  if (file != INVALID_HANDLE_VALUE) {
    CloseHandle(file);
  }
  return ok;
}

static int lockwire_file_version(const wchar_t *path, char output[128])
{
  DWORD unused = 0;
  DWORD size = GetFileVersionInfoSizeW(path, &unused);
  uint8_t *data = NULL;
  VS_FIXEDFILEINFO *info = NULL;
  UINT info_size = 0;
  unsigned major, minor, patch, build;
  int written;
  if (size == 0) {
    return 0;
  }
  data = (uint8_t *)HeapAlloc(GetProcessHeap(), 0, size);
  if (!data || !GetFileVersionInfoW(path, 0, size, data) ||
      !VerQueryValueW(data, L"\\", (LPVOID *)&info, &info_size) ||
      !info || info_size < sizeof(VS_FIXEDFILEINFO)) {
    if (data) {
      HeapFree(GetProcessHeap(), 0, data);
    }
    return 0;
  }
  major = HIWORD(info->dwFileVersionMS);
  minor = LOWORD(info->dwFileVersionMS);
  patch = HIWORD(info->dwFileVersionLS);
  build = LOWORD(info->dwFileVersionLS);
  if (build == 0) {
    written = snprintf(output, 128, "%u.%u.%u", major, minor, patch);
  } else {
    written = snprintf(output, 128, "%u.%u.%u.%u", major, minor, patch,
                       build);
  }
  HeapFree(GetProcessHeap(), 0, data);
  return written > 0;
}

static uint32_t lockwire_read_u32(const uint8_t *bytes)
{
  return ((uint32_t)bytes[0] << 24) | ((uint32_t)bytes[1] << 16) |
         ((uint32_t)bytes[2] << 8) | (uint32_t)bytes[3];
}

static int lockwire_append_wchar(wchar_t *output, size_t capacity,
                                 size_t *length, wchar_t value)
{
  if (*length + 1 >= capacity) {
    return 0;
  }
  output[(*length)++] = value;
  output[*length] = L'\0';
  return 1;
}

static int lockwire_append_quoted_arg(wchar_t *output, size_t capacity,
                                      size_t *length, const wchar_t *argument)
{
  size_t backslashes = 0;
  if (*length != 0 && !lockwire_append_wchar(output, capacity, length, L' ')) {
    return 0;
  }
  if (!lockwire_append_wchar(output, capacity, length, L'"')) {
    return 0;
  }
  for (const wchar_t *cursor = argument;; cursor++) {
    wchar_t value = *cursor;
    if (value == L'\\') {
      backslashes++;
      continue;
    }
    if (value == L'"') {
      for (size_t i = 0; i < backslashes * 2 + 1; i++) {
        if (!lockwire_append_wchar(output, capacity, length, L'\\')) {
          return 0;
        }
      }
      backslashes = 0;
      if (!lockwire_append_wchar(output, capacity, length, L'"')) {
        return 0;
      }
      continue;
    }
    if (value == L'\0') {
      for (size_t i = 0; i < backslashes * 2; i++) {
        if (!lockwire_append_wchar(output, capacity, length, L'\\')) {
          return 0;
        }
      }
      return lockwire_append_wchar(output, capacity, length, L'"');
    }
    for (size_t i = 0; i < backslashes; i++) {
      if (!lockwire_append_wchar(output, capacity, length, L'\\')) {
        return 0;
      }
    }
    backslashes = 0;
    if (!lockwire_append_wchar(output, capacity, length, value)) {
      return 0;
    }
  }
}

static int lockwire_build_command_line(const wchar_t *path,
                                       const uint8_t *blob,
                                       size_t blob_length,
                                       wchar_t **result)
{
  wchar_t *command = NULL;
  wchar_t *argument = NULL;
  size_t offset = 0;
  size_t command_length = 0;
  uint32_t count;
  const size_t capacity = 32767;
  if (!blob || blob_length < 4 || !result) {
    return 0;
  }
  count = lockwire_read_u32(blob);
  offset = 4;
  if (count == 0 || count > 64) {
    return 0;
  }
  command = (wchar_t *)HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY,
                                 capacity * sizeof(wchar_t));
  if (!command ||
      !lockwire_append_quoted_arg(command, capacity, &command_length, path)) {
    goto failure;
  }
  for (uint32_t index = 0; index < count; index++) {
    uint32_t byte_length;
    int wide_length;
    if (offset + 4 > blob_length) {
      goto failure;
    }
    byte_length = lockwire_read_u32(blob + offset);
    offset += 4;
    if (byte_length > 4096 || offset + byte_length > blob_length) {
      goto failure;
    }
    wide_length = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                      (const char *)(blob + offset),
                                      (int)byte_length, NULL, 0);
    if (wide_length < 0 || wide_length > 4096) {
      goto failure;
    }
    argument = (wchar_t *)HeapAlloc(GetProcessHeap(), HEAP_ZERO_MEMORY,
                                    (wide_length + 1) * sizeof(wchar_t));
    if (!argument ||
        (byte_length > 0 &&
         MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                             (const char *)(blob + offset), (int)byte_length,
                             argument, wide_length) != wide_length) ||
        !lockwire_append_quoted_arg(command, capacity, &command_length,
                                    argument)) {
      goto failure;
    }
    HeapFree(GetProcessHeap(), 0, argument);
    argument = NULL;
    offset += byte_length;
  }
  if (offset != blob_length) {
    goto failure;
  }
  *result = command;
  return 1;

failure:
  if (argument) {
    HeapFree(GetProcessHeap(), 0, argument);
  }
  if (command) {
    HeapFree(GetProcessHeap(), 0, command);
  }
  return 0;
}

static DWORD WINAPI lockwire_stdin_writer_thread(LPVOID parameter)
{
  lockwire_stdin_writer *writer = (lockwire_stdin_writer *)parameter;
  DWORD offset = 0;
  while (writer && offset < writer->length) {
    DWORD written = 0;
    DWORD chunk = writer->length - offset;
    if (chunk > 65536) {
      chunk = 65536;
    }
    if (!WriteFile(writer->pipe, writer->bytes + offset, chunk, &written, NULL) ||
        written == 0) {
      DWORD code = GetLastError();
      /* The loop never writes after offset reaches length, so a broken pipe
       * here means the child closed stdin before consuming the bounded input. */
      lockwire_process_set_stdin_error(
          writer->owner,
          (int32_t)(code == ERROR_SUCCESS ? ERROR_WRITE_FAULT : code),
          "stdin writer failed before all input was consumed");
      break;
    }
    offset += written;
  }
  if (writer) {
    lockwire_process_close_handle(&writer->pipe);
    if (writer->bytes) {
      SecureZeroMemory(writer->bytes, writer->length);
      HeapFree(GetProcessHeap(), 0, writer->bytes);
    }
    HeapFree(GetProcessHeap(), 0, writer);
  }
  return 0;
}

static int lockwire_verify_tool(const wchar_t *path, const char *version,
                                const char *sha256)
{
  char actual_hash[65];
  char actual_version[128];
  if (!lockwire_sha256_file(path, actual_hash)) {
    return 0;
  }
  if (strcmp(version, "sha256-only") == 0) {
    return strcmp(actual_hash, sha256) == 0;
  }
  if (!lockwire_file_version(path, actual_version)) {
    return 0;
  }
  return strcmp(actual_hash, sha256) == 0 && strcmp(actual_version, version) == 0;
}

MOONBIT_FFI_EXPORT int32_t lockwire_native_process_verify_tool(
    moonbit_bytes_t path_bytes, moonbit_bytes_t version_bytes,
    moonbit_bytes_t sha256_bytes)
{
  wchar_t path[1024];
  char version[129];
  char sha256[65];
  size_t path_length = Moonbit_array_length(path_bytes);
  size_t version_length = Moonbit_array_length(version_bytes);
  size_t sha256_length = Moonbit_array_length(sha256_bytes);
  if (version_length == 0 || version_length >= sizeof(version) ||
      sha256_length != 64 ||
      !lockwire_utf8_to_wide((const char *)path_bytes, path_length, path,
                             1024)) {
    return 0;
  }
  memcpy(version, version_bytes, version_length);
  version[version_length] = '\0';
  memcpy(sha256, sha256_bytes, sha256_length);
  sha256[sha256_length] = '\0';
  return lockwire_verify_tool(path, version, sha256) ? 1 : 0;
}

MOONBIT_FFI_EXPORT
lockwire_native_process *lockwire_native_process_spawn(
    moonbit_bytes_t path_bytes, moonbit_bytes_t version_bytes,
    moonbit_bytes_t sha256_bytes, moonbit_bytes_t argv_blob,
    moonbit_bytes_t stdin_bytes, int32_t stdout_limit, int32_t stderr_limit)
{
  lockwire_native_process *process =
      (lockwire_native_process *)moonbit_make_external_object(
          lockwire_process_destroy, sizeof(lockwire_native_process));
  wchar_t path[1024];
  wchar_t image_path[1024];
  wchar_t working_directory[1024];
  wchar_t *command_line = NULL;
  wchar_t empty_environment[2] = {L'\0', L'\0'};
  SECURITY_ATTRIBUTES security;
  STARTUPINFOEXW startup;
  PROCESS_INFORMATION info;
  JOBOBJECT_EXTENDED_LIMIT_INFORMATION job_limit;
  HANDLE stdout_write = NULL;
  HANDLE stderr_write = NULL;
  HANDLE stdin_read = NULL;
  HANDLE stdin_write = NULL;
  HANDLE inherited_handles[3];
  LPPROC_THREAD_ATTRIBUTE_LIST attribute_list = NULL;
  SIZE_T attribute_bytes = 0;
  int attribute_initialized = 0;
  DWORD image_length = 1024;
  lockwire_stdin_writer *writer = NULL;
  size_t path_length = Moonbit_array_length(path_bytes);
  size_t version_length = Moonbit_array_length(version_bytes);
  size_t sha256_length = Moonbit_array_length(sha256_bytes);
  size_t stdin_length = Moonbit_array_length(stdin_bytes);
  size_t argv_length = Moonbit_array_length(argv_blob);
  char version[129];
  char sha256[65];

  memset(process, 0, sizeof(*process));
  InitializeSRWLock(&process->error_lock);
  process->stdout_limit = stdout_limit;
  process->stderr_limit = stderr_limit;
  process->exit_code = (DWORD)-1;
  memset(&security, 0, sizeof(security));
  memset(&startup, 0, sizeof(startup));
  memset(&info, 0, sizeof(info));
  memset(&job_limit, 0, sizeof(job_limit));
  security.nLength = sizeof(security);
  security.bInheritHandle = TRUE;
  startup.StartupInfo.cb = sizeof(startup);

  if (stdout_limit <= 0 || stderr_limit <= 0 || version_length == 0 ||
      version_length >= sizeof(version) || sha256_length != 64 ||
      stdin_length > UINT32_MAX ||
      !lockwire_utf8_to_wide((const char *)path_bytes, path_length, path,
                             1024)) {
    lockwire_process_set_error(process, ERROR_INVALID_DATA,
                               "tool identity or bounds rejected");
    goto failure;
  }
  memcpy(version, version_bytes, version_length);
  version[version_length] = '\0';
  memcpy(sha256, sha256_bytes, sha256_length);
  sha256[sha256_length] = '\0';
  if (!lockwire_verify_tool(path, version, sha256) ||
      !lockwire_build_command_line(path, (const uint8_t *)argv_blob,
                                   argv_length, &command_line)) {
    lockwire_process_set_error(process, ERROR_INVALID_DATA,
                               "tool identity or argv rejected");
    goto failure;
  }
  wcscpy_s(working_directory, 1024, path);
  wchar_t *slash = wcsrchr(working_directory, L'\\');
  if (!slash || slash == working_directory + 2) {
    lockwire_process_set_error(process, ERROR_INVALID_NAME,
                               "tool working directory rejected");
    goto failure;
  }
  *slash = L'\0';
  if (!CreatePipe(&process->stdout_read, &stdout_write, &security, 0) ||
      !SetHandleInformation(process->stdout_read, HANDLE_FLAG_INHERIT, 0) ||
      !CreatePipe(&process->stderr_read, &stderr_write, &security, 0) ||
      !SetHandleInformation(process->stderr_read, HANDLE_FLAG_INHERIT, 0) ||
      !CreatePipe(&stdin_read, &stdin_write, &security, 0) ||
      !SetHandleInformation(stdin_write, HANDLE_FLAG_INHERIT, 0)) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "pipe creation failed");
    goto failure;
  }
  startup.StartupInfo.dwFlags = STARTF_USESTDHANDLES;
  startup.StartupInfo.hStdInput = stdin_read;
  startup.StartupInfo.hStdOutput = stdout_write;
  startup.StartupInfo.hStdError = stderr_write;
  inherited_handles[0] = stdin_read;
  inherited_handles[1] = stdout_write;
  inherited_handles[2] = stderr_write;
  InitializeProcThreadAttributeList(NULL, 1, 0, &attribute_bytes);
  if (attribute_bytes == 0) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "process handle-list sizing failed");
    goto failure;
  }
  attribute_list = (LPPROC_THREAD_ATTRIBUTE_LIST)HeapAlloc(
      GetProcessHeap(), 0, attribute_bytes);
  if (!attribute_list) {
    lockwire_process_set_error(process, ERROR_OUTOFMEMORY,
                               "process handle-list allocation failed");
    goto failure;
  }
  if (!InitializeProcThreadAttributeList(attribute_list, 1, 0,
                                         &attribute_bytes)) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "process handle-list initialization failed");
    goto failure;
  }
  attribute_initialized = 1;
  if (!UpdateProcThreadAttribute(
          attribute_list, 0, PROC_THREAD_ATTRIBUTE_HANDLE_LIST,
          inherited_handles, sizeof(inherited_handles), NULL, NULL)) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "process handle-list update failed");
    goto failure;
  }
  startup.lpAttributeList = attribute_list;
  process->job = CreateJobObjectW(NULL, NULL);
  if (!process->job) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "job creation failed");
    goto failure;
  }
  job_limit.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE;
  if (!SetInformationJobObject(process->job, JobObjectExtendedLimitInformation,
                               &job_limit, sizeof(job_limit)) ||
      !CreateProcessW(path, command_line, NULL, NULL, TRUE,
                      CREATE_NO_WINDOW | CREATE_UNICODE_ENVIRONMENT |
                          CREATE_SUSPENDED | EXTENDED_STARTUPINFO_PRESENT,
                      empty_environment, working_directory,
                      &startup.StartupInfo, &info)) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "CreateProcessW failed");
    goto failure;
  }
  DeleteProcThreadAttributeList(attribute_list);
  HeapFree(GetProcessHeap(), 0, attribute_list);
  attribute_list = NULL;
  attribute_initialized = 0;
  process->process = info.hProcess;
  process->thread = info.hThread;
  process->pid = info.dwProcessId;
  lockwire_process_close_handle(&stdin_read);
  lockwire_process_close_handle(&stdout_write);
  lockwire_process_close_handle(&stderr_write);
  if (!AssignProcessToJobObject(process->job, process->process) ||
      !QueryFullProcessImageNameW(process->process, 0, image_path,
                                  &image_length) ||
      _wcsicmp(image_path, path) != 0 ||
      !lockwire_verify_tool(path, version, sha256)) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "spawned image identity rejected");
    goto failure;
  }
  if (stdin_length == 0) {
    lockwire_process_close_handle(&stdin_write);
  } else {
    writer = (lockwire_stdin_writer *)HeapAlloc(
        GetProcessHeap(), HEAP_ZERO_MEMORY, sizeof(lockwire_stdin_writer));
    if (!writer) {
      lockwire_process_set_error(process, ERROR_OUTOFMEMORY,
                                 "stdin writer allocation failed");
      goto failure;
    }
    writer->bytes =
        (uint8_t *)HeapAlloc(GetProcessHeap(), 0, stdin_length);
    if (!writer->bytes) {
      lockwire_process_set_error(process, ERROR_OUTOFMEMORY,
                                 "stdin buffer allocation failed");
      goto failure;
    }
    memcpy(writer->bytes, stdin_bytes, stdin_length);
    writer->length = (DWORD)stdin_length;
    writer->pipe = stdin_write;
    writer->owner = process;
    stdin_write = NULL;
  }
  if (ResumeThread(process->thread) == (DWORD)-1) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "process resume failed");
    goto failure;
  }
  if (writer) {
    process->stdin_thread = CreateThread(NULL, 0, lockwire_stdin_writer_thread,
                                         writer, 0, NULL);
    if (!process->stdin_thread) {
      lockwire_process_set_error(process, (int32_t)GetLastError(),
                                 "stdin thread creation failed");
      goto failure;
    }
    writer = NULL;
  }
  if (command_line) {
    HeapFree(GetProcessHeap(), 0, command_line);
  }
  process->valid = 1;
  return process;

failure:
  if (attribute_list) {
    if (attribute_initialized) {
      DeleteProcThreadAttributeList(attribute_list);
    }
    HeapFree(GetProcessHeap(), 0, attribute_list);
    attribute_list = NULL;
  }
  if (process->process) {
    if (process->job) {
      TerminateJobObject(process->job, 0xC000013AL);
    } else {
      TerminateProcess(process->process, 0xC000013AL);
    }
    WaitForSingleObject(process->process, 2000);
  }
  if (writer) {
    if (writer->pipe) {
      CloseHandle(writer->pipe);
    }
    if (writer->bytes) {
      SecureZeroMemory(writer->bytes, writer->length);
      HeapFree(GetProcessHeap(), 0, writer->bytes);
    }
    HeapFree(GetProcessHeap(), 0, writer);
  }
  lockwire_process_close_handle(&stdin_read);
  lockwire_process_close_handle(&stdin_write);
  lockwire_process_close_handle(&stdout_write);
  lockwire_process_close_handle(&stderr_write);
  if (command_line) {
    HeapFree(GetProcessHeap(), 0, command_line);
  }
  return process;
}

static moonbit_bytes_t lockwire_process_read_pipe(
    lockwire_native_process *process, HANDLE pipe, int32_t requested,
    int32_t *total, int32_t limit, int *eof, const char *label)
{
  moonbit_bytes_t output;
  DWORD available = 0;
  DWORD read = 0;
  int32_t remaining;
  lockwire_process_clear_error(process);
  if (!process || !process->valid || !pipe || requested <= 0) {
    lockwire_process_set_error(process, ERROR_INVALID_HANDLE, label);
    return moonbit_make_bytes(0, 0);
  }
  if (!PeekNamedPipe(pipe, NULL, 0, NULL, &available, NULL)) {
    DWORD code = GetLastError();
    if (code == ERROR_BROKEN_PIPE) {
      *eof = 1;
      return moonbit_make_bytes(0, 0);
    }
    lockwire_process_set_error(process, (int32_t)code, label);
    return moonbit_make_bytes(0, 0);
  }
  if (available == 0) {
    /* Process exit is not pipe EOF: a descendant may still own the inherited
     * writer. Only ERROR_BROKEN_PIPE above proves the stream is complete. */
    return moonbit_make_bytes(0, 0);
  }
  remaining = limit - *total;
  if (remaining <= 0) {
    lockwire_process_set_error(process, ERROR_BUFFER_OVERFLOW,
                               "process output limit exceeded");
    return moonbit_make_bytes(0, 0);
  }
  if ((DWORD)requested > available) {
    requested = (int32_t)available;
  }
  if (requested > remaining) {
    requested = remaining;
  }
  output = moonbit_make_bytes(requested, 0);
  if (!ReadFile(pipe, output, (DWORD)requested, &read, NULL)) {
    DWORD code = GetLastError();
    moonbit_decref(output);
    if (code == ERROR_BROKEN_PIPE) {
      *eof = 1;
      return moonbit_make_bytes(0, 0);
    }
    lockwire_process_set_error(process, (int32_t)code, label);
    return moonbit_make_bytes(0, 0);
  }
  *total += (int32_t)read;
  if (read != (DWORD)requested) {
    moonbit_bytes_t exact = moonbit_make_bytes(read, 0);
    memcpy(exact, output, read);
    moonbit_decref(output);
    return exact;
  }
  return output;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_process_valid(lockwire_native_process *process)
{
  return process && process->valid;
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_process_pid(lockwire_native_process *process)
{
  return process && process->valid ? (int64_t)process->pid : -1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_process_read_stdout(
    lockwire_native_process *process, int32_t limit)
{
  return lockwire_process_read_pipe(process, process ? process->stdout_read : NULL,
                                    limit, process ? &process->stdout_total : NULL,
                                    process ? process->stdout_limit : 0,
                                    process ? &process->stdout_eof : NULL,
                                    "stdout read failed");
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_process_read_stderr(
    lockwire_native_process *process, int32_t limit)
{
  return lockwire_process_read_pipe(process, process ? process->stderr_read : NULL,
                                    limit, process ? &process->stderr_total : NULL,
                                    process ? process->stderr_limit : 0,
                                    process ? &process->stderr_eof : NULL,
                                    "stderr read failed");
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_process_poll(lockwire_native_process *process)
{
  DWORD code = 0;
  lockwire_process_clear_error(process);
  if (!process || !process->valid || !process->process) {
    lockwire_process_set_error(process, ERROR_INVALID_HANDLE,
                               "process poll invalid handle");
    return -1;
  }
  if (lockwire_process_has_stdin_error(process)) {
    return -1;
  }
  if (!GetExitCodeProcess(process->process, &code)) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "GetExitCodeProcess failed");
    return -1;
  }
  if (code == STILL_ACTIVE) {
    return 0;
  }
  process->exit_code = code;
  return 1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_process_exit_code(lockwire_native_process *process)
{
  return process ? (int32_t)process->exit_code : -1;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_process_stdout_complete(lockwire_native_process *process)
{
  return process && process->stdout_eof;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_process_stderr_complete(lockwire_native_process *process)
{
  return process && process->stderr_eof;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_process_terminate(lockwire_native_process *process)
{
  lockwire_process_clear_error(process);
  if (!process || !process->valid || !process->process) {
    lockwire_process_set_error(process, ERROR_INVALID_HANDLE,
                               "terminate invalid handle");
    return -1;
  }
  if (!lockwire_process_is_running(process)) {
    return 0;
  }
  if ((process->job && !TerminateJobObject(process->job, 0xC000013AL)) ||
      (!process->job && !TerminateProcess(process->process, 0xC000013AL))) {
    lockwire_process_set_error(process, (int32_t)GetLastError(),
                               "process termination failed");
    return -1;
  }
  WaitForSingleObject(process->process, 2000);
  process->terminated = 1;
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t lockwire_native_process_error_code(lockwire_native_process *process)
{
  int32_t code;
  if (!process) {
    return ERROR_INVALID_HANDLE;
  }
  AcquireSRWLockShared(&process->error_lock);
  code = process->error_code;
  ReleaseSRWLockShared(&process->error_lock);
  return code;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t lockwire_native_process_error_message(
    lockwire_native_process *process)
{
  moonbit_bytes_t output;
  size_t length;
  if (!process) {
    const char *message = "invalid process handle";
    length = strlen(message);
    output = moonbit_make_bytes(length, 0);
    memcpy(output, message, length);
    return output;
  }
  AcquireSRWLockShared(&process->error_lock);
  length = strnlen_s(process->error_message, sizeof(process->error_message));
  output = moonbit_make_bytes(length, 0);
  memcpy(output, process->error_message, length);
  ReleaseSRWLockShared(&process->error_lock);
  return output;
}

MOONBIT_FFI_EXPORT
int64_t lockwire_native_process_now_ns(void)
{
  return (int64_t)GetTickCount64() * 1000000LL;
}

MOONBIT_FFI_EXPORT int32_t lockwire_native_process_pause_one_millisecond(void)
{
  Sleep(1);
  return 1;
}

MOONBIT_FFI_EXPORT moonbit_bytes_t
lockwire_native_process_read_standard_input(int32_t limit)
{
  HANDLE input = GetStdHandle(STD_INPUT_HANDLE);
  moonbit_bytes_t output;
  DWORD total = 0;
  if (limit <= 0 || limit > 4096 || input == INVALID_HANDLE_VALUE) {
    return moonbit_make_bytes(0, 0);
  }
  output = moonbit_make_bytes((size_t)limit, 0);
  while (total < (DWORD)limit) {
    DWORD count = 0;
    if (!ReadFile(input, output + total, (DWORD)limit - total, &count, NULL) ||
        count == 0) {
      break;
    }
    total += count;
  }
  if (total == (DWORD)limit) return output;
  moonbit_bytes_t exact = moonbit_make_bytes(total, 0);
  if (total > 0) memcpy(exact, output, total);
  moonbit_decref(output);
  return exact;
}

#else

typedef struct lockwire_native_process {
  int valid;
} lockwire_native_process;

static void lockwire_process_destroy(void *value) { (void)value; }

MOONBIT_FFI_EXPORT int32_t lockwire_native_process_verify_tool(
    moonbit_bytes_t path, moonbit_bytes_t version, moonbit_bytes_t sha256)
{
  (void)path;
  (void)version;
  (void)sha256;
  return 0;
}

MOONBIT_FFI_EXPORT
lockwire_native_process *lockwire_native_process_spawn(
    moonbit_bytes_t path, moonbit_bytes_t version, moonbit_bytes_t sha256,
    moonbit_bytes_t argv, moonbit_bytes_t stdin_bytes, int32_t stdout_limit,
    int32_t stderr_limit)
{
  lockwire_native_process *process =
      (lockwire_native_process *)moonbit_make_external_object(
          lockwire_process_destroy, sizeof(lockwire_native_process));
  (void)path;
  (void)version;
  (void)sha256;
  (void)argv;
  (void)stdin_bytes;
  (void)stdout_limit;
  (void)stderr_limit;
  process->valid = 0;
  return process;
}

MOONBIT_FFI_EXPORT int32_t
lockwire_native_process_valid(lockwire_native_process *process)
{
  return process ? process->valid : 0;
}
MOONBIT_FFI_EXPORT int64_t
lockwire_native_process_pid(lockwire_native_process *process)
{
  (void)process;
  return -1;
}
MOONBIT_FFI_EXPORT moonbit_bytes_t
lockwire_native_process_read_stdout(lockwire_native_process *process,
                                    int32_t limit)
{
  (void)process;
  (void)limit;
  return moonbit_make_bytes(0, 0);
}
MOONBIT_FFI_EXPORT moonbit_bytes_t
lockwire_native_process_read_stderr(lockwire_native_process *process,
                                    int32_t limit)
{
  (void)process;
  (void)limit;
  return moonbit_make_bytes(0, 0);
}
MOONBIT_FFI_EXPORT int32_t
lockwire_native_process_poll(lockwire_native_process *process)
{
  (void)process;
  return -1;
}
MOONBIT_FFI_EXPORT int32_t
lockwire_native_process_exit_code(lockwire_native_process *process)
{
  (void)process;
  return -1;
}
MOONBIT_FFI_EXPORT int32_t
lockwire_native_process_stdout_complete(lockwire_native_process *process)
{
  (void)process;
  return 0;
}
MOONBIT_FFI_EXPORT int32_t
lockwire_native_process_stderr_complete(lockwire_native_process *process)
{
  (void)process;
  return 0;
}
MOONBIT_FFI_EXPORT int32_t
lockwire_native_process_terminate(lockwire_native_process *process)
{
  (void)process;
  return -1;
}
MOONBIT_FFI_EXPORT int32_t
lockwire_native_process_error_code(lockwire_native_process *process)
{
  (void)process;
  return -1;
}
MOONBIT_FFI_EXPORT moonbit_bytes_t
lockwire_native_process_error_message(lockwire_native_process *process)
{
  const char *message = "native host process is unsupported";
  size_t length = strlen(message);
  moonbit_bytes_t output = moonbit_make_bytes(length, 0);
  (void)process;
  memcpy(output, message, length);
  return output;
}

MOONBIT_FFI_EXPORT int64_t lockwire_native_process_now_ns(void)
{
  return -1;
}

MOONBIT_FFI_EXPORT int32_t lockwire_native_process_pause_one_millisecond(void)
{
  return -1;
}

MOONBIT_FFI_EXPORT moonbit_bytes_t
lockwire_native_process_read_standard_input(int32_t limit)
{
  (void)limit;
  return moonbit_make_bytes(0, 0);
}

#endif
