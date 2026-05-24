#include "embedded_file.h"

#include <stdint.h>

#define EMBEDDED_FILE_CONFIG_ID 1u
#define EMBEDDED_FILE_SAVE0_ID 2u
#define EMBEDDED_SAVE_CAPACITY 4096u

static const unsigned char config_file[] =
    "use_mouse 0\n"
    "sfx_volume 8\n"
    "music_volume 0\n"
    "screenblocks 10\n";
static unsigned char save0_file[EMBEDDED_SAVE_CAPACITY];
static size_t save0_size;

static int ascii_tolower(int c) {
    return c >= 'A' && c <= 'Z' ? c + ('a' - 'A') : c;
}

static int strings_equal_ignore_case(const char *lhs, const char *rhs) {
    if (lhs == 0 || rhs == 0) {
        return 0;
    }

    while (*lhs != '\0' && *rhs != '\0') {
        if (ascii_tolower((unsigned char)*lhs) != ascii_tolower((unsigned char)*rhs)) {
            return 0;
        }
        ++lhs;
        ++rhs;
    }

    return *lhs == '\0' && *rhs == '\0';
}

static int mode_contains(const char *mode, char needle) {
    if (mode == 0) {
        return 0;
    }

    while (*mode != '\0') {
        if (*mode == needle) {
            return 1;
        }
        ++mode;
    }
    return 0;
}

static int path_is_config(const char *path) {
    return strings_equal_ignore_case(path, "hermes.cfg") || strings_equal_ignore_case(path, "default.cfg") ||
           strings_equal_ignore_case(path, "doom.cfg");
}

static int path_is_save0(const char *path) {
    return strings_equal_ignore_case(path, "doomsav0.dsg") || strings_equal_ignore_case(path, "save0.dsg");
}

void kernel_embedded_file_reset(void) {
    save0_size = 0u;
}

int kernel_embedded_file_open(const char *path, const char *mode, KernelEmbeddedFileOpen *out) {
    int read_mode = mode_contains(mode, 'r');
    int write_mode = mode_contains(mode, 'w');
    int append_mode = mode_contains(mode, 'a');

    if (out == 0 || path == 0 || mode == 0) {
        return 0;
    }

    if (path_is_config(path) && read_mode && !write_mode && !append_mode) {
        out->id = EMBEDDED_FILE_CONFIG_ID;
        out->offset = 0u;
        out->size = sizeof(config_file) - 1u;
        out->writable = 0;
        return 1;
    }

    if (path_is_save0(path)) {
        if (write_mode) {
            save0_size = 0u;
        } else if (read_mode && save0_size == 0u) {
            return 0;
        }

        if (read_mode || write_mode || append_mode) {
            out->id = EMBEDDED_FILE_SAVE0_ID;
            out->offset = append_mode ? save0_size : 0u;
            out->size = save0_size;
            out->writable = write_mode || append_mode;
            return 1;
        }
    }

    return 0;
}

int kernel_embedded_file_exists(const char *path) {
    if (path_is_config(path)) {
        return 1;
    }
    return path_is_save0(path) && save0_size != 0u;
}

size_t kernel_embedded_file_size(unsigned int id) {
    if (id == EMBEDDED_FILE_CONFIG_ID) {
        return sizeof(config_file) - 1u;
    }
    if (id == EMBEDDED_FILE_SAVE0_ID) {
        return save0_size;
    }
    return 0u;
}

size_t kernel_embedded_file_read(unsigned int id, size_t offset, void *buffer, size_t buffer_len) {
    const unsigned char *source = 0;
    size_t size = 0u;
    unsigned char *out = (unsigned char *)buffer;

    if (buffer == 0 || buffer_len == 0u) {
        return 0u;
    }

    if (id == EMBEDDED_FILE_CONFIG_ID) {
        source = config_file;
        size = sizeof(config_file) - 1u;
    } else if (id == EMBEDDED_FILE_SAVE0_ID) {
        source = save0_file;
        size = save0_size;
    } else {
        return 0u;
    }

    if (offset >= size) {
        return 0u;
    }

    if (buffer_len > size - offset) {
        buffer_len = size - offset;
    }

    for (size_t i = 0; i < buffer_len; ++i) {
        out[i] = source[offset + i];
    }
    return buffer_len;
}

int kernel_embedded_file_write(unsigned int id, size_t offset, const void *buffer, size_t buffer_len,
                               size_t *new_size) {
    const unsigned char *in = (const unsigned char *)buffer;
    size_t end = offset + buffer_len;

    if (id != EMBEDDED_FILE_SAVE0_ID || buffer == 0 || end < offset || end > EMBEDDED_SAVE_CAPACITY) {
        return 0;
    }

    for (size_t i = 0; i < buffer_len; ++i) {
        save0_file[offset + i] = in[i];
    }

    if (end > save0_size) {
        save0_size = end;
    }
    if (new_size != 0) {
        *new_size = save0_size;
    }
    return 1;
}

unsigned int kernel_embedded_file_checksum(unsigned int id) {
    unsigned char buffer[64];
    size_t size = kernel_embedded_file_size(id);
    size_t offset = 0u;
    unsigned int hash = 2166136261u;

    while (offset < size) {
        size_t chunk = kernel_embedded_file_read(id, offset, buffer, sizeof(buffer));
        if (chunk == 0u) {
            break;
        }
        for (size_t i = 0; i < chunk; ++i) {
            hash ^= buffer[i];
            hash *= 16777619u;
        }
        offset += chunk;
    }

    return hash;
}
