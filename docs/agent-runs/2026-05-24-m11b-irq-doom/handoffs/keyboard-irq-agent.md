# keyboard-irq-agent Handoff

Task: feed Doom key events from keyboard IRQ1 queue input without changing the default polling path.

Files inspected:

- `kernel/interrupts.c`
- `kernel/interrupts.h`
- `drivers/keyboard.c`
- `ports/doomgeneric/doom_os_glue.c`
- `tests/interactive_input_test.sh`

Implemented path:

- IRQ1 reads port `0x60`, stores raw bytes in the IRQ queue, and sends EOI.
- `interrupts_keyboard_pop_scancode()` exposes queue consumption.
- `DOOM_PORT_KERNEL_IRQ_RUNTIME` makes `DG_GetKey` consume the IRQ queue.
- Existing Doom Set 1 translation handles `0xE0` extended arrows, make, and break bytes.

Verification expected:

- QEMU monitor sends `sendkey up 80`.
- Serial log contains two `DOOM_IRQ_KEY_EVENT_FULL` events:
  - pressed `1`, key `0xAD`, scancode `0x48`, extended `1`
  - pressed `0`, key `0xAD`, scancode `0x48`, extended `1`

Risk:

Do not translate scancodes inside the IRQ handler; keep translation in Doom glue so the handler remains small.
