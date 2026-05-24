#ifndef DOOM_KERNEL_COMPAT_EMBEDDED_FILE_H
#define DOOM_KERNEL_COMPAT_EMBEDDED_FILE_H

#include <stddef.h>

typedef struct KernelEmbeddedFileOpen {
    unsigned int id;
    size_t offset;
    size_t size;
    int writable;
} KernelEmbeddedFileOpen;

void kernel_embedded_file_reset(void);
int kernel_embedded_file_open(const char *path, const char *mode, KernelEmbeddedFileOpen *out);
int kernel_embedded_file_exists(const char *path);
size_t kernel_embedded_file_size(unsigned int id);
size_t kernel_embedded_file_read(unsigned int id, size_t offset, void *buffer, size_t buffer_len);
int kernel_embedded_file_write(unsigned int id, size_t offset, const void *buffer, size_t buffer_len,
                               size_t *new_size);
unsigned int kernel_embedded_file_checksum(unsigned int id);

#endif /* DOOM_KERNEL_COMPAT_EMBEDDED_FILE_H */
