#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_DIR="$ROOT_DIR/build/hardening"
LOG_FILE="$LOG_DIR/hardening.log"
mkdir -p "$LOG_DIR"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
rm -f "$LOG_FILE"

cd "$ROOT_DIR"

cat > "$BUILD_DIR/wad_hardening_test.c" <<'C'
#include <stddef.h>
#include <stdint.h>

#include "freedoom_wad.h"

const unsigned char _binary_build_freedoom2_wad_start[1] = {0};
const unsigned char _binary_build_freedoom2_wad_end[1] = {0};

static void put_le32(unsigned char *p, uint32_t value) {
    p[0] = (unsigned char)(value & 0xFFu);
    p[1] = (unsigned char)((value >> 8) & 0xFFu);
    p[2] = (unsigned char)((value >> 16) & 0xFFu);
    p[3] = (unsigned char)((value >> 24) & 0xFFu);
}

static int expect_reject(const unsigned char *data, size_t size) {
    return freedoom_wad_validate_image(data, size) == 0;
}

static int expect_accept(const unsigned char *data, size_t size) {
    return freedoom_wad_validate_image(data, size) == 1;
}

int main(void) {
    unsigned char valid[32] = {0};
    valid[0] = 'I'; valid[1] = 'W'; valid[2] = 'A'; valid[3] = 'D';
    put_le32(valid + 4, 1u);
    put_le32(valid + 8, 16u);
    put_le32(valid + 16, 12u);
    put_le32(valid + 20, 4u);
    valid[24] = 'T'; valid[25] = 'E'; valid[26] = 'S'; valid[27] = 'T';

    unsigned char short_header[8] = {'I','W','A','D',0,0,0,0};
    unsigned char bad_dir[12] = {'I','W','A','D',1,0,0,0,40,0,0,0};
    unsigned char bad_lump[32] = {0};
    bad_lump[0] = 'I'; bad_lump[1] = 'W'; bad_lump[2] = 'A'; bad_lump[3] = 'D';
    put_le32(bad_lump + 4, 1u);
    put_le32(bad_lump + 8, 16u);
    put_le32(bad_lump + 16, 31u);
    put_le32(bad_lump + 20, 4u);
    bad_lump[24] = 'B'; bad_lump[25] = 'A'; bad_lump[26] = 'D';

    if (!expect_accept(valid, sizeof(valid))) return 1;
    if (!expect_reject(short_header, sizeof(short_header))) return 2;
    if (!expect_reject(bad_dir, sizeof(bad_dir))) return 3;
    if (!expect_reject(bad_lump, sizeof(bad_lump))) return 4;
    return 0;
}
C

cat > "$BUILD_DIR/libc_hardening_test.c" <<'C'
#define malloc kc_malloc
#define calloc kc_calloc
#define realloc kc_realloc
#define free kc_free
#define fread kc_fread
#define fwrite kc_fwrite
#define fseek kc_fseek
#define ftell kc_ftell
#define fopen kc_fopen
#define fclose kc_fclose
#define fflush kc_fflush
#define fgetc kc_fgetc
#define fgets kc_fgets
#define fprintf kc_fprintf
#define vfprintf kc_vfprintf
#define printf kc_printf
#define puts kc_puts
#define putchar kc_putchar
#define remove kc_remove
#define rename kc_rename
#define mkdir kc_mkdir
#define unlink kc_unlink
#define stat kc_stat
#define access kc_access
#define close kc_close
#define read kc_read
#define write kc_write
#define system kc_system
#define abort kc_abort
#define exit kc_exit
#include "ports/doomgeneric/kernel_compat/libc.c"
#undef malloc
#undef calloc
#undef realloc
#undef free
#undef fread
#undef fwrite
#undef fseek
#undef ftell
#undef fopen
#undef fclose
#undef fflush
#undef fgetc
#undef fgets
#undef fprintf
#undef vfprintf
#undef printf
#undef puts
#undef putchar
#undef remove
#undef rename
#undef mkdir
#undef unlink
#undef stat
#undef access
#undef close
#undef read
#undef write
#undef system
#undef abort
#undef exit

#include <errno.h>
#include <stddef.h>
#include <stdint.h>

void serial_write(const char *text) { (void)text; }
void serial_write_hex32(unsigned int value) { (void)value; }

static unsigned char fake_wad[32];

int freedoom_wad_init(void) { return 1; }
size_t freedoom_wad_size(void) { return sizeof(fake_wad); }
uint32_t freedoom_wad_lump_count(void) { return 0; }
uint32_t freedoom_wad_directory_offset(void) { return 0; }
int freedoom_wad_find_lump(const char *name, FreedoomWadLump *out) { (void)name; (void)out; return 0; }
int freedoom_wad_read_lump(const char *name, void *dst, size_t dst_size, size_t *out_size) { (void)name; (void)dst; (void)dst_size; (void)out_size; return 0; }
int freedoom_wad_read_at(uint32_t offset, void *dst, size_t dst_size) {
    unsigned char *out = (unsigned char *)dst;
    if ((size_t)offset > sizeof(fake_wad) || dst_size > sizeof(fake_wad) - (size_t)offset) return 0;
    for (size_t i = 0; i < dst_size; ++i) out[i] = fake_wad[(size_t)offset + i];
    return 1;
}
uint32_t freedoom_wad_checksum(const unsigned char *data, size_t size) { (void)data; (void)size; return 0; }

int main(void) {
    FILE *wad = kc_fopen("freedoom2.wad", "rb");
    unsigned char buf[4];
    if (wad == 0) return 1;
    if (kc_fseek(wad, -1L, SEEK_SET) == 0) return 2;
    if (kc_fseek(wad, 40L, SEEK_SET) == 0) return 3;
    if (kc_fseek(wad, 0L, SEEK_SET) != 0) return 4;
    if (kc_fread(buf, ((size_t)-1) / 2u + 1u, 2u, wad) != 0u) return 5;
    if (kc_remove("x") == 0 || errno != ENOSYS) return 6;
    if (kc_rename("x", "y") == 0 || errno != ENOSYS) return 7;
    if (kc_mkdir("x", 0) == 0 || errno != ENOSYS) return 8;
    if (kc_unlink("x") == 0 || errno != ENOSYS) return 9;
    return 0;
}
C

gcc -std=c99 -Wall -Wextra -Werror \
  -Iports/doomgeneric \
  -Iruntime \
  ports/doomgeneric/freedoom_wad.c \
  "$BUILD_DIR/wad_hardening_test.c" \
  -o "$BUILD_DIR/wad_hardening_test" \
  >> "$LOG_FILE" 2>&1
"$BUILD_DIR/wad_hardening_test" >> "$LOG_FILE" 2>&1

gcc -std=c99 -Wall -Wextra -Werror -Wno-pointer-to-int-cast -fno-builtin \
  -I. \
  -Iports/doomgeneric/kernel_compat/include \
  -Iports/doomgeneric/kernel_compat \
  -Iports/doomgeneric \
  -Ikernel \
  -Idrivers \
  -Iruntime \
  ports/doomgeneric/kernel_compat/embedded_file.c \
  "$BUILD_DIR/libc_hardening_test.c" \
  -o "$BUILD_DIR/libc_hardening_test" \
  >> "$LOG_FILE" 2>&1
"$BUILD_DIR/libc_hardening_test" >> "$LOG_FILE" 2>&1

echo "HARDENING_OK" | tee -a "$LOG_FILE"
