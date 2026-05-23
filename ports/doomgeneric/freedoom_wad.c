#include "freedoom_wad.h"
#include "runtime.h"

extern const unsigned char _binary_build_freedoom2_wad_start[];
extern const unsigned char _binary_build_freedoom2_wad_end[];

static const unsigned char *wad_start;
static size_t wad_size_bytes;
static uint32_t wad_num_lumps;
static uint32_t wad_dir_offset;
static int wad_ready;

static uint32_t read_le32(const unsigned char *data) {
    return (uint32_t)data[0] |
           ((uint32_t)data[1] << 8) |
           ((uint32_t)data[2] << 16) |
           ((uint32_t)data[3] << 24);
}

static size_t wad_name_length(const char *name) {
    size_t length = 0;
    while (length < 8u && name[length] != '\0') {
        ++length;
    }
    return length;
}

static int lump_name_matches(const unsigned char *entry_name, const char *name) {
    size_t name_len = wad_name_length(name);
    if (name_len == 0u || name[name_len] != '\0') {
        return 0;
    }

    for (size_t i = 0; i < 8u; ++i) {
        unsigned char expected = i < name_len ? (unsigned char)name[i] : 0u;
        if (entry_name[i] != expected) {
            return 0;
        }
    }

    return 1;
}

int freedoom_wad_validate_image(const unsigned char *data, size_t size) {
    uint32_t num_lumps;
    uint32_t dir_offset;

    if (data == 0 || size < 12u ||
        data[0] != 'I' ||
        data[1] != 'W' ||
        data[2] != 'A' ||
        data[3] != 'D') {
        return 0;
    }

    num_lumps = read_le32(data + 4u);
    dir_offset = read_le32(data + 8u);

    if (num_lumps == 0u ||
        (size_t)dir_offset >= size ||
        (size_t)num_lumps > (size - (size_t)dir_offset) / 16u) {
        return 0;
    }

    const unsigned char *directory = data + dir_offset;
    for (uint32_t i = 0; i < num_lumps; ++i) {
        const unsigned char *entry = directory + ((size_t)i * 16u);
        uint32_t offset = read_le32(entry);
        uint32_t lump_size = read_le32(entry + 4u);
        if ((size_t)offset > size || (size_t)lump_size > size - (size_t)offset) {
            return 0;
        }
    }

    return 1;
}

int freedoom_wad_init(void) {
    wad_start = _binary_build_freedoom2_wad_start;
    wad_size_bytes = (size_t)(_binary_build_freedoom2_wad_end - _binary_build_freedoom2_wad_start);
    wad_ready = 0;

    if (!freedoom_wad_validate_image(wad_start, wad_size_bytes)) {
        return 0;
    }

    wad_num_lumps = read_le32(wad_start + 4u);
    wad_dir_offset = read_le32(wad_start + 8u);

    if (wad_num_lumps == 0u ||
        wad_dir_offset >= wad_size_bytes ||
        (size_t)wad_num_lumps > (wad_size_bytes - (size_t)wad_dir_offset) / 16u) {
        return 0;
    }

    wad_ready = 1;
    return 1;
}

size_t freedoom_wad_size(void) {
    return wad_size_bytes;
}

uint32_t freedoom_wad_lump_count(void) {
    return wad_num_lumps;
}

uint32_t freedoom_wad_directory_offset(void) {
    return wad_dir_offset;
}

int freedoom_wad_find_lump(const char *name, FreedoomWadLump *out) {
    if (!wad_ready || name == 0 || out == 0) {
        return 0;
    }

    const unsigned char *directory = wad_start + wad_dir_offset;
    for (uint32_t i = 0; i < wad_num_lumps; ++i) {
        const unsigned char *entry = directory + ((size_t)i * 16u);
        if (!lump_name_matches(entry + 8u, name)) {
            continue;
        }

        uint32_t offset = read_le32(entry);
        uint32_t size = read_le32(entry + 4u);
        if ((size_t)offset > wad_size_bytes || (size_t)size > wad_size_bytes - (size_t)offset) {
            return 0;
        }

        out->data = wad_start + offset;
        out->offset = offset;
        out->size = size;
        out->index = i;
        return 1;
    }

    return 0;
}

int freedoom_wad_read_lump(const char *name, void *dst, size_t dst_size, size_t *out_size) {
    FreedoomWadLump lump;
    if (!freedoom_wad_find_lump(name, &lump)) {
        return 0;
    }

    if (out_size != 0) {
        *out_size = (size_t)lump.size;
    }

    if (dst == 0 || dst_size < (size_t)lump.size) {
        return 0;
    }

    memcpy(dst, lump.data, (size_t)lump.size);
    return 1;
}

int freedoom_wad_read_at(uint32_t offset, void *dst, size_t dst_size) {
    if (!wad_ready || dst == 0) {
        return 0;
    }

    if ((size_t)offset > wad_size_bytes || dst_size > wad_size_bytes - (size_t)offset) {
        return 0;
    }

    memcpy(dst, wad_start + offset, dst_size);
    return 1;
}

uint32_t freedoom_wad_checksum(const unsigned char *data, size_t size) {
    uint32_t checksum = 2166136261u;
    for (size_t i = 0; i < size; ++i) {
        checksum ^= (uint32_t)data[i];
        checksum *= 16777619u;
    }
    return checksum;
}
