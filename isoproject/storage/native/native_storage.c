#include <moonbit.h>

#include <errno.h>
#include <stdint.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <direct.h>
#include <io.h>
#define ISO_MKDIR(path) _mkdir(path)
#define ISO_UNLINK(path) _unlink(path)
#define ISO_RMDIR(path) _rmdir(path)
#else
#include <dirent.h>
#include <fcntl.h>
#include <unistd.h>
#define ISO_MKDIR(path) mkdir(path, 0777)
#define ISO_UNLINK(path) unlink(path)
#define ISO_RMDIR(path) rmdir(path)
#endif

#define ISO_STORAGE_PATH_CAPACITY 2048
#define ISO_STORAGE_LIST_CAPACITY (1024 * 1024)
#define ISO_STORAGE_FILE_CAPACITY (32 * 1024 * 1024)
#define ISO_STORAGE_RECURSION_CAPACITY 32

#if defined(_MSC_VER)
__declspec(thread) static int32_t g_isochronon_storage_error;
#else
static _Thread_local int32_t g_isochronon_storage_error;
#endif
static uint32_t g_isochronon_storage_temp_counter;

static void iso_storage_set_error(int32_t code)
{
  g_isochronon_storage_error = code;
}

static int iso_storage_format(char *output, size_t capacity,
                              const char *format, ...)
{
  int written;
  va_list arguments;
  va_start(arguments, format);
  written = vsnprintf(output, capacity, format, arguments);
  va_end(arguments);
  return written >= 0 && (size_t)written < capacity;
}

static int iso_storage_copy_bytes(const char *bytes, char *output,
                                  size_t capacity)
{
  uint32_t length = Moonbit_array_length((const uint8_t *)bytes);
  if (length == 0 || (size_t)length >= capacity)
  {
    return 0;
  }
  memcpy(output, bytes, length);
  output[length] = '\0';
  return 1;
}

static int iso_storage_join(const char *root_bytes, const char *key_bytes,
                            char *output, size_t capacity)
{
  uint32_t root_length = Moonbit_array_length((const uint8_t *)root_bytes);
  uint32_t key_length = Moonbit_array_length((const uint8_t *)key_bytes);
  size_t index;
  if (root_length == 0 || key_length == 0 ||
      (size_t)root_length + (size_t)key_length + 2 >= capacity)
  {
    return 0;
  }
  memcpy(output, root_bytes, root_length);
  index = root_length;
  if (output[index - 1] != '/' && output[index - 1] != '\\')
  {
    output[index++] = '/';
  }
  memcpy(output + index, key_bytes, key_length);
  output[index + key_length] = '\0';
  return 1;
}

static int iso_storage_directory_exists(const char *path)
{
  struct stat info;
  if (stat(path, &info) != 0)
  {
    return 0;
  }
#if defined(_WIN32)
  return (info.st_mode & _S_IFDIR) != 0;
#else
  return S_ISDIR(info.st_mode);
#endif
}

static int iso_storage_ensure_directory(const char *path)
{
  char buffer[ISO_STORAGE_PATH_CAPACITY];
  size_t length = strlen(path);
  size_t index;
  if (length == 0 || length >= sizeof(buffer))
  {
    return 0;
  }
  memcpy(buffer, path, length + 1);
  for (index = 1; index < length; ++index)
  {
    if (buffer[index] == '/' || buffer[index] == '\\')
    {
      char saved = buffer[index];
      buffer[index] = '\0';
#if defined(_WIN32)
      if (!(index == 2 && buffer[1] == ':') && !iso_storage_directory_exists(buffer) &&
          ISO_MKDIR(buffer) != 0 && errno != EEXIST)
#else
      if (!iso_storage_directory_exists(buffer) && ISO_MKDIR(buffer) != 0 &&
          errno != EEXIST)
#endif
      {
        return 0;
      }
      buffer[index] = saved;
    }
  }
  if (!iso_storage_directory_exists(buffer) && ISO_MKDIR(buffer) != 0 &&
      errno != EEXIST)
  {
    return 0;
  }
  return 1;
}

