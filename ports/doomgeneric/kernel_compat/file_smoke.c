#include "file_smoke.h"

#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#include "embedded_file.h"
#include "serial.h"

static void file_layer_bad(const char *reason) {
    serial_write("FILE_LAYER_BAD reason=");
    serial_write(reason);
    serial_write("\n");
}

static unsigned int checksum_bytes(const unsigned char *data, size_t size) {
    unsigned int hash = 2166136261u;

    for (size_t i = 0; i < size; ++i) {
        hash ^= data[i];
        hash *= 16777619u;
    }

    return hash;
}

void file_layer_smoke_test(void) {
    FILE *config;
    FILE *save;
    struct stat config_stat;
    struct stat save_stat;
    char config_buffer[96];
    unsigned char save_payload[] = {0x48u, 0x45u, 0x52u, 0x4Du, 0x45u, 0x53u, 0x31u, 0x32u};
    unsigned char save_append[] = {0x2Bu, 0x43u, 0x46u, 0x47u};
    unsigned char readback[16];
    size_t config_items;
    size_t save_items;
    unsigned int config_checksum;
    unsigned int save_checksum;

    serial_write("FILE_LAYER_SMOKE_START\n");
    kernel_embedded_file_reset();

    if (access("hermes.cfg", R_OK) != 0 || stat("hermes.cfg", &config_stat) != 0 || config_stat.st_size == 0u ||
        config_stat.st_size >= sizeof(config_buffer)) {
        file_layer_bad("config-stat");
        return;
    }

    config = fopen("hermes.cfg", "rb");
    if (config == 0) {
        file_layer_bad("config-open");
        return;
    }

    config_items = fread(config_buffer, 1u, config_stat.st_size, config);
    config_buffer[config_items] = '\0';
    if (config_items != config_stat.st_size || strstr(config_buffer, "music_volume 0") == 0) {
        file_layer_bad("config-read");
        return;
    }
    fclose(config);

    config_checksum = checksum_bytes((const unsigned char *)config_buffer, config_items);
    serial_write("FILE_LAYER_CONFIG_OPEN_OK\n");
    serial_write("FILE_LAYER_CONFIG_BYTES=");
    serial_write_hex32((unsigned int)config_items);
    serial_write("\n");
    serial_write("FILE_LAYER_CONFIG_CHECKSUM=");
    serial_write_hex32(config_checksum);
    serial_write("\n");

    save = fopen("doomsav0.dsg", "wb");
    if (save == 0 || fwrite(save_payload, 1u, sizeof(save_payload), save) != sizeof(save_payload)) {
        file_layer_bad("save-write");
        return;
    }
    fclose(save);

    save = fopen("doomsav0.dsg", "ab");
    if (save == 0 || fwrite(save_append, 1u, sizeof(save_append), save) != sizeof(save_append)) {
        file_layer_bad("save-append");
        return;
    }
    fclose(save);

    if (stat("doomsav0.dsg", &save_stat) != 0 ||
        save_stat.st_size != sizeof(save_payload) + sizeof(save_append)) {
        file_layer_bad("save-stat");
        return;
    }

    save = fopen("doomsav0.dsg", "rb");
    if (save == 0) {
        file_layer_bad("save-open-read");
        return;
    }
    save_items = fread(readback, 1u, save_stat.st_size, save);
    fclose(save);

    if (save_items != save_stat.st_size || memcmp(readback, save_payload, sizeof(save_payload)) != 0 ||
        memcmp(readback + sizeof(save_payload), save_append, sizeof(save_append)) != 0) {
        file_layer_bad("save-readback");
        return;
    }

    save_checksum = checksum_bytes(readback, save_items);
    serial_write("FILE_LAYER_SAVE_WRITE_BYTES=");
    serial_write_hex32((unsigned int)save_items);
    serial_write("\n");
    serial_write("FILE_LAYER_SAVE_CHECKSUM=");
    serial_write_hex32(save_checksum);
    serial_write("\n");
    serial_write("FILE_LAYER_SAVE_READBACK_OK\n");
    serial_write("FILE_LAYER_VOLATILE_ONLY\n");
    serial_write("FILE_LAYER_OK\n");
}
