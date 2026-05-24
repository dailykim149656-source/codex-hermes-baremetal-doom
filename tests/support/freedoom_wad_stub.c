#include <stddef.h>
#include <stdint.h>

#include "freedoom_wad.h"

int freedoom_wad_init(void) {
    return 0;
}

size_t freedoom_wad_size(void) {
    return 0u;
}

uint32_t freedoom_wad_lump_count(void) {
    return 0u;
}

uint32_t freedoom_wad_directory_offset(void) {
    return 0u;
}

int freedoom_wad_find_lump(const char *name, FreedoomWadLump *out) {
    (void)name;
    (void)out;
    return 0;
}

int freedoom_wad_read_lump(const char *name, void *dst, size_t dst_size, size_t *out_size) {
    (void)name;
    (void)dst;
    (void)dst_size;
    (void)out_size;
    return 0;
}

int freedoom_wad_read_at(uint32_t offset, void *dst, size_t dst_size) {
    (void)offset;
    (void)dst;
    (void)dst_size;
    return 0;
}

uint32_t freedoom_wad_checksum(const unsigned char *data, size_t size) {
    (void)data;
    (void)size;
    return 0u;
}
