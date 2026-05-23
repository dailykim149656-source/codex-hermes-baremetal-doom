#include "doom_port.h"
#include "doom_platform.h"

#include <stdio.h>
#include <stdint.h>

static uint32_t expected_checksum(const uint32_t *pixels, size_t pixel_count) {
    uint32_t checksum = 2166136261u;
    for (size_t i = 0; i < pixel_count; ++i) {
        checksum ^= pixels[i];
        checksum *= 16777619u;
    }
    return checksum;
}

static uint32_t make_pixel(unsigned int x, unsigned int y) {
    uint8_t r = (uint8_t)((x * 255u) / (DOOMGENERIC_RESX - 1u));
    uint8_t g = (uint8_t)((y * 255u) / (DOOMGENERIC_RESY - 1u));
    uint8_t b = (uint8_t)(((x ^ y) * 255u) / 511u);
    return ((uint32_t)r << 16) | ((uint32_t)g << 8) | (uint32_t)b;
}

static int write_ppm(const char *path, const uint32_t *pixels) {
    FILE *out = fopen(path, "wb");
    if (out == 0) {
        return 0;
    }

    fprintf(out, "P6\n%u %u\n255\n", (unsigned int)DOOMGENERIC_RESX, (unsigned int)DOOMGENERIC_RESY);
    for (size_t i = 0; i < (size_t)DOOMGENERIC_RESX * (size_t)DOOMGENERIC_RESY; ++i) {
        unsigned char rgb[3] = {
            (unsigned char)((pixels[i] >> 16) & 0xFFu),
            (unsigned char)((pixels[i] >> 8) & 0xFFu),
            (unsigned char)(pixels[i] & 0xFFu),
        };
        if (fwrite(rgb, 1, sizeof(rgb), out) != sizeof(rgb)) {
            fclose(out);
            return 0;
        }
    }

    return fclose(out) == 0;
}

int main(int argc, char **argv) {
    static pixel_t frame[DOOMGENERIC_RESX * DOOMGENERIC_RESY];
    const char *ppm_path = argc > 1 ? argv[1] : "artifacts/screenshots/doom-frame.ppm";

    DG_Init();
    DG_ScreenBuffer = frame;

    for (unsigned int y = 0; y < DOOMGENERIC_RESY; ++y) {
        for (unsigned int x = 0; x < DOOMGENERIC_RESX; ++x) {
            frame[y * DOOMGENERIC_RESX + x] = make_pixel(x, y);
        }
    }

    DG_DrawFrame();

    uint32_t expected = expected_checksum((const uint32_t *)frame, (size_t)DOOMGENERIC_RESX * (size_t)DOOMGENERIC_RESY);
    uint32_t actual = doom_os_last_frame_checksum();
    if (actual != expected) {
        fprintf(stderr, "DOOM_FRAME_FAIL: checksum mismatch expected=0x%08X actual=0x%08X\n", expected, actual);
        return 1;
    }

    if (!write_ppm(ppm_path, (const uint32_t *)frame)) {
        fprintf(stderr, "DOOM_FRAME_FAIL: could not write %s\n", ppm_path);
        return 1;
    }

    printf("DOOM_FRAME_CHECKSUM=0x%08X\n", actual);
    printf("DOOM_FRAME_PPM=%s\n", ppm_path);
    printf("DOOM_FRAME_1_OK\n");
    return 0;
}
