# M12a Kernel-Memory Agent Handoff

## Mission
Implement the smallest read-only memory-map smoke and prepare for future allocator work without changing the existing runtime allocator yet.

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


## Completed changes
- Added `kernel/memory_map.h/.c` with:
  ```c
  void memory_map_smoke_test(unsigned int multiboot_info_addr);
  ```
- Emits the M12a markers and returns cleanly after `MEMORY_MAP_OK`.
- Keeps allocation logic in `runtime/malloc.c` unchanged for M12a.
- Parser outputs:
  - flags
  - lower/upper KB
  - mmap addr/length
  - every bounded entry with low32 base/length and type
  - total entry count
  - available count
  - 64-bit usable byte total
- Added a local `serial_write_hex64()` helper isolated to `kernel/memory_map.c`.

## Risks
- Summing bytes can overflow 32-bit; either track low32 with clear marker name or add hex64 serial output.
- Using memory map data to initialize the heap in this first slice would make failures harder to isolate.
- Doom and WAD paths are large and should not be linked into this smoke.

## Verification evidence expected
- `./evaluate.sh memory-map` returns `MEMORY_MAP_OK`.
- `./evaluate.sh runtime` still returns `RUNTIME_OK`.
- `./evaluate.sh all` remains green before completion claim.

## Non-goals
- No allocator-from-memory-map yet.
- No free-list allocator.
- No paging.
- No filesystem/save/config work.

## Claims allowed
- Memory map is parsed and logged.

## Claims forbidden
- Allocator uses real memory map, unless implemented in a later separately gated slice.
