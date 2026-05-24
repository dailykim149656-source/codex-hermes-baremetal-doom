# evaluator_agent Handoff - M11

## Scope

Add a deterministic `./evaluate.sh irq` gate for IDT/PIC/PIT/keyboard IRQ smoke.

## Test flow

1. Build `build/kernel_irq_smoke.elf` with `-DIRQ_SMOKE`.
2. Boot QEMU with serial output in `artifacts/logs/irq.log` and a Unix monitor socket.
3. Wait for `IDT_OK`, `PIC_OK`, `IRQ_TIMER_OK`, and `IRQ_KEYBOARD_WAITING`.
4. Connect to the QEMU monitor and send `sendkey a 80`.
5. Wait for `IRQ_KEYBOARD_OK`, `IRQ_SMOKE_OK`, and `IRQ_OK`.
6. Parse the log for required vectors, masks, make/break scancodes, and EOI counts.

## Files changed

- `tests/irq_test.sh`
- `evaluate.sh`
- `Makefile`

## Failure handling

The gate fails early on `BOOT_BAD_MAGIC`, `IRQ_SMOKE_BAD`, kernel abort/status markers, or QEMU fatal/triple-fault strings.

## Evidence

Passing stdout marker: `IRQ_OK`.
