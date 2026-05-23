#include "timer.h"
#include "serial.h"

#define PIT_CHANNEL0_PORT 0x40
#define PIT_COMMAND_PORT 0x43
#define PIT_COMMAND_CHANNEL0_LOHI_MODE2 0x34
#define PIT_INPUT_HZ 1193182u
#define TIMER_HZ 1000u
#define PIT_RELOAD ((uint16_t)(PIT_INPUT_HZ / TIMER_HZ))

static uint32_t timer_ms;
static uint32_t pit_fraction;
static uint16_t last_counter;

static inline void outb(unsigned short port, unsigned char value) {
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}

static inline unsigned char inb(unsigned short port) {
    unsigned char value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

static uint16_t pit_read_counter(void) {
    outb(PIT_COMMAND_PORT, 0x00);
    unsigned char lo = inb(PIT_CHANNEL0_PORT);
    unsigned char hi = inb(PIT_CHANNEL0_PORT);
    uint16_t value = (uint16_t)lo | ((uint16_t)hi << 8);
    return value == 0 ? PIT_RELOAD : value;
}

static void timer_update(void) {
    uint16_t current = pit_read_counter();
    uint32_t elapsed_counts;

    if (last_counter >= current) {
        elapsed_counts = (uint32_t)(last_counter - current);
    } else {
        elapsed_counts = (uint32_t)last_counter + (uint32_t)(PIT_RELOAD - current);
    }

    pit_fraction += elapsed_counts;
    while (pit_fraction >= PIT_RELOAD) {
        ++timer_ms;
        pit_fraction -= PIT_RELOAD;
    }

    last_counter = current;
}

void timer_init(void) {
    timer_ms = 0;
    pit_fraction = 0;

    outb(PIT_COMMAND_PORT, PIT_COMMAND_CHANNEL0_LOHI_MODE2);
    outb(PIT_CHANNEL0_PORT, (unsigned char)(PIT_RELOAD & 0xFFu));
    outb(PIT_CHANNEL0_PORT, (unsigned char)((PIT_RELOAD >> 8) & 0xFFu));

    last_counter = pit_read_counter();
    serial_write("TIMER_INIT\n");
}

uint32_t timer_ticks_ms(void) {
    timer_update();
    return timer_ms;
}

void timer_sleep_ms(uint32_t ms) {
    uint32_t start = timer_ticks_ms();
    while ((timer_ticks_ms() - start) < ms) {
        __asm__ volatile ("pause");
    }
}

void timer_smoke_test(void) {
    timer_init();

    uint32_t start = timer_ticks_ms();
    timer_sleep_ms(20);
    uint32_t mid = timer_ticks_ms();
    timer_sleep_ms(30);
    uint32_t end = timer_ticks_ms();
    uint32_t delta = end - start;

    serial_write("TIMER_START=");
    serial_write_hex32(start);
    serial_write("\n");
    serial_write("TIMER_MID=");
    serial_write_hex32(mid);
    serial_write("\n");
    serial_write("TIMER_END=");
    serial_write_hex32(end);
    serial_write("\n");
    serial_write("TIMER_DELTA_MS=");
    serial_write_hex32(delta);
    serial_write("\n");

    if (mid > start && end > mid && delta >= 45u && delta <= 200u) {
        serial_write("TIMER_OK\n");
    } else {
        serial_write("TIMER_BAD_DELTA\n");
    }
}
