# timer_irq_agent Handoff - M11

## Scope

Verify that M11 proves timer interrupt delivery without changing the existing polling `timer_ticks_ms()` and `timer_sleep_ms()` contract.

## Implementation summary

- PIT channel 0 is programmed in the IRQ smoke path at `IRQ_TIMER_HZ=100`.
- IRQ0 handler increments a dedicated volatile counter and sends master PIC EOI.
- The smoke loop requires at least two PIT IRQ ticks before it prints `PIT_IRQ_OK` and opens the keyboard-ready window.

## Evidence markers

- `PIT_IRQ_ARMED hz=0x00000064`
- `PIT_IRQ_TICKS=0x00000002` or greater
- `IRQ_EOI_TIMER_COUNT=0x00000002` or greater
- `PIC_EOI_TIMER_OK`

## Boundary

The regular PIT polling gate remains `./evaluate.sh timer`. M11 does not migrate Doom timing to the IRQ counter.
