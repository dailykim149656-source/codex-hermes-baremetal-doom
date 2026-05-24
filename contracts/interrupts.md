# Interrupts Contract

Owner: `kernel_irq_agent`

## Scope

IDT setup, PIC remap/masking, IRQ0 timer delivery, IRQ1 keyboard delivery, serial-log IRQ smoke proof, and the dedicated Doom IRQ smoke bridge.

## Allowed primary files

This contract owner may modify `kernel/interrupts.*`, the IRQ smoke branch in `kernel/kernel.c`, `tests/irq_test.sh`, `tests/irq_doom_test.sh`, and evaluator wiring. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh irq
./evaluate.sh irq-doom
```

## PASS criteria

- IDT is loaded and vectors `0x20` and `0x21` are installed for IRQ0 and IRQ1.
- PIC is remapped and masks all slave IRQs while unmasking only IRQ0/IRQ1 for the smoke.
- PIT IRQ0 increments a counter and sends EOIs.
- Keyboard IRQ1 receives QEMU-injected Set 1 `a` make/break scancodes and sends EOIs.
- IRQ handlers avoid serial writes; the smoke loop emits bounded markers after observing counters/queues.
- `irq-doom` proves a dedicated Doom smoke path can use IRQ timer ticks and IRQ queued keyboard scancodes without changing the regular playable/live-display gates.
- The regular polling timer, input, and Doom gates remain green until a later milestone explicitly migrates them more broadly.

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
