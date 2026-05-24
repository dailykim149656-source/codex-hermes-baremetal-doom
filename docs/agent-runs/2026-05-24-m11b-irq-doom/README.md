# M11b IRQ-backed Doom Agent Run

Date: 2026-05-24

Run M11b as a bounded Hermes-style integration pass: connect the existing M11 IRQ groundwork to a dedicated Doom smoke path without claiming that the broader playable/live-display loops are fully IRQ-driven.

## Objective

- Add `./evaluate.sh irq-doom`.
- Reuse the M11 IDT/PIC/PIT/keyboard IRQ implementation.
- Prove a dedicated Doom smoke path where:
  - PIT IRQ0 advances the Doom timer API.
  - keyboard IRQ1 queues QEMU monitor input.
  - `DG_GetKey` consumes the IRQ-backed queue.
  - deterministic serial markers prove the path.

## Non-goals

- No filesystem, paging, savegame, networking, sound, process model, or public demo packaging.
- No commercial Doom WAD assets.
- No claim that the default playable or live-display loops are fully IRQ-backed.

## Result

- Added `tests/irq_doom_test.sh`, `./evaluate.sh irq-doom`, and `make irq-doom`.
- Added `DOOM_PORT_KERNEL_IRQ_RUNTIME` and `DOOM_KERNEL_IRQ_SMOKE` compile-time paths.
- Added reusable IRQ runtime APIs for start/stop, IRQ timer milliseconds, and keyboard queue pop.
- Verified the focused gates during implementation:
  - `./evaluate.sh irq-doom` -> `IRQ_DOOM_OK`
  - `./evaluate.sh irq` -> `IRQ_OK`

## Evidence

- `artifacts/logs/irq-doom.log`
- `artifacts/logs/irq-doom_build.log`
- `artifacts/logs/irq-doom_qemu.log`
- `artifacts/logs/irq.log`

## Handoffs

- `handoffs/root-orchestrator.md`
- `handoffs/kernel-irq-agent.md`
- `handoffs/timer-irq-agent.md`
- `handoffs/keyboard-irq-agent.md`
- `handoffs/doom-port-agent.md`
- `handoffs/evaluator-agent.md`
- `handoffs/critic-agent.md`
- `handoffs/doc-agent.md`
