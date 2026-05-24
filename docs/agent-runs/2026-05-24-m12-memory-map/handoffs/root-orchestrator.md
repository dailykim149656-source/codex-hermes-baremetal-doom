# M12a Root Orchestrator Handoff

## Mission
Coordinate the first M12 slice: a small `./evaluate.sh memory-map` gate that parses and proves Multiboot v1 memory map data. Keep Codex bounded and evaluator-first.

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
- Added a dedicated memory-map smoke path behind `MEMORY_MAP_SMOKE`, so normal boot/runtime/Doom paths remain unchanged.
- Introduced `kernel/multiboot.h` for shared Multiboot v1 structs.
- Added a parser that validates:
  - Multiboot magic is `0x2BADB002`.
  - memory flags are present.
  - `mem_lower`/`mem_upper` are readable.
  - mmap address/length are present and traversable by entry `size`.
  - at least one available region (`type == 1`) exists.
- Emits serial markers listed in `README.md` and terminates with `MEMORY_MAP_OK`.
- Added `tests/memory_map_test.sh`, `./evaluate.sh memory-map`, and `make memory-map`.
- Added both `memory-map` and the already verified `irq-doom` to `./evaluate.sh all` after the focused memory-map gate passed, so `all` matches the preserved-gate list more closely.

## Risks
- Multiboot structures contain physical addresses; blindly dereferencing above the identity-mapped/load-safe range could be unsafe. In this QEMU `-kernel` toy setup, keep parsing read-only and bounded by `mmap_length`.
- Entry traversal must use `entry_size + sizeof(size)` and reject zero/invalid sizes to avoid infinite loops.
- 64-bit base/length fields should be logged conservatively; current `serial_write_hex32` only emits low 32 bits unless a hex64 helper is added.
- Overclaim risk: memory-map parsing is not allocator ownership, paging, or production memory management.

## Verification evidence expected
- `./evaluate.sh memory-map` returns `MEMORY_MAP_OK`.
- `artifacts/logs/memory-map.log` contains required markers and at least one `MEMORY_MAP_ENTRY ... type=0x00000001`.
- No failure markers in serial or QEMU logs.
- `./evaluate.sh all` remains green after changes, or targeted regressions are documented until full `all` is run.

## Non-goals
- No paging in M12a.
- No free-list allocator or kmalloc migration in M12a.
- No filesystem, save/config layer, sound, networking, packaging, or public-demo changes.
- No fake M13 agent metrics.

## Claims allowed
- Dedicated QEMU gate parses Multiboot memory map and logs available memory facts.

## Claims forbidden
- Production memory manager, virtual memory, filesystem, persistence, Google-demo parity, or swarm evidence.
