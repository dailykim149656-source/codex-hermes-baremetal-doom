#include "keyboard.h"
#include "serial.h"

#define PS2_DATA_PORT 0x60
#define PS2_STATUS_PORT 0x64
#define PS2_STATUS_OUTPUT_FULL 0x01
#define KEY_A_MAKE_SET1 0x1E

static inline unsigned char inb(unsigned short port) {
    unsigned char value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

void keyboard_init(void) {
    serial_write("INPUT_WAITING\n");
}

int keyboard_read_scancode(unsigned char *scancode) {
    if ((inb(PS2_STATUS_PORT) & PS2_STATUS_OUTPUT_FULL) == 0) {
        return 0;
    }

    *scancode = inb(PS2_DATA_PORT);
    return 1;
}

void keyboard_smoke_test(void) {
    keyboard_init();

    for (;;) {
        unsigned char scancode = 0;
        if (!keyboard_read_scancode(&scancode)) {
            __asm__ volatile ("pause");
            continue;
        }

        serial_write("KEY_EVENT_SET1=");
        serial_write_hex32((unsigned int)scancode);
        serial_write("\n");

        if (scancode == KEY_A_MAKE_SET1) {
            serial_write("INPUT_OK\n");
            return;
        }
    }
}
