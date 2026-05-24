# timer-irq-agent Handoff

Task: prove that Doom timer APIs can read the PIT IRQ0-backed counter in a dedicated build.

Files inspected:

- `drivers/timer.c`
- `kernel/interrupts.c`
- `ports/doomgeneric/doom_os_glue.c`
- `ports/doomgeneric/doom_kernel_demo.c`
- `contracts/timer.md`

Implemented path:

- `DOOM_PORT_KERNEL_IRQ_RUNTIME` makes `doom_os_get_ticks_ms()` return `interrupts_timer_ticks_ms()`.
- `doom_os_sleep_ms()` waits on the IRQ tick counter in the same compile-time path.
- `DOOM_KERNEL_IRQ_SMOKE` emits `DOOM_IRQ_TIMER_READY` and `DOOM_IRQ_TIMER_TICKS=...`.

Verification expected:

- `DOOM_IRQ_TIMER_TICKS` is at least `0x00000002`.
- `./evaluate.sh timer` remains covered by `./evaluate.sh all` for the polling timer contract.

Risk:

The normal polling timer and IRQ timer both program PIT channel 0. Keep the IRQ timer isolated to the dedicated build until a broader migration is planned.
