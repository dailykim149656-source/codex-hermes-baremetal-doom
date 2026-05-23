#ifndef FREEDOOM_WAD_H
#define FREEDOOM_WAD_H

#include <stddef.h>
#include <stdint.h>

typedef struct FreedoomWadLump {
    const unsigned char *data;
    uint32_t offset;
    uint32_t size;
    uint32_t index;
} FreedoomWadLump;

int freedoom_wad_init(void);
int freedoom_wad_validate_image(const unsigned char *data, size_t size);
size_t freedoom_wad_size(void);
uint32_t freedoom_wad_lump_count(void);
uint32_t freedoom_wad_directory_offset(void);
int freedoom_wad_find_lump(const char *name, FreedoomWadLump *out);
int freedoom_wad_read_lump(const char *name, void *dst, size_t dst_size, size_t *out_size);
int freedoom_wad_read_at(uint32_t offset, void *dst, size_t dst_size);
uint32_t freedoom_wad_checksum(const unsigned char *data, size_t size);

#endif /* FREEDOOM_WAD_H */
