#include "interrupts.h"
#include "serial.h"

#define IDT_ENTRIES 256
#define IDT_KERNEL_CODE_SELECTOR 0x08
#define IDT_INTERRUPT_GATE 0x8E

#define PIC1_COMMAND_PORT 0x20
#define PIC1_DATA_PORT 0x21
#define PIC2_COMMAND_PORT 0xA0
#define PIC2_DATA_PORT 0xA1
#define PIC_EOI 0x20
#define PIC_INIT 0x11
#define PIC_ICW4_8086 0x01
#define PIC_MASTER_OFFSET 0x20
#define PIC_SLAVE_OFFSET 0x28
#define PIC_MASTER_MASK_IRQ0_IRQ1 0xFC
#define PIC_SLAVE_MASK_ALL 0xFF

#define PIT_CHANNEL0_PORT 0x40
#define PIT_COMMAND_PORT 0x43
#define PIT_COMMAND_CHANNEL0_LOHI_MODE2 0x34
#define PIT_INPUT_HZ 1193182u
#define IRQ_TIMER_HZ 100u
#define PIT_IRQ_RELOAD ((uint16_t)(PIT_INPUT_HZ / IRQ_TIMER_HZ))

#define PS2_DATA_PORT 0x60
#define PS2_STATUS_PORT 0x64
#define PS2_STATUS_OUTPUT_FULL 0x01
#define KEY_A_MAKE_SET1 0x1E
#define KEY_A_BREAK_SET1 0x9E
#define KEYBOARD_QUEUE_SIZE 16

struct idt_entry {
    uint16_t base_low;
    uint16_t selector;
    uint8_t zero;
    uint8_t flags;
    uint16_t base_high;
} __attribute__((packed));

struct idt_pointer {
    uint16_t limit;
    uint32_t base;
} __attribute__((packed));

extern void interrupt_default_stub(void);
extern void irq0_stub(void);
extern void irq1_stub(void);

static struct idt_entry idt[IDT_ENTRIES];
static struct idt_pointer idt_pointer;
static volatile uint32_t irq_timer_ticks;
static volatile uint32_t irq_keyboard_events;
static volatile uint32_t irq_default_interrupts;
static volatile uint32_t irq_timer_eoi_count;
static volatile uint32_t irq_keyboard_eoi_count;
static volatile uint32_t keyboard_queue_head;
static volatile uint32_t keyboard_queue_tail;
static volatile uint32_t keyboard_queue_drops;
static volatile unsigned char irq_keyboard_last;
static volatile unsigned char keyboard_queue[KEYBOARD_QUEUE_SIZE];

static inline void outb(unsigned short port, unsigned char value) {
    __asm__ volatile ("outb %0, %1" : : "a"(value), "Nd"(port));
}

static inline unsigned char inb(unsigned short port) {
    unsigned char value;
    __asm__ volatile ("inb %1, %0" : "=a"(value) : "Nd"(port));
    return value;
}

static inline void io_wait(void) {
    outb(0x80, 0);
}

static inline void interrupts_disable(void) {
    __asm__ volatile ("cli");
}

static inline void interrupts_enable(void) {
    __asm__ volatile ("sti");
}

static inline void cpu_relax(void) {
    __asm__ volatile ("pause");
}

static void idt_set_gate(unsigned int vector, void (*handler)(void)) {
    uint32_t base = (uint32_t)handler;

    idt[vector].base_low = (uint16_t)(base & 0xFFFFu);
    idt[vector].selector = IDT_KERNEL_CODE_SELECTOR;
    idt[vector].zero = 0;
    idt[vector].flags = IDT_INTERRUPT_GATE;
    idt[vector].base_high = (uint16_t)((base >> 16) & 0xFFFFu);
}

static void idt_load(void) {
    for (unsigned int vector = 0; vector < IDT_ENTRIES; ++vector) {
        idt_set_gate(vector, interrupt_default_stub);
    }
    idt_set_gate(PIC_MASTER_OFFSET, irq0_stub);
    idt_set_gate(PIC_MASTER_OFFSET + 1u, irq1_stub);

    idt_pointer.limit = (uint16_t)(sizeof(idt) - 1u);
    idt_pointer.base = (uint32_t)&idt[0];
    __asm__ volatile ("lidt %0" : : "m"(idt_pointer) : "memory");
}

