#include "doom_port.h"
#include "doom_platform.h"

#ifdef DOOM_PORT_KERNEL
#include "display.h"
#ifdef DOOM_PORT_KERNEL_IRQ_RUNTIME
#include "interrupts.h"
#endif
#include "keyboard.h"
#include "serial.h"
#include "timer.h"
#include "doomkeys.h"
#endif

#ifdef DOOM_PORT_HOST_EXIT_AFTER_FRAME
#include <stdio.h>
#include <stdlib.h>
#endif

static uint32_t fake_ticks_ms;
static uint32_t last_frame_checksum;
static uint32_t frame_count;
static uint32_t key_event_count;
static uint32_t key_event_sequence;
static uint32_t last_key;

#ifdef DOOM_PORT_KERNEL
static int keyboard_extended_scancode;
#endif

#ifdef DOOM_PORT_KERNEL_FRAME_DUMP
#define FRAME_DUMP_WIDTH ((size_t)DOOMGENERIC_RESX)
#define FRAME_DUMP_HEIGHT ((size_t)DOOMGENERIC_RESY)
#define FRAME_DUMP_SOURCE_WIDTH ((size_t)DOOMGENERIC_RESX)
#define FRAME_DUMP_SOURCE_HEIGHT ((size_t)DOOMGENERIC_RESY)
static int frame_dump_requested;
static int frame_dump_written;

static void frame_dump_write_dec(size_t value) {
    char digits[20];
    size_t count = 0;

    if (value == 0u) {
        serial_write_char('0');
        return;
    }

    while (value > 0u && count < sizeof(digits)) {
        digits[count++] = (char)('0' + (value % 10u));
        value /= 10u;
    }
    while (count > 0u) {
        serial_write_char(digits[--count]);
    }
}
#endif

pixel_t *DG_ScreenBuffer __attribute__((weak));

void doom_os_init(void) {
    fake_ticks_ms = 0;
    last_frame_checksum = 0;
    frame_count = 0;
    key_event_count = 0;
    key_event_sequence = 0;
    last_key = 0;
#ifdef DOOM_PORT_KERNEL
    keyboard_extended_scancode = 0;
#endif
#ifdef DOOM_PORT_KERNEL_FRAME_DUMP
    frame_dump_requested = 0;
    frame_dump_written = 0;
#endif
}

void doom_os_draw_frame(const uint32_t *pixels, size_t pixel_count) {
    uint32_t checksum = 2166136261u;
    for (size_t i = 0; i < pixel_count; ++i) {
        checksum ^= pixels[i];
        checksum *= 16777619u;
    }
    last_frame_checksum = checksum;
}

uint32_t doom_os_get_ticks_ms(void) {
#ifdef DOOM_PORT_KERNEL_IRQ_RUNTIME
    return interrupts_timer_ticks_ms();
#elif defined(DOOM_PORT_KERNEL)
    return timer_ticks_ms();
#else
    fake_ticks_ms += 16u;
    return fake_ticks_ms;
#endif
}

void doom_os_sleep_ms(uint32_t ms) {
#ifdef DOOM_PORT_KERNEL_IRQ_RUNTIME
    uint32_t start = interrupts_timer_ticks_ms();
    while ((interrupts_timer_ticks_ms() - start) < ms) {
        __asm__ volatile ("pause");
    }
#elif defined(DOOM_PORT_KERNEL)
    timer_sleep_ms(ms);
#else
    fake_ticks_ms += ms;
#endif
}

