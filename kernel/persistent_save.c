#include "persistent_save.h"

#include <stdint.h>

#include "serial.h"

#define ATA_DATA 0x1F0u
#define ATA_SECTOR_COUNT 0x1F2u
#define ATA_LBA_LOW 0x1F3u
#define ATA_LBA_MID 0x1F4u
#define ATA_LBA_HIGH 0x1F5u
#define ATA_DRIVE_HEAD 0x1F6u
#define ATA_STATUS_COMMAND 0x1F7u
#define ATA_ALT_STATUS_CONTROL 0x3F6u

#define ATA_STATUS_ERR 0x01u
#define ATA_STATUS_DF 0x20u
#define ATA_STATUS_DRQ 0x08u
#define ATA_STATUS_BSY 0x80u

#define ATA_CMD_READ_SECTORS 0x20u
#define ATA_CMD_WRITE_SECTORS 0x30u
#define ATA_CMD_CACHE_FLUSH 0xE7u

#define ATA_WAIT_LIMIT 1000000u
#define SAVE_LBA 1u
#define SAVE_SECTOR_WORDS 256u
#define SAVE_SECTOR_BYTES 512u
#define SAVE_MAGIC_SIZE 8u

static const unsigned char save_magic[SAVE_MAGIC_SIZE] = {'H', 'O', 'S', 'D', 'P', 'S', 'V', '1'};

static inline void outb(unsigned short port, unsigned char value) {
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}

