# critic_agent Handoff - M11

## Review focus

- Avoid scope creep into filesystem, paging, savegame, or public demo packaging.
- Avoid replacing proven M10 polling paths during the first IRQ smoke.
- Avoid serial writes inside IRQ handlers.
- Prove EOI behavior with more than one PIT tick and make/break keyboard events.

## Findings addressed

- The final design uses a sidecar `IRQ_SMOKE` kernel rather than changing the normal Doom path.
- IRQ handlers only update counters/queue and send EOIs.
- The evaluator waits for serial readiness before QEMU monitor key injection.
- `./evaluate.sh irq` parses PIT tick count, keyboard event count, and both timer/keyboard EOI counts.

## Remaining concerns

- Default interrupt stubs are diagnostic/minimal, not production-grade exception handling.
- The Doom loop is still polling-backed; future IRQ migration must keep M10 event ordering semantics or replace them with stricter verified semantics.