#ifdef DOOM_PORT_KERNEL
static void record_key_event(int pressed, unsigned char doom_key, unsigned char scancode, int extended) {
    ++key_event_count;
    ++key_event_sequence;
    last_key = (uint32_t)doom_key;
    serial_write("DOOM_KEY_EVENT_FULL seq=");
    serial_write_hex32(key_event_sequence);
    serial_write(" pressed=");
    serial_write_hex32((unsigned int)pressed);
    serial_write(" key=");
    serial_write_hex32((unsigned int)doom_key);
    serial_write(" scancode=");
    serial_write_hex32((unsigned int)scancode);
    serial_write(" extended=");
    serial_write_hex32((unsigned int)extended);
    serial_write("\n");
#ifdef DOOM_PORT_KERNEL_IRQ_RUNTIME
    serial_write("DOOM_IRQ_KEY_EVENT_FULL seq=");
    serial_write_hex32(key_event_sequence);
    serial_write(" pressed=");
    serial_write_hex32((unsigned int)pressed);
    serial_write(" key=");
    serial_write_hex32((unsigned int)doom_key);
    serial_write(" scancode=");
    serial_write_hex32((unsigned int)scancode);
    serial_write(" extended=");
    serial_write_hex32((unsigned int)extended);
    serial_write("\n");
#endif
    serial_write("DOOM_KEY_EVENT_PRESSED=");
    serial_write_hex32((unsigned int)pressed);
    serial_write("\n");
    serial_write("DOOM_KEY_EVENT_KEY=");
    serial_write_hex32((unsigned int)doom_key);
    serial_write("\n");
}
#endif

#ifdef DOOM_PORT_KERNEL
static unsigned char map_set1_scancode(unsigned char scancode, int extended) {
    switch (scancode) {
    case 0x01:
        return KEY_ESCAPE;
    case 0x1C:
        return KEY_ENTER;
    case 0x1D:
        return KEY_FIRE;
    case 0x39:
        return KEY_USE;
    default:
        break;
    }

    if (extended) {
        switch (scancode) {
        case 0x48:
            return KEY_UPARROW;
        case 0x50:
            return KEY_DOWNARROW;
        case 0x4B:
            return KEY_LEFTARROW;
        case 0x4D:
            return KEY_RIGHTARROW;
        default:
            return 0;
        }
    }

    if (scancode >= 0x10 && scancode <= 0x19) {
        static const unsigned char row[] = "qwertyuiop";
        return row[scancode - 0x10];
    }
    if (scancode >= 0x1E && scancode <= 0x26) {
        static const unsigned char row[] = "asdfghjkl";
        return row[scancode - 0x1E];
    }
    if (scancode >= 0x2C && scancode <= 0x32) {
        static const unsigned char row[] = "zxcvbnm";
        return row[scancode - 0x2C];
    }

    return 0;
}
#endif

int doom_os_get_key(int *pressed, unsigned char *doom_key) {
#ifdef DOOM_PORT_KERNEL
    for (;;) {
        unsigned char scancode = 0;
        int is_release;
        int extended;
        unsigned char mapped_key;

#ifdef DOOM_PORT_KERNEL_IRQ_RUNTIME
        if (!interrupts_keyboard_pop_scancode(&scancode)) {
            return 0;
        }
#else
        if (!keyboard_read_scancode(&scancode)) {
            return 0;
        }
#endif

        if (scancode == 0xE0u) {
            keyboard_extended_scancode = 1;
            continue;
        }

        is_release = (scancode & 0x80u) != 0;
        scancode &= 0x7Fu;
        extended = keyboard_extended_scancode;
        mapped_key = map_set1_scancode(scancode, extended);
        keyboard_extended_scancode = 0;

        if (mapped_key == 0u) {
            continue;
        }

        if (pressed != 0) {
            *pressed = is_release ? 0 : 1;
        }
        if (doom_key != 0) {
            *doom_key = mapped_key;
        }

        record_key_event(is_release ? 0 : 1, mapped_key, scancode, extended);
        return 1;
    }
#else
    if (pressed != 0) {
        *pressed = 0;
    }
    if (doom_key != 0) {
        *doom_key = 0;
    }
    return 0;
#endif
}

uint32_t doom_os_last_frame_checksum(void) {
    return last_frame_checksum;
}

uint32_t doom_os_frame_count(void) {
    return frame_count;
}

uint32_t doom_os_key_event_count(void) {
    return key_event_count;
}

uint32_t doom_os_last_key(void) {
    return last_key;
}

uint32_t doom_os_live_display_frame_count(void) {
#ifdef DOOM_PORT_KERNEL_LIVE_DISPLAY
    return display_live_frame_count();
#else
    return 0;
#endif
}

