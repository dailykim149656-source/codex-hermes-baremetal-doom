# M12b Memory-map-backed Heap Smoke

Date: 2026-05-24

## Scope

M12b advances the M12 OS-depth roadmap one narrow step beyond read-only memory-map inspection. The gate selects a bounded heap region from QEMU's Multiboot usable memory map after the loaded kernel image, initializes the existing bump allocator there, writes through allocated blocks, and proves OOM behavior.

This is deliberately not a production memory manager, paging layer, free-list allocator, filesystem, or save/config implementation.

## Execution

Root executor: Codex goal executor.

Child-agent note: Codex native subagent spawn was unavailable because the active thread had reached its subagent limit, so this slice was completed directly and documented without inventing worker evidence.

## Changed Surface

- `kernel/memory_map.c`
- `kernel/memory_map.h`
- `kernel/memory_heap.c`
- `kernel/memory_heap.h`
- `kernel/kernel.c`
- `tests/memory_heap_test.sh`
- `evaluate.sh`
- `Makefile`
- M12 status/docs/handoff files

## Evidence

Focused gate:

```bash
./evaluate.sh memory-heap
```

Observed log:

```text
MEMORY_HEAP_SMOKE_START
MEMORY_HEAP_SOURCE=MULTIBOOT
MEMORY_HEAP_KERNEL_END=0x0010710C
MEMORY_HEAP_BASE=0x00108000
MEMORY_HEAP_SIZE=0x00010000
MEMORY_HEAP_ALIGNED_OK
MEMORY_HEAP_ALLOC_A=0x00108000
MEMORY_HEAP_ALLOC_B=0x00109000
MEMORY_HEAP_ALLOC_C=0x0010B000
MEMORY_HEAP_OOM_OK
MEMORY_HEAP_OK
```

Artifact:

- `artifacts/logs/memory-heap.log`

## Claim Boundary

Allowed claim: M12b proves a dedicated Multiboot-memory-map-backed initialization path for the existing bump allocator.

Disallowed claims:

- Paging is enabled.
- A production physical memory manager exists.
- `kfree` reuses memory.
- Doom's default runtime path has migrated to this heap.
- Filesystem or save/config persistence exists.
