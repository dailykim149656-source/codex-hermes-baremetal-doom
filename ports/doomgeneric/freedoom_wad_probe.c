#include "freedoom_wad_probe.h"

#include "freedoom_wad.h"
#include "serial.h"

#include <stddef.h>
#include <stdint.h>

void freedoom_wad_probe_smoke_test(void) {
    serial_write("FREEDOOM_WAD_START\n");

    if (!freedoom_wad_init()) {
        serial_write("FREEDOOM_WAD_BAD_INIT\n");
        return;
    }

    serial_write("FREEDOOM_WAD_BYTES=");
    serial_write_hex32((uint32_t)freedoom_wad_size());
    serial_write("\n");
    serial_write("FREEDOOM_WAD_LUMPS=");
    serial_write_hex32(freedoom_wad_lump_count());
    serial_write("\n");
    serial_write("FREEDOOM_WAD_DIR=");
    serial_write_hex32(freedoom_wad_directory_offset());
    serial_write("\n");

    FreedoomWadLump playpal;
    FreedoomWadLump colormap;
    FreedoomWadLump map01;
    int has_playpal = freedoom_wad_find_lump("PLAYPAL", &playpal);
    int has_colormap = freedoom_wad_find_lump("COLORMAP", &colormap);
    int has_map01 = freedoom_wad_find_lump("MAP01", &map01);

    serial_write("FREEDOOM_LUMP_PLAYPAL_FOUND=");
    serial_write_hex32((uint32_t)has_playpal);
    serial_write("\n");
    serial_write("FREEDOOM_LUMP_COLORMAP_FOUND=");
    serial_write_hex32((uint32_t)has_colormap);
    serial_write("\n");
    serial_write("FREEDOOM_LUMP_MAP01_FOUND=");
    serial_write_hex32((uint32_t)has_map01);
    serial_write("\n");

    if (!has_playpal || !has_colormap || !has_map01) {
        serial_write("FREEDOOM_WAD_BAD_CONTENT\n");
        return;
    }

    serial_write("FREEDOOM_LUMP_PLAYPAL_SIZE=");
    serial_write_hex32(playpal.size);
    serial_write("\n");
    serial_write("FREEDOOM_LUMP_COLORMAP_SIZE=");
    serial_write_hex32(colormap.size);
    serial_write("\n");
    serial_write("FREEDOOM_LUMP_MAP01_INDEX=");
    serial_write_hex32(map01.index);
    serial_write("\n");
    serial_write("FREEDOOM_LUMP_PLAYPAL_CHECKSUM=");
    serial_write_hex32(freedoom_wad_checksum(playpal.data, (size_t)playpal.size));
    serial_write("\n");
    serial_write("FREEDOOM_LUMP_COLORMAP_CHECKSUM=");
    serial_write_hex32(freedoom_wad_checksum(colormap.data, (size_t)colormap.size));
    serial_write("\n");

    unsigned char playpal_copy[16];
    size_t playpal_size = 0;
    int short_read_rejected = !freedoom_wad_read_lump("PLAYPAL", playpal_copy, sizeof(playpal_copy), &playpal_size);
    serial_write("FREEDOOM_LUMP_PLAYPAL_READ_SIZE=");
    serial_write_hex32((uint32_t)playpal_size);
    serial_write("\n");
    serial_write("FREEDOOM_LUMP_SHORT_READ_REJECTED=");
    serial_write_hex32((uint32_t)short_read_rejected);
    serial_write("\n");

    if (playpal.size == 10752u &&
        colormap.size == 8704u &&
        map01.size == 0u &&
        playpal_size == playpal.size &&
        short_read_rejected &&
        freedoom_wad_size() > (20u * 1024u * 1024u)) {
        serial_write("FREEDOOM_LUMP_PROVIDER_OK\n");
    } else {
        serial_write("FREEDOOM_LUMP_PROVIDER_BAD\n");
    }
}
