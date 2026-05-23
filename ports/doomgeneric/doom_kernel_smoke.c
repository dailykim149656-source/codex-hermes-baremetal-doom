#include "doom_kernel_smoke.h"

#include "doom_port.h"
#include "doom_platform.h"
#include "serial.h"

static pixel_t doom_kernel_frame[DOOMGENERIC_RESX * DOOMGENERIC_RESY];

static uint32_t checksum_pixels(const pixel_t *pixels, size_t pixel_count) {
    uint32_t checksum = 2166136261u;
    for (size_t i = 0; i < pixel_count; ++i) {
        checksum ^= (uint32_t)pixels[i];
        checksum *= 16777619u;
    }
    return checksum;
}

static pixel_t make_kernel_pixel(unsigned int x, unsigned int y) {
    uint8_t r = (uint8_t)((x * 255u) / (DOOMGENERIC_RESX - 1u));
    uint8_t g = (uint8_t)((y * 255u) / (DOOMGENERIC_RESY - 1u));
    uint8_t b = (uint8_t)(((x ^ y) * 255u) / 511u);
    return (pixel_t)(((uint32_t)r << 16) | ((uint32_t)g << 8) | (uint32_t)b);
}

void doom_kernel_bridge_smoke_test(void) {
    const size_t pixel_count = (size_t)DOOMGENERIC_RESX * (size_t)DOOMGENERIC_RESY;

    serial_write("DOOM_OS_BRIDGE_START\n");
    DG_Init();
    DG_ScreenBuffer = doom_kernel_frame;

    for (unsigned int y = 0; y < DOOMGENERIC_RESY; ++y) {
        for (unsigned int x = 0; x < DOOMGENERIC_RESX; ++x) {
            doom_kernel_frame[(size_t)y * (size_t)DOOMGENERIC_RESX + (size_t)x] = make_kernel_pixel(x, y);
        }
    }

    uint32_t expected = checksum_pixels(doom_kernel_frame, pixel_count);
    uint32_t before_ticks = DG_GetTicksMs();
    DG_SleepMs(5u);
    uint32_t after_ticks = DG_GetTicksMs();
    DG_DrawFrame();
    uint32_t actual = doom_os_last_frame_checksum();

    serial_write("DOOM_OS_FRAME_CHECKSUM=");
    serial_write_hex32(actual);
    serial_write("\n");
    serial_write("DOOM_OS_TICKS_BEFORE=");
    serial_write_hex32(before_ticks);
    serial_write("\n");
    serial_write("DOOM_OS_TICKS_AFTER=");
    serial_write_hex32(after_ticks);
    serial_write("\n");

    if (actual == expected && after_ticks >= before_ticks) {
        serial_write("DOOM_OS_BRIDGE_OK\n");
    } else {
        serial_write("DOOM_OS_BRIDGE_BAD\n");
    }
}
