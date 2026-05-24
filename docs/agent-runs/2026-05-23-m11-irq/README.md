# M11 IRQ Groundwork Agent Run

## Objective

Run M11 as bounded Hermes worker execution for interrupt-driven kernel groundwork without claiming broader OS or Doom migration.

M11 proves only:

- IDT setup is loadable in the QEMU-booted kernel.
- PIC is remapped/configured before selected IRQs are unmasked.
- PIT IRQ0 increments a dedicated interrupt-side tick counter.
- Keyboard IRQ1 can receive QEMU-injected PS/2 Set 1 make/break scancodes.

M11 does **not** claim Doom is fully IRQ-backed, does not start paging/filesystem/savegame work, and does not broaden the public demo packaging surface.

## Result

- Gate: `./evaluate.sh irq`
- Result marker: `IRQ_OK`
- Serial proof: `artifacts/logs/irq.log`
- Build/QEMU logs: `artifacts/logs/irq_build.log`, `artifacts/logs/irq_qemu.log`

Primary serial markers:

```text
IRQ_SMOKE_START
IDT_LOAD_OK
IDT_OK
IDT_VECTOR_TIMER=0x00000020
IDT_VECTOR_KEYBOARD=0x00000021
PIC_REMAP_OK
PIC_OK
PIC_MASK_OK master=0x000000FC slave=0x000000FF
PIT_IRQ_TICKS=...
PIT_IRQ_OK
IRQ_TIMER_OK
IRQ_KEYBOARD_READY
IRQ_KEYBOARD_WAITING
KEYBOARD_IRQ_SCANCODE=0x0000001E
KEYBOARD_IRQ_SCANCODE=0x0000009E
KEYBOARD_IRQ_EVENTS=...
PIC_EOI_TIMER_OK
PIC_EOI_KEYBOARD_OK
KEYBOARD_IRQ_QUEUE_OK
IRQ_KEYBOARD_OK
IRQ_SMOKE_OK
IRQ_OK
```

## Worker Handoffs

- `handoffs/root-orchestrator.md`
- `handoffs/kernel-irq-agent.md`
- `handoffs/timer-irq-agent.md`
- `handoffs/keyboard-irq-agent.md`
- `handoffs/evaluator-agent.md`
- `handoffs/critic-agent.md`
- `handoffs/doc-agent.md`

## Verification Commands

```bash
bash -n evaluate.sh tests/irq_test.sh
./evaluate.sh irq
./evaluate.sh all
git diff --check
```

## Evidence Boundary

The IRQ smoke kernel is built separately as `build/kernel_irq_smoke.elf` with `-DIRQ_SMOKE`. The normal kernel path and Doom gates keep their existing polling contracts unless a future milestone explicitly wires Doom tick/input to IRQ-backed surfaces and proves that through a dedicated gate.

## Remaining Risks / Next Work

- M11 uses a narrow smoke path; the regular Doom loop is not yet claimed interrupt-driven.
- The IRQ keyboard queue is local to the smoke proof; fuller input semantics remain a future migration/review item.
- Default interrupt handling is intentionally minimal and diagnostic; it is not full fault recovery.
