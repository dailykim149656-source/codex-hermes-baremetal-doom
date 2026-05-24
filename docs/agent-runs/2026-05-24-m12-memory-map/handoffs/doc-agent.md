# M12a Doc Agent Handoff

## Mission
Update docs only after `memory-map` passes. Keep claims conservative and evidence-backed.

## Files inspected
- `AGENTS.md`
- `architecture.md`
- `progress.md`
- `README.md`
- `evaluate.sh`
- `Makefile`
- `kernel/entry.S`
- `kernel/kernel.c`
- `kernel/serial.c` / `kernel/serial.h`
- `runtime/malloc.c`
- `runtime/runtime.h`
- `contracts/memory.md`
- `tests/boot_test.sh`
- `tests/runtime_test.sh`
- `tests/irq_doom_test.sh`


## Proposed changes
After implementation and verification:
- `progress.md`: add `Milestone 12a: Multiboot memory-map smoke gate` with commands run and markers observed.
- `architecture.md`: add one line under current/recent milestones explaining M12a as boot memory discovery groundwork.
- `README.md`: add `memory-map` to the gate table only after it exists and passes.
- `AGENTS.md`: add `./evaluate.sh memory-map` to preserved gates only after it is stable.
- `docs/agent-runs/2026-05-24-m12-memory-map/README.md`: update from proposal to completion record only with real evidence.

## Risks
- Premature docs can imply M12 is complete when only M12a is planned.
- “Memory map” can be misread as “memory manager”; phrase carefully.
- Do not add M13/M14 claims until real agent-run or demo evidence exists.

## Verification evidence expected
Docs should cite actual command results:
```text
./evaluate.sh memory-map -> MEMORY_MAP_OK
./evaluate.sh all -> ALL_PASS
```
Plus log paths:
- `artifacts/logs/memory-map.log`
- `artifacts/logs/memory-map_qemu.log`
- `artifacts/logs/memory-map_build.log`

## Non-goals
- No public release notes for M12a.
- No Google-demo parity language.
- No fabricated worker counts, metrics, or autonomy duration.

## Claims allowed
- “M12a adds a dedicated memory-map evaluator gate.”

## Claims forbidden
- “M12 is complete” until all chosen M12 slices are actually implemented and verified.
- “M13 evidence exists” without actual records.
- “M14 public demo is ready” without verified command/artifacts.
