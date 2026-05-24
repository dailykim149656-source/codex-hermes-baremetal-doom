# Memory Agent Handoff

## Implementation Notes

- `memory_map_find_kernel_heap_region()` scans Multiboot mmap entries and selects the first type-1 region that can contain the requested heap after `__kernel_end`.
- The selected heap base is aligned to 4KiB.
- The smoke requests a bounded 64 KiB heap.
- `memory_heap_smoke_test()` calls `memory_init()` with that region and uses the existing bump allocator.
- The smoke writes through three allocations and verifies a later oversized allocation returns null.

## Boundaries

- `runtime/malloc.c` remains a simple bump allocator.
- `kfree()` remains a no-op.
- The normal runtime smoke still uses its fixed 256-byte smoke heap.
- No paging or physical frame allocator was added.

## Risk Notes

- The helper intentionally caps the selected heap to the requested size instead of exposing the whole available region.
- 64-bit mmap entries are parsed, but the selected heap must fit under the 32-bit kernel address space.
- Fallback to `mem_upper` exists only for boot environments without Multiboot mmap data; the current QEMU gate requires `MEMORY_HEAP_SOURCE=MULTIBOOT`.