static int iso_storage_ensure_parent(const char *path)
{
  char parent[ISO_STORAGE_PATH_CAPACITY];
  char *slash;
  size_t length = strlen(path);
  if (length == 0 || length >= sizeof(parent))
  {
    return 0;
  }
  memcpy(parent, path, length + 1);
  slash = strrchr(parent, '/');
#if defined(_WIN32)
  {
    char *backslash = strrchr(parent, '\\');
    if (backslash && (!slash || backslash > slash))
    {
      slash = backslash;
    }
  }
#endif
  if (!slash)
  {
    return 0;
  }
  *slash = '\0';
  return iso_storage_ensure_directory(parent);
}

MOONBIT_FFI_EXPORT
int32_t isochronon_native_storage_last_error_code(void)
{
  return g_isochronon_storage_error;
}

MOONBIT_FFI_EXPORT
int32_t isochronon_native_storage_open(const char *root)
{
  char path[ISO_STORAGE_PATH_CAPACITY];
  iso_storage_set_error(0);
  if (!iso_storage_copy_bytes(root, path, sizeof(path)) ||
      !iso_storage_ensure_directory(path))
  {
    iso_storage_set_error(-101);
    return -101;
  }
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t isochronon_native_storage_write(const char *root, const char *key,
                                        moonbit_bytes_t bytes)
{
  char path[ISO_STORAGE_PATH_CAPACITY];
  FILE *file;
  uint32_t length = Moonbit_array_length(bytes);
  int failed = 0;
  iso_storage_set_error(0);
  if (length == 0 || !iso_storage_join(root, key, path, sizeof(path)) ||
      !iso_storage_ensure_parent(path))
  {
    iso_storage_set_error(-102);
    return -102;
  }
  file = fopen(path, "wb");
  if (!file)
  {
    iso_storage_set_error(-103);
    return -103;
  }
  if (fwrite(bytes, 1, length, file) != length)
    failed = 1;
  if (fflush(file) != 0)
    failed = 1;
  if (fclose(file) != 0)
    failed = 1;
  if (failed)
  {
    iso_storage_set_error(-104);
    return -104;
  }
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t isochronon_native_storage_flush(const char *root, const char *key)
{
  char path[ISO_STORAGE_PATH_CAPACITY];
  iso_storage_set_error(0);
  if (!iso_storage_join(root, key, path, sizeof(path)))
  {
    iso_storage_set_error(-105);
    return -105;
  }
#if defined(_WIN32)
  {
    HANDLE handle = CreateFileA(path, GENERIC_READ | GENERIC_WRITE,
                                FILE_SHARE_READ, NULL, OPEN_EXISTING,
                                FILE_ATTRIBUTE_NORMAL, NULL);
    if (handle == INVALID_HANDLE_VALUE)
    {
      iso_storage_set_error(-106);
      return -106;
    }
    if (!FlushFileBuffers(handle))
    {
      CloseHandle(handle);
      iso_storage_set_error(-107);
      return -107;
    }
    CloseHandle(handle);
  }
#else
  {
    int fd = open(path, O_RDONLY);
    if (fd < 0)
    {
      iso_storage_set_error(-106);
      return -106;
    }
    if (fsync(fd) != 0)
    {
      close(fd);
      iso_storage_set_error(-107);
      return -107;
    }
    close(fd);
  }
#endif
  return 0;
}

MOONBIT_FFI_EXPORT
int32_t isochronon_native_storage_exists(const char *root, const char *key)
{
  char path[ISO_STORAGE_PATH_CAPACITY];
  struct stat info;
  iso_storage_set_error(0);
  if (!iso_storage_join(root, key, path, sizeof(path)))
  {
    iso_storage_set_error(-108);
    return -108;
  }
  if (stat(path, &info) != 0)
  {
    if (errno == ENOENT)
    {
      return 0;
    }
    iso_storage_set_error(-109);
    return -109;
  }
  return 1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t isochronon_native_storage_read(const char *root,
                                               const char *key)
{
  char path[ISO_STORAGE_PATH_CAPACITY];
  FILE *file;
  long length;
  moonbit_bytes_t output;
  iso_storage_set_error(0);
  if (!iso_storage_join(root, key, path, sizeof(path)))
  {
    iso_storage_set_error(-110);
    return moonbit_make_bytes(0, 0);
  }
  file = fopen(path, "rb");
  if (!file || fseek(file, 0, SEEK_END) != 0)
  {
    if (file)
      fclose(file);
    iso_storage_set_error(-111);
    return moonbit_make_bytes(0, 0);
  }
  length = ftell(file);
  if (length <= 0 || length > ISO_STORAGE_FILE_CAPACITY ||
      fseek(file, 0, SEEK_SET) != 0)
  {
    fclose(file);
    iso_storage_set_error(-112);
    return moonbit_make_bytes(0, 0);
  }
  output = moonbit_make_bytes((int32_t)length, 0);
  if (fread(output, 1, (size_t)length, file) != (size_t)length)
  {
    fclose(file);
    iso_storage_set_error(-113);
    return moonbit_make_bytes(0, 0);
  }
  fclose(file);
  return output;
}

static int iso_storage_list_append(char *output, size_t *used,
                                   const char *relative, const char *prefix)
{
  size_t relative_length = strlen(relative);
  size_t prefix_length = strlen(prefix);
  if (prefix_length > 0 && strncmp(relative, prefix, prefix_length) != 0)
  {
    return 1;
  }
  if (*used + relative_length + 1 >= ISO_STORAGE_LIST_CAPACITY)
  {
    return 0;
  }
  memcpy(output + *used, relative, relative_length);
  *used += relative_length;
  output[(*used)++] = '\n';
  return 1;
}

#if defined(_WIN32)
static int iso_storage_list_recursive_windows(const char *root,
                                              const char *relative_dir,
                                              const char *prefix, char *output,
                                              size_t *used, uint32_t depth)
{
  char pattern[ISO_STORAGE_PATH_CAPACITY];
  WIN32_FIND_DATAA entry;
  HANDLE handle;
  if (depth > ISO_STORAGE_RECURSION_CAPACITY)
    return 0;
  if (relative_dir[0] == '\0')
  {
    if (!iso_storage_format(pattern, sizeof(pattern), "%s/*", root))
      return 0;
  }
  else if (!iso_storage_format(pattern, sizeof(pattern), "%s/%s*", root,
                               relative_dir))
    return 0;
  handle = FindFirstFileA(pattern, &entry);
  if (handle == INVALID_HANDLE_VALUE)
  {
    return GetLastError() == ERROR_FILE_NOT_FOUND;
  }
  do
  {
    char relative[ISO_STORAGE_PATH_CAPACITY];
    if (strcmp(entry.cFileName, ".") == 0 || strcmp(entry.cFileName, "..") == 0)
      continue;
    if (!iso_storage_format(relative, sizeof(relative), "%s%s", relative_dir,
                            entry.cFileName))
    {
      FindClose(handle);
      return 0;
    }
    if ((entry.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0)
    {
      if ((entry.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) != 0)
      {
        FindClose(handle);
        return 0;
      }
      size_t length = strlen(relative);
      if (length + 2 >= sizeof(relative))
      {
        FindClose(handle);
        return 0;
      }
      relative[length] = '/';
      relative[length + 1] = '\0';
      if (!iso_storage_list_recursive_windows(root, relative, prefix, output,
                                              used, depth + 1))
      {
        FindClose(handle);
        return 0;
      }
    }
    else if (!iso_storage_list_append(output, used, relative, prefix))
    {
      FindClose(handle);
      return 0;
    }
  } while (FindNextFileA(handle, &entry));
  FindClose(handle);
  return 1;
}
#else
static int iso_storage_list_recursive_posix(const char *root,
                                            const char *relative_dir,
                                            const char *prefix, char *output,
                                            size_t *used, uint32_t depth)
{
  char directory_path[ISO_STORAGE_PATH_CAPACITY];
  DIR *directory;
  struct dirent *entry;
  if (depth > ISO_STORAGE_RECURSION_CAPACITY)
    return 0;
  if (relative_dir[0] == '\0')
  {
    if (!iso_storage_format(directory_path, sizeof(directory_path), "%s", root))
      return 0;
  }
  else if (!iso_storage_format(directory_path, sizeof(directory_path), "%s/%s",
                               root, relative_dir))
    return 0;
  directory = opendir(directory_path);
  if (!directory)
    return 0;
  while ((entry = readdir(directory)) != NULL)
  {
    char relative[ISO_STORAGE_PATH_CAPACITY];
    char full_path[ISO_STORAGE_PATH_CAPACITY];
    struct stat info;
    if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0)
      continue;
    if (!iso_storage_format(relative, sizeof(relative), "%s%s", relative_dir,
                            entry->d_name) ||
        !iso_storage_format(full_path, sizeof(full_path), "%s/%s", root,
                            relative) ||
        lstat(full_path, &info) != 0 || S_ISLNK(info.st_mode))
    {
      closedir(directory);
      return 0;
    }
    if (S_ISDIR(info.st_mode))
    {
      size_t length = strlen(relative);
      relative[length] = '/';
      relative[length + 1] = '\0';
      if (!iso_storage_list_recursive_posix(root, relative, prefix, output,
                                            used, depth + 1))
      {
        closedir(directory);
        return 0;
      }
    }
    else if (!iso_storage_list_append(output, used, relative, prefix))
    {
      closedir(directory);
      return 0;
    }
  }
  closedir(directory);
  return 1;
}
#endif

MOONBIT_FFI_EXPORT
moonbit_bytes_t isochronon_native_storage_list(const char *root_bytes,
                                               const char *prefix_bytes)
{
  char root[ISO_STORAGE_PATH_CAPACITY];
  char prefix[ISO_STORAGE_PATH_CAPACITY];
  char *buffer;
  size_t used = 0;
  moonbit_bytes_t output;
  uint32_t prefix_length = Moonbit_array_length((const uint8_t *)prefix_bytes);
  iso_storage_set_error(0);
  if (!iso_storage_copy_bytes(root_bytes, root, sizeof(root)) ||
      prefix_length >= sizeof(prefix))
  {
    iso_storage_set_error(-114);
    return moonbit_make_bytes(0, 0);
  }
  memcpy(prefix, prefix_bytes, prefix_length);
  prefix[prefix_length] = '\0';
  buffer = (char *)malloc(ISO_STORAGE_LIST_CAPACITY);
  if (!buffer)
  {
    iso_storage_set_error(-115);
    return moonbit_make_bytes(0, 0);
  }
#if defined(_WIN32)
  if (!iso_storage_list_recursive_windows(root, "", prefix, buffer, &used, 0))
#else
  if (!iso_storage_list_recursive_posix(root, "", prefix, buffer, &used, 0))
#endif
  {
    free(buffer);
    iso_storage_set_error(-116);
    return moonbit_make_bytes(0, 0);
  }
  output = moonbit_make_bytes((int32_t)used, 0);
  if (used > 0)
    memcpy(output, buffer, used);
  free(buffer);
  return output;
}

MOONBIT_FFI_EXPORT
int32_t isochronon_native_storage_remove(const char *root, const char *key)
{
  char path[ISO_STORAGE_PATH_CAPACITY];
  iso_storage_set_error(0);
  if (!iso_storage_join(root, key, path, sizeof(path)))
  {
    iso_storage_set_error(-117);
    return -117;
  }
  if (ISO_UNLINK(path) != 0 && errno != ENOENT)
  {
    iso_storage_set_error(-118);
    return -118;
  }
  return 0;
}

static int iso_storage_remove_tree(const char *root, uint32_t depth)
{
  if (depth > ISO_STORAGE_RECURSION_CAPACITY)
    return 0;
#if defined(_WIN32)
  char pattern[ISO_STORAGE_PATH_CAPACITY];
  WIN32_FIND_DATAA entry;
  HANDLE handle;
  if (!iso_storage_format(pattern, sizeof(pattern), "%s/*", root))
    return 0;
  handle = FindFirstFileA(pattern, &entry);
  if (handle != INVALID_HANDLE_VALUE)
  {
    do
    {
      char path[ISO_STORAGE_PATH_CAPACITY];
      if (strcmp(entry.cFileName, ".") == 0 || strcmp(entry.cFileName, "..") == 0)
        continue;
      if (!iso_storage_format(path, sizeof(path), "%s/%s", root,
                              entry.cFileName))
      {
        FindClose(handle);
        return 0;
      }
      if ((entry.dwFileAttributes & FILE_ATTRIBUTE_DIRECTORY) != 0)
      {
        if ((entry.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) != 0 ||
            !iso_storage_remove_tree(path, depth + 1))
        {
          FindClose(handle);
          return 0;
        }
      }
      else if (ISO_UNLINK(path) != 0)
      {
        FindClose(handle);
        return 0;
      }
    } while (FindNextFileA(handle, &entry));
    FindClose(handle);
  }
#else
  DIR *directory = opendir(root);
  struct dirent *entry;
  if (directory)
  {
    while ((entry = readdir(directory)) != NULL)
    {
      char path[ISO_STORAGE_PATH_CAPACITY];
      struct stat info;
      if (strcmp(entry->d_name, ".") == 0 || strcmp(entry->d_name, "..") == 0)
        continue;
      if (!iso_storage_format(path, sizeof(path), "%s/%s", root,
                              entry->d_name) ||
          lstat(path, &info) != 0 || S_ISLNK(info.st_mode))
      {
        closedir(directory);
        return 0;
      }
      if (S_ISDIR(info.st_mode))
      {
        if (!iso_storage_remove_tree(path, depth + 1))
        {
          closedir(directory);
          return 0;
        }
      }
      else if (ISO_UNLINK(path) != 0)
      {
        closedir(directory);
        return 0;
      }
    }
    closedir(directory);
  }
#endif
  return ISO_RMDIR(root) == 0 || errno == ENOENT;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t isochronon_native_storage_temp_root(void)
{
  char path[ISO_STORAGE_PATH_CAPACITY];
  size_t length;
  moonbit_bytes_t output;
  iso_storage_set_error(0);
#if defined(_WIN32)
  {
    char temp[MAX_PATH];
    DWORD temp_length = GetTempPathA(MAX_PATH, temp);
    if (temp_length == 0 || temp_length >= MAX_PATH)
    {
      iso_storage_set_error(-119);
      return moonbit_make_bytes(0, 0);
    }
    if (!iso_storage_format(path, sizeof(path),
                            "%sIsochronon-ar7a2-%lu-%u", temp,
                            (unsigned long)GetCurrentProcessId(),
                            ++g_isochronon_storage_temp_counter))
    {
      iso_storage_set_error(-119);
      return moonbit_make_bytes(0, 0);
    }
  }
#else
  {
    const char *temp = getenv("TMPDIR");
    if (!temp || temp[0] == '\0')
      temp = "/tmp";
    if (!iso_storage_format(path, sizeof(path),
                            "%s/Isochronon-ar7a2-%ld-%u", temp,
                            (long)getpid(), ++g_isochronon_storage_temp_counter))
    {
      iso_storage_set_error(-119);
      return moonbit_make_bytes(0, 0);
    }
  }
#endif
  if (!iso_storage_ensure_directory(path))
  {
    iso_storage_set_error(-120);
    return moonbit_make_bytes(0, 0);
  }
  length = strlen(path);
  output = moonbit_make_bytes((int32_t)length, 0);
  memcpy(output, path, length);
  return output;
}

MOONBIT_FFI_EXPORT
int32_t isochronon_native_storage_cleanup(const char *root_bytes)
{
  char root[ISO_STORAGE_PATH_CAPACITY];
  iso_storage_set_error(0);
  if (!iso_storage_copy_bytes(root_bytes, root, sizeof(root)) ||
      !iso_storage_remove_tree(root, 0))
  {
    iso_storage_set_error(-121);
    return -121;
  }
  return 0;
}
