# M12a Boot-Memory Agent Handoff

## Mission
Define Multiboot v1 structures and boot-time memory-info parsing boundaries for a dedicated memory-map smoke.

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
- Added `kernel/multiboot.h` containing the fields M12a and display need:
  - Multiboot info `flags`, `mem_lower`, `mem_upper`, `mmap_length`, `mmap_addr`.
  - Multiboot mmap entry layout with packed fields and 64-bit base/length storage or low/high 32-bit pairs.
  - Flag constants for memory and mmap availability.
- Kept `kernel/entry.S` flags unchanged; it already requests memory info.
- Did not change the boot ABI: `_start` still passes `%eax` magic and `%ebx` info pointer into `kernel_main`.
- Added robust validation before traversal.

## Risks
- Incorrect struct packing will parse garbage and may still emit plausible-looking numbers. Use `__attribute__((packed))` and constants.
- Multiboot mmap entry `size` excludes the `size` field itself; traversal must advance by `size + 4`.
- Physical/virtual identity assumptions are currently toy-kernel-specific; document this limitation.

## Verification evidence expected
- Serial logs include `MULTIBOOT_MAGIC=0x2BADB002`, `MULTIBOOT_INFO=...`, and M12 memory-map markers.
- Parser rejects missing flags with explicit `MEMORY_MAP_*_BAD` markers.
- `./evaluate.sh boot` remains `BOOT_OK`.

## Non-goals
- No bootloader migration to GRUB/Limine in M12a.
- No framebuffer revisit.
- No paging or relocation changes.

## Claims allowed
- Boot path exposes Multiboot memory information to a smoke parser.

## Claims forbidden
- Full boot protocol abstraction, Limine support, or production memory discovery.