static inline unsigned char inb(unsigned short port) {
    unsigned char value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

static inline void outw(unsigned short port, unsigned short value) {
    __asm__ volatile ("outw %0, %1" : : "a"(value), "Nd"(port));
}

static inline unsigned short inw(unsigned short port) {
    unsigned short value;
    __asm__ volatile ("inw %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

static void ata_delay(void) {
    (void)inb(ATA_ALT_STATUS_CONTROL);
    (void)inb(ATA_ALT_STATUS_CONTROL);
    (void)inb(ATA_ALT_STATUS_CONTROL);
    (void)inb(ATA_ALT_STATUS_CONTROL);
}

static int ata_wait_not_busy(void) {
    for (unsigned int i = 0; i < ATA_WAIT_LIMIT; ++i) {
        unsigned char status = inb(ATA_STATUS_COMMAND);
        if ((status & ATA_STATUS_BSY) == 0u) {
            return (status & (ATA_STATUS_ERR | ATA_STATUS_DF)) == 0u;
        }
    }
    return 0;
}

static int ata_wait_drq(void) {
    for (unsigned int i = 0; i < ATA_WAIT_LIMIT; ++i) {
        unsigned char status = inb(ATA_STATUS_COMMAND);
        if ((status & (ATA_STATUS_ERR | ATA_STATUS_DF)) != 0u) {
            return 0;
        }
        if ((status & ATA_STATUS_BSY) == 0u && (status & ATA_STATUS_DRQ) != 0u) {
            return 1;
        }
    }
    return 0;
}

static int ata_select_lba(uint32_t lba) {
    if (!ata_wait_not_busy()) {
        return 0;
    }
    outb(ATA_DRIVE_HEAD, (unsigned char)(0xE0u | ((lba >> 24) & 0x0Fu)));
    ata_delay();
    return 1;
}

static int ata_read_sector(uint32_t lba, uint16_t *buffer) {
    if (!ata_select_lba(lba)) {
        return 0;
    }

    outb(ATA_SECTOR_COUNT, 1u);
    outb(ATA_LBA_LOW, (unsigned char)(lba & 0xFFu));
    outb(ATA_LBA_MID, (unsigned char)((lba >> 8) & 0xFFu));
    outb(ATA_LBA_HIGH, (unsigned char)((lba >> 16) & 0xFFu));
    outb(ATA_STATUS_COMMAND, ATA_CMD_READ_SECTORS);

    if (!ata_wait_drq()) {
        return 0;
    }

    for (unsigned int i = 0; i < SAVE_SECTOR_WORDS; ++i) {
        buffer[i] = inw(ATA_DATA);
    }
    return ata_wait_not_busy();
}

static int ata_write_sector(uint32_t lba, const uint16_t *buffer) {
    if (!ata_select_lba(lba)) {
        return 0;
    }

    outb(ATA_SECTOR_COUNT, 1u);
    outb(ATA_LBA_LOW, (unsigned char)(lba & 0xFFu));
    outb(ATA_LBA_MID, (unsigned char)((lba >> 8) & 0xFFu));
    outb(ATA_LBA_HIGH, (unsigned char)((lba >> 16) & 0xFFu));
    outb(ATA_STATUS_COMMAND, ATA_CMD_WRITE_SECTORS);

    if (!ata_wait_drq()) {
        return 0;
    }

    for (unsigned int i = 0; i < SAVE_SECTOR_WORDS; ++i) {
        outw(ATA_DATA, buffer[i]);
    }

    if (!ata_wait_not_busy()) {
        return 0;
    }
    outb(ATA_STATUS_COMMAND, ATA_CMD_CACHE_FLUSH);
    return ata_wait_not_busy();
}

static unsigned char *sector_bytes(uint16_t *sector) {
    return (unsigned char *)sector;
}

static const unsigned char *const_sector_bytes(const uint16_t *sector) {
    return (const unsigned char *)sector;
}

static uint32_t load_le32(const unsigned char *bytes) {
    return (uint32_t)bytes[0] | ((uint32_t)bytes[1] << 8) | ((uint32_t)bytes[2] << 16) |
           ((uint32_t)bytes[3] << 24);
}

static void store_le32(unsigned char *bytes, uint32_t value) {
    bytes[0] = (unsigned char)(value & 0xFFu);
    bytes[1] = (unsigned char)((value >> 8) & 0xFFu);
    bytes[2] = (unsigned char)((value >> 16) & 0xFFu);
    bytes[3] = (unsigned char)((value >> 24) & 0xFFu);
}

static uint32_t checksum_prefix(const unsigned char *bytes) {
    uint32_t hash = 2166136261u;
    for (unsigned int i = 0; i < 12u; ++i) {
        hash ^= bytes[i];
        hash *= 16777619u;
    }
    return hash;
}

static int save_magic_matches(const unsigned char *bytes) {
    for (unsigned int i = 0; i < SAVE_MAGIC_SIZE; ++i) {
        if (bytes[i] != save_magic[i]) {
            return 0;
        }
    }
    return 1;
}

static int save_payload_valid(const uint16_t *sector) {
    const unsigned char *bytes = const_sector_bytes(sector);
    uint32_t expected;
    uint32_t actual;

    if (!save_magic_matches(bytes)) {
        return 0;
    }

    expected = load_le32(bytes + 12u);
    actual = checksum_prefix(bytes);
    return expected == actual;
}

static void save_payload_write(uint16_t *sector, uint32_t generation) {
    unsigned char *bytes = sector_bytes(sector);

    for (unsigned int i = 0; i < SAVE_SECTOR_BYTES; ++i) {
        bytes[i] = 0u;
    }
    for (unsigned int i = 0; i < SAVE_MAGIC_SIZE; ++i) {
        bytes[i] = save_magic[i];
    }
    store_le32(bytes + 8u, generation);
    store_le32(bytes + 12u, checksum_prefix(bytes));
    for (unsigned int i = 16u; i < 32u; ++i) {
        bytes[i] = (unsigned char)(generation + i);
    }
}

static uint32_t save_generation(const uint16_t *sector) {
    return load_le32(const_sector_bytes(sector) + 8u);
}

static void persistent_save_bad(const char *reason) {
    serial_write("PERSIST_SAVE_BAD reason=");
    serial_write(reason);
    serial_write("\n");
}

void persistent_save_smoke_test(void) {
    uint16_t sector[SAVE_SECTOR_WORDS];
    uint32_t previous_generation = 0u;
    uint32_t next_generation = 1u;

    serial_write("PERSIST_SAVE_SMOKE_START\n");
    serial_write("PERSIST_SAVE_LBA=");
    serial_write_hex32(SAVE_LBA);
    serial_write("\n");

    if (!ata_read_sector(SAVE_LBA, sector)) {
        persistent_save_bad("read-initial");
        return;
    }

    if (save_payload_valid(sector)) {
        previous_generation = save_generation(sector);
        next_generation = previous_generation + 1u;
        serial_write("PERSIST_SAVE_READBACK_OK\n");
        serial_write("PERSIST_SAVE_PREVIOUS_GENERATION=");
        serial_write_hex32(previous_generation);
        serial_write("\n");
    } else {
        serial_write("PERSIST_SAVE_EMPTY_OR_INVALID\n");
    }

    save_payload_write(sector, next_generation);
    if (!ata_write_sector(SAVE_LBA, sector)) {
        persistent_save_bad("write");
        return;
    }

    for (unsigned int i = 0; i < SAVE_SECTOR_WORDS; ++i) {
        sector[i] = 0u;
    }
    if (!ata_read_sector(SAVE_LBA, sector) || !save_payload_valid(sector) ||
        save_generation(sector) != next_generation) {
        persistent_save_bad("verify");
        return;
    }

    serial_write("PERSIST_SAVE_WRITE_OK\n");
    serial_write("PERSIST_SAVE_GENERATION=");
    serial_write_hex32(next_generation);
    serial_write("\n");
    if (previous_generation != 0u) {
        serial_write("PERSIST_SAVE_PERSISTED_ACROSS_BOOT_OK\n");
    }
    serial_write("PERSIST_SAVE_OK\n");
}
