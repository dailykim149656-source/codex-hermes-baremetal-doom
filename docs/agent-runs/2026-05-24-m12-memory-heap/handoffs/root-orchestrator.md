# Root Orchestrator Handoff

## Decision

Proceed with M12b as a small evaluator-first slice: select a heap region from the Multiboot memory map and prove the existing bump allocator can run there in a sidecar kernel.

## Why This Slice

M12a already proved that the kernel can parse QEMU's Multiboot memory map. The next safest OS-depth step is to consume that fact for a bounded heap smoke without touching paging, Doom's broad runtime path, or filesystem behavior.

## Completion Evidence

- Gate: `./evaluate.sh memory-heap`
- Marker: `MEMORY_HEAP_OK`
- Log: `artifacts/logs/memory-heap.log`

## Next Recommended Slice

Continue M12 with either:

- M12c embedded file/config test-double, read-only first, with a dedicated gate.
- M12d paging only if it stays isolated behind a sidecar gate and does not destabilize Doom/playable paths.
