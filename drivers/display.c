#include "display.h"
#include "serial.h"

#define VGA_WIDTH 80u
#define VGA_HEIGHT 25u
#define VGA_MEMORY ((volatile unsigned short *)0xB8000u)
#define VGA_COLOR_LIGHT_GREY_ON_BLUE 0x1Fu
#define VGA_COLOR_LIGHT_GREEN_ON_BLACK 0x0Au

static unsigned short vga_entry(char c, unsigned char color) {
    return (unsigned short)c | ((unsigned short)color << 8);
}

void display_init(void) {
    for (unsigned int i = 0; i < VGA_WIDTH * VGA_HEIGHT; ++i) {
        VGA_MEMORY[i] = vga_entry(' ', VGA_COLOR_LIGHT_GREY_ON_BLUE);
    }
}

void display_write_text(const char *text, unsigned char color, unsigned int row, unsigned int col) {
    if (row >= VGA_HEIGHT || col >= VGA_WIDTH) {
        return;
    }

    unsigned int index = row * VGA_WIDTH + col;
    while (*text && index < VGA_WIDTH * VGA_HEIGHT) {
        VGA_MEMORY[index++] = vga_entry(*text++, color);
    }
}

unsigned int display_checksum(void) {
    unsigned int hash = 2166136261u;
    for (unsigned int i = 0; i < VGA_WIDTH * VGA_HEIGHT; ++i) {
        unsigned short cell = VGA_MEMORY[i];
        hash ^= (unsigned int)(cell & 0xFFu);
        hash *= 16777619u;
        hash ^= (unsigned int)((cell >> 8) & 0xFFu);
        hash *= 16777619u;
    }
    return hash;
}

void display_smoke_test(void) {
    display_init();
    display_write_text("HERMES OS-DOOM DISPLAY", VGA_COLOR_LIGHT_GREEN_ON_BLACK, 0, 0);
    display_write_text("VGA TEXT MODE SMOKE", VGA_COLOR_LIGHT_GREY_ON_BLUE, 1, 0);

    serial_write("DISPLAY_CHECKSUM=");
    serial_write_hex32(display_checksum());
    serial_write("\n");
    serial_write("DISPLAY_OK\n");
}