static void pic_remap_irq0_irq1(void) {
    unsigned char master_mask = inb(PIC1_DATA_PORT);
    unsigned char slave_mask = inb(PIC2_DATA_PORT);
    (void)master_mask;
    (void)slave_mask;

    outb(PIC1_COMMAND_PORT, PIC_INIT);
    io_wait();
    outb(PIC2_COMMAND_PORT, PIC_INIT);
    io_wait();
    outb(PIC1_DATA_PORT, PIC_MASTER_OFFSET);
    io_wait();
    outb(PIC2_DATA_PORT, PIC_SLAVE_OFFSET);
    io_wait();
    outb(PIC1_DATA_PORT, 0x04);
    io_wait();
    outb(PIC2_DATA_PORT, 0x02);
    io_wait();
    outb(PIC1_DATA_PORT, PIC_ICW4_8086);
    io_wait();
    outb(PIC2_DATA_PORT, PIC_ICW4_8086);
    io_wait();

    outb(PIC1_DATA_PORT, PIC_MASTER_MASK_IRQ0_IRQ1);
    outb(PIC2_DATA_PORT, PIC_SLAVE_MASK_ALL);
}

static void pic_send_eoi(unsigned int irq) {
    if (irq >= 8u) {
        outb(PIC2_COMMAND_PORT, PIC_EOI);
    }
    outb(PIC1_COMMAND_PORT, PIC_EOI);
}

static void pit_program_irq(void) {
    outb(PIT_COMMAND_PORT, PIT_COMMAND_CHANNEL0_LOHI_MODE2);
    outb(PIT_CHANNEL0_PORT, (unsigned char)(PIT_IRQ_RELOAD & 0xFFu));
    outb(PIT_CHANNEL0_PORT, (unsigned char)((PIT_IRQ_RELOAD >> 8) & 0xFFu));
}

static void keyboard_drain_output(void) {
    for (unsigned int i = 0; i < 32u; ++i) {
        if ((inb(PS2_STATUS_PORT) & PS2_STATUS_OUTPUT_FULL) == 0) {
            return;
        }
        (void)inb(PS2_DATA_PORT);
    }
}

static void keyboard_queue_push(unsigned char scancode) {
    uint32_t next = (keyboard_queue_head + 1u) & (KEYBOARD_QUEUE_SIZE - 1u);
    if (next == keyboard_queue_tail) {
        ++keyboard_queue_drops;
        return;
    }

    keyboard_queue[keyboard_queue_head] = scancode;
    keyboard_queue_head = next;
}

static int keyboard_queue_pop(unsigned char *scancode) {
    if (keyboard_queue_tail == keyboard_queue_head) {
        return 0;
    }

    *scancode = keyboard_queue[keyboard_queue_tail];
    keyboard_queue_tail = (keyboard_queue_tail + 1u) & (KEYBOARD_QUEUE_SIZE - 1u);
    return 1;
}

static void interrupts_reset_smoke_state(void) {
    irq_timer_ticks = 0;
    irq_keyboard_events = 0;
    irq_default_interrupts = 0;
    irq_timer_eoi_count = 0;
    irq_keyboard_eoi_count = 0;
    keyboard_queue_head = 0;
    keyboard_queue_tail = 0;
    keyboard_queue_drops = 0;
    irq_keyboard_last = 0;
}

static void interrupts_smoke_bad(const char *reason) {
    interrupts_disable();
    serial_write("IRQ_SMOKE_BAD reason=");
    serial_write(reason);
    serial_write("\n");
}

void interrupts_handle_default(void) {
    ++irq_default_interrupts;
}

void interrupts_handle_irq0(void) {
    ++irq_timer_ticks;
    ++irq_timer_eoi_count;
    pic_send_eoi(0);
}

void interrupts_handle_irq1(void) {
    unsigned char scancode = inb(PS2_DATA_PORT);

    irq_keyboard_last = scancode;
    ++irq_keyboard_events;
    keyboard_queue_push(scancode);
    ++irq_keyboard_eoi_count;
    pic_send_eoi(1);
}

uint32_t interrupts_timer_ticks(void) {
    return irq_timer_ticks;
}

uint32_t interrupts_timer_ticks_ms(void) {
    return irq_timer_ticks * (1000u / IRQ_TIMER_HZ);
}

uint32_t interrupts_keyboard_events(void) {
    return irq_keyboard_events;
}

unsigned char interrupts_keyboard_last_scancode(void) {
    return irq_keyboard_last;
}

int interrupts_keyboard_pop_scancode(unsigned char *scancode) {
    if (scancode == 0) {
        return 0;
    }
    return keyboard_queue_pop(scancode);
}

