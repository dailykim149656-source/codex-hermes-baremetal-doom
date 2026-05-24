# kernel_irq_agent Handoff - M11

## Files inspected

- `kernel/entry.S`
- `kernel/kernel.c`
- `kernel/serial.c`, `kernel/serial.h`
- `drivers/timer.c`, `drivers/keyboard.c`
- `Makefile`, `evaluate.sh`

## Files changed

- `kernel/interrupts.c`: IDT descriptors, `lidt`, PIC remap/masks, PIT programming, IRQ counters, keyboard scancode queue, smoke proof.
- `kernel/interrupts.S`: i386 interrupt stubs for default, IRQ0, and IRQ1 with `pushal`/`popal` and `iret`.
- `kernel/interrupts.h`: smoke/test-facing declarations.
- `kernel/kernel.c`: `IRQ_SMOKE` branch that runs only `interrupts_smoke_test()`.

## Key decisions

- Keep IRQ handlers small: update counters/queue, send EOI, return.
- Emit serial markers from the smoke loop, not from interrupt context.
- Keep the normal kernel/Doom path unchanged until a future migration gate.

## Serial markers

- `IDT_LOAD_OK`, `IDT_VECTOR_TIMER=0x00000020`, `IDT_VECTOR_KEYBOARD=0x00000021`
- `PIC_REMAP_OK`, `PIC_MASK_OK master=0x000000FC slave=0x000000FF`
- `PIT_IRQ_TICKS=...`, `PIT_IRQ_OK`
- `KEYBOARD_IRQ_SCANCODE=0x0000001E`, `KEYBOARD_IRQ_SCANCODE=0x0000009E`
- `PIC_EOI_TIMER_OK`, `PIC_EOI_KEYBOARD_OK`, `IRQ_SMOKE_OK`

## Risks

Default interrupt handling is minimal. It is enough to avoid an uninitialized IDT entry during smoke, but it is not a full exception subsystem.
