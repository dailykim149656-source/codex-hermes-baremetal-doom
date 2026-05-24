# Memory Contract

Owner: `memory_agent`

## Scope

Freestanding memory utilities, minimal allocator path for Doom init, boot memory-map inspection groundwork, and dedicated memory-map-backed heap smoke coverage.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh runtime
./evaluate.sh memory-map
./evaluate.sh memory-heap
```

## PASS criteria

- Allocator smoke test passes
- String/memory runtime primitives pass tests
- Allocation failure paths log safely
- M5 uses a bump allocator; `kfree` is intentionally a no-op until a real heap/free-list milestone exists
- M12a `memory-map` parses Multiboot memory information in a dedicated QEMU gate and emits serial-verifiable region facts
- M12b `memory-heap` selects a bounded heap region from the Multiboot usable map after the loaded kernel image, initializes the existing bump allocator there, verifies allocations/writes, and proves OOM handling
- M12b does not enable paging, add free/reuse behavior, expose a physical page allocator, or claim production physical memory management

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
