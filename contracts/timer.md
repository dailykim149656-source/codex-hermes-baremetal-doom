# Timer Contract

Owner: `timer_agent`

## Scope

Timer tick, millisecond API, and Doom sleep/tick glue.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh timer
./evaluate.sh irq
./evaluate.sh irq-doom
```

## PASS criteria

- Tick count increases
- Sleep tolerance is within agreed range
- `DG_GetTicksMs` and `DG_SleepMs` contract can be satisfied
- M11 IRQ smoke shows PIT IRQ0 tick progress through an interrupt-side counter with `IRQ_TIMER_OK`
- M11b `irq-doom` shows a dedicated Doom smoke path using the interrupt-side tick counter through `DG_GetTicksMs` and `DG_SleepMs`

## IRQ extension

For M11, the timer owner exposes a PIT IRQ0 smoke surface that proves IDT/PIC setup can deliver timer interrupts and advance a dedicated IRQ tick counter. For M11b, the Doom port can be compiled with `DOOM_PORT_KERNEL_IRQ_RUNTIME` so the dedicated smoke path reads that counter through the Doom timer API.

This does not by itself prove the broader playable/live-display loops are interrupt-driven.

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
