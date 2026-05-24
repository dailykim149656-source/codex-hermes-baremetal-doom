# critic-agent Handoff

Task: keep M11b honest about scope and claims.

Findings:

- M11 was only sidecar interrupt delivery; claiming Doom was IRQ-backed before M11b would be misleading.
- M11b should not replace `interactive-input`, `playable`, or `live-display` in this pass.
- PIT and keyboard hardware sources cannot be safely read by both polling and IRQ paths in the same loop without a clear owner.
- Extended arrow keys are the right smoke input because they prove raw `0xE0` prefix preservation through the IRQ queue.

Acceptance criteria:

- Dedicated gate exists and passes.
- Existing `irq` gate still passes.
- Documentation says `irq-doom` proves only a dedicated Doom smoke path.
- No commercial WAD assets are added.

Residual risk:

The next broader migration needs a stronger queue contract, overflow handling, and regression coverage for sustained playable input.