uint32_t doom_os_live_display_last_checksum(void) {
#ifdef DOOM_PORT_KERNEL_LIVE_DISPLAY
    return display_live_last_checksum();
#else
    return 0;
#endif
}

void doom_os_request_frame_dump(void) {
#ifdef DOOM_PORT_KERNEL_FRAME_DUMP
    frame_dump_requested = 1;
#endif
}

int doom_os_frame_dump_written(void) {
#ifdef DOOM_PORT_KERNEL_FRAME_DUMP
    return frame_dump_written;
#else
    return 0;
#endif
}

void DG_Init(void) {
    doom_os_init();
}

void DG_DrawFrame(void) {
    if (DG_ScreenBuffer == 0) {
        last_frame_checksum = 0;
        return;
    }

    doom_os_draw_frame((const uint32_t *)DG_ScreenBuffer, (size_t)DOOMGENERIC_RESX * (size_t)DOOMGENERIC_RESY);
    ++frame_count;

#ifdef DOOM_PORT_KERNEL_LIVE_DISPLAY
    if (display_blit_argb32_frame((const unsigned int *)DG_ScreenBuffer, (unsigned int)DOOMGENERIC_RESX, (unsigned int)DOOMGENERIC_RESY)) {
        serial_write("LIVE_DISPLAY_FRAME_CHECKSUM=");
        serial_write_hex32(display_live_last_checksum());
        serial_write("\n");
    }
#endif

#ifdef DOOM_PORT_KERNEL_FRAME_LOG
    serial_write("DOOM_KERNEL_FRAME_CHECKSUM=");
    serial_write_hex32(last_frame_checksum);
    serial_write("\n");
#endif

#ifdef DOOM_PORT_KERNEL_FRAME_DUMP
    if (frame_dump_requested && !frame_dump_written) {
        static const char hex[] = "0123456789ABCDEF";
        const uint32_t *pixels = (const uint32_t *)DG_ScreenBuffer;

        serial_write("DOOM_KERNEL_FRAME_DUMP_BEGIN width=");
        frame_dump_write_dec(FRAME_DUMP_WIDTH);
        serial_write(" height=");
        frame_dump_write_dec(FRAME_DUMP_HEIGHT);
        serial_write("\n");
        for (size_t y = 0; y < FRAME_DUMP_HEIGHT; ++y) {
            size_t src_y = (y * FRAME_DUMP_SOURCE_HEIGHT) / FRAME_DUMP_HEIGHT;
            serial_write("DOOM_KERNEL_FRAME_DUMP_ROW=");
            for (size_t x = 0; x < FRAME_DUMP_WIDTH; ++x) {
                size_t src_x = (x * FRAME_DUMP_SOURCE_WIDTH) / FRAME_DUMP_WIDTH;
                uint32_t pixel = pixels[(src_y * FRAME_DUMP_SOURCE_WIDTH) + src_x];
                unsigned int red = (pixel >> 16u) & 0xFFu;
                unsigned int green = (pixel >> 8u) & 0xFFu;
                unsigned int blue = pixel & 0xFFu;
                unsigned int rgb[3] = {red, green, blue};
                for (unsigned int i = 0; i < 3u; ++i) {
                    serial_write_char(hex[(rgb[i] >> 4u) & 0xFu]);
                    serial_write_char(hex[rgb[i] & 0xFu]);
                }
            }
            serial_write("\n");
        }
        serial_write("DOOM_KERNEL_FRAME_DUMP_END\n");
        frame_dump_written = 1;
        frame_dump_requested = 0;
    }
#endif

#ifdef DOOM_PORT_HOST_EXIT_AFTER_FRAME
    printf("FREEDOOM_HOST_FRAME_CHECKSUM=0x%08X\n", last_frame_checksum);
    printf("FREEDOOM_HOST_FRAME_OK\n");
    exit(0);
#endif
}

void DG_SleepMs(uint32_t ms) {
    doom_os_sleep_ms(ms);
}

uint32_t DG_GetTicksMs(void) {
    return doom_os_get_ticks_ms();
}

int DG_GetKey(int *pressed, unsigned char *key) {
    return doom_os_get_key(pressed, key);
}

void DG_SetWindowTitle(const char *title) {
    (void)title;
}
