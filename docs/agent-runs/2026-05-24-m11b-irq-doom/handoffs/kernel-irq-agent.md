# kernel-irq-agent Handoff

Task: expose the existing IRQ sidecar implementation as a small runtime surface for the Doom smoke.

Files inspected:

- `kernel/interrupts.c`
- `kernel/interrupts.h`
- `kernel/interrupts.S`
- `kernel/kernel.c`

Implemented surface:

- `interrupts_runtime_start()`
- `interrupts_runtime_stop()`
- `interrupts_timer_ticks_ms()`
- `interrupts_keyboard_pop_scancode()`

Constraints:

- IRQ handlers remain serial-free.
- IRQ1 continues to queue raw Set 1 bytes, including `0xE0` prefixes.
- The existing `interrupts_smoke_test()` and `./evaluate.sh irq` remain intact.

Verification expected:

- M11 sidecar: `IRQ_OK`
- M11b Doom bridge: `IRQ_DOOM_OK`

Risk:

The queue overflow policy remains smoke-oriented. Do not make this the default input path without a broader input contract update.
