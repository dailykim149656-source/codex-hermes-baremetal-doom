# Memory Contract

Owner: `memory_agent`

## Scope

Freestanding memory utilities and minimal allocator path for Doom init.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh runtime
```

## PASS criteria

- Allocator smoke test passes
- String/memory runtime primitives pass tests
- Allocation failure paths log safely
- M5 uses a bump allocator; `kfree` is intentionally a no-op until a real heap/free-list milestone exists

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
