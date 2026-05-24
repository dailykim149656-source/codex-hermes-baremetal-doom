# keyboard_irq_agent Handoff - M11

## Scope

Verify keyboard IRQ1 delivery in a sidecar smoke kernel while preserving the existing polling keyboard and Doom input paths.

## Implementation summary

- The smoke drains stale PS/2 output before enabling interrupts.
- QEMU monitor injects `sendkey a 80` only after `IRQ_KEYBOARD_READY`.
- IRQ1 reads port `0x60`, stores the scancode in a bounded smoke queue, increments the event counter, and sends master PIC EOI.
- The smoke requires both Set 1 make `0x1E` and break `0x9E`.

## Evidence markers

- `IRQ_KEYBOARD_READY`
- `KEYBOARD_IRQ_SCANCODE=0x0000001E`
- `KEYBOARD_IRQ_SCANCODE=0x0000009E`
- `KEYBOARD_IRQ_EVENTS=0x00000002` or greater
- `PIC_EOI_KEYBOARD_OK`
- `KEYBOARD_IRQ_QUEUE_OK`

## Boundary

M11 does not alter `keyboard_read_scancode()` or the Doom `DG_GetKey()` polling path. A later migration must prove IRQ-backed Doom input with its own gate.