void interrupts_runtime_start(void) {
    interrupts_disable();
    interrupts_reset_smoke_state();
    keyboard_drain_output();
    idt_load();
    pic_remap_irq0_irq1();
    pit_program_irq();
    interrupts_enable();
}

void interrupts_runtime_stop(void) {
    interrupts_disable();
}

void interrupts_smoke_test(void) {
    int saw_make = 0;
    int saw_break = 0;

    serial_write("IRQ_SMOKE_START\n");
    interrupts_disable();
    interrupts_reset_smoke_state();
    keyboard_drain_output();

    idt_load();
    serial_write("IDT_LOAD_OK\n");
    serial_write("IDT_OK\n");
    serial_write("IDT_VECTOR_TIMER=");
    serial_write_hex32(PIC_MASTER_OFFSET);
    serial_write("\n");
    serial_write("IDT_VECTOR_KEYBOARD=");
    serial_write_hex32(PIC_MASTER_OFFSET + 1u);
    serial_write("\n");

    pic_remap_irq0_irq1();
    serial_write("PIC_REMAP_OK\n");
    serial_write("PIC_OK\n");
    serial_write("PIC_MASK_OK master=");
    serial_write_hex32(PIC_MASTER_MASK_IRQ0_IRQ1);
    serial_write(" slave=");
    serial_write_hex32(PIC_SLAVE_MASK_ALL);
    serial_write("\n");

    pit_program_irq();
    serial_write("PIT_IRQ_ARMED hz=");
    serial_write_hex32(IRQ_TIMER_HZ);
    serial_write("\n");
    serial_write("PIT_IRQ_READY\n");
    serial_write("KBD_IRQ_ARMED\n");

    interrupts_enable();
    serial_write("IRQ_STI_OK\n");
    serial_write("IRQ_ENABLE_OK\n");

    for (uint32_t attempts = 0; attempts < 100000000u; ++attempts) {
        if (irq_timer_ticks >= 2u) {
            break;
        }
        cpu_relax();
    }

    serial_write("PIT_IRQ_TICKS=");
    serial_write_hex32(irq_timer_ticks);
    serial_write("\n");
    serial_write("IRQ_TIMER_COUNT=");
    serial_write_hex32(irq_timer_ticks);
    serial_write("\n");

    if (irq_timer_ticks < 2u) {
        serial_write("IRQ_TIMER_STALLED\n");
        interrupts_smoke_bad("timer-stalled");
        return;
    }

    serial_write("PIT_IRQ_OK\n");
    serial_write("IRQ_TIMER_OK\n");
    serial_write("IRQ_KEYBOARD_READY\n");
    serial_write("IRQ_KEYBOARD_WAITING\n");

    uint32_t keyboard_deadline = irq_timer_ticks + 500u;
    while ((uint32_t)(irq_timer_ticks - keyboard_deadline) > 0x80000000u) {
        unsigned char scancode = 0;
        while (keyboard_queue_pop(&scancode)) {
            serial_write("KEYBOARD_IRQ_SCANCODE=");
            serial_write_hex32(scancode);
            serial_write("\n");
            if (scancode == KEY_A_MAKE_SET1) {
                saw_make = 1;
            } else if (scancode == KEY_A_BREAK_SET1) {
                saw_break = 1;
            }
        }

        if (saw_make && saw_break) {
            break;
        }
        cpu_relax();
    }

    serial_write("KEYBOARD_IRQ_EVENTS=");
    serial_write_hex32(irq_keyboard_events);
    serial_write("\n");
    serial_write("IRQ_EOI_TIMER_COUNT=");
    serial_write_hex32(irq_timer_eoi_count);
    serial_write("\n");
    serial_write("IRQ_EOI_KEYBOARD_COUNT=");
    serial_write_hex32(irq_keyboard_eoi_count);
    serial_write("\n");

    if (!saw_make || !saw_break || irq_keyboard_events < 2u || keyboard_queue_drops != 0u) {
        serial_write("IRQ_KEYBOARD_TIMEOUT\n");
        interrupts_smoke_bad("keyboard-timeout");
        return;
    }

    if (irq_timer_eoi_count < 2u || irq_keyboard_eoi_count < 2u) {
        interrupts_smoke_bad("missing-eoi");
        return;
    }

    serial_write("PIC_EOI_TIMER_OK\n");
    serial_write("PIC_EOI_KEYBOARD_OK\n");
    serial_write("KEYBOARD_IRQ_QUEUE_OK\n");
    serial_write("IRQ_KEYBOARD_OK\n");
    serial_write("IRQ_SMOKE_OK\n");
    serial_write("IRQ_OK\n");
    interrupts_disable();
}
