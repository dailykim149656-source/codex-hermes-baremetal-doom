# evaluator-agent Handoff

Task: add a deterministic `irq-doom` evaluator.

Files inspected:

- `evaluate.sh`
- `Makefile`
- `tests/irq_test.sh`
- `tests/doom_kernel_input_test.sh`
- `tests/interactive_input_test.sh`

Implemented gate:

- `tests/irq_doom_test.sh`
- `./evaluate.sh irq-doom`
- `make irq-doom`

Evaluator behavior:

- Builds `build/kernel_irq_doom.elf`.
- Links `kernel/interrupts.c` and `kernel/interrupts.S` with the upstream Doom/Freedoom kernel demo.
- Waits for `DOOM_IRQ_INPUT_READY`.
- Sends `sendkey up 80` through the QEMU monitor.
- Validates `DOOM_IRQ_TIMER_TICKS`, `DOOM_IRQ_INPUT_EVENTS`, `DOOM_IRQ_KEYBOARD_EVENTS`, `DOOM_IRQ_KEY_EVENT_FULL`, frame checksum, `DOOM_IRQ_OK`, and `DOOM_KERNEL_DEMO_OK`.

Verification expected:

- stdout: `IRQ_DOOM_OK`
- log: `artifacts/logs/irq-doom.log`

Risk:

Keep `irq-doom` explicit. `./evaluate.sh all` remains the broad regression proof for existing gates and is run separately.
