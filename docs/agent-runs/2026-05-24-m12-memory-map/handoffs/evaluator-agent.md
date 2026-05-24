# M12a Evaluator Agent Handoff

## Mission
Design and implement the `./evaluate.sh memory-map` gate as the completion proof for the first M12 OS-depth slice.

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
- Created `tests/memory_map_test.sh` using the QEMU serial-file pattern.
- Added `run_memory_map()` to `evaluate.sh` and a `memory-map)` case.
- Updated usage string and Makefile `.PHONY`, help, and target.
- Dedicated build style:
  - `make clean > artifacts/logs/memory-map_build.log 2>&1`
  - compile/link a small direct smoke with `-DMEMORY_MAP_SMOKE`.
  - boot `build/kernel_memory_map.elf`.
- QEMU command should be headless and serial-first:
  ```bash
  qemu-system-x86_64     -kernel "$KERNEL_ELF"     -serial "file:$LOG_FILE"     -display none     -no-reboot     -no-shutdown     > "$QEMU_LOG" 2>&1 &
  ```
- Use cleanup trap to kill QEMU.

## Required evaluator markers
Required exact lines or regexes:
```text
KERNEL_START
BOOT_OK
MEMORY_MAP_SMOKE_START
MEMORY_MAP_INFO_ADDR=0x[0-9A-F]+
MEMORY_MAP_FLAGS=0x[0-9A-F]+
MEMORY_MAP_MEM_LOWER_KB=0x[0-9A-F]+
MEMORY_MAP_MEM_UPPER_KB=0x[0-9A-F]+
MEMORY_MAP_MMAP_ADDR=0x[0-9A-F]+
MEMORY_MAP_MMAP_LENGTH=0x[0-9A-F]+
MEMORY_MAP_ENTRY index=0x[0-9A-F]+ base=0x[0-9A-F]+ length=0x[0-9A-F]+ type=0x[0-9A-F]+
MEMORY_MAP_ENTRY_COUNT=0x[0-9A-F]+
MEMORY_MAP_AVAILABLE_COUNT=0x[0-9A-F]+
MEMORY_MAP_OK
```

Minimum numeric checks:
- `MEMORY_MAP_ENTRY_COUNT > 0`
- `MEMORY_MAP_AVAILABLE_COUNT > 0`
- `MEMORY_MAP_MMAP_LENGTH > 0`
- At least one entry line has `type=0x00000001`.

Failure markers to reject:
```text
MEMORY_MAP_BAD|KERNEL_ABORT|KERNEL_ASSERT_FAIL|KERNEL_EXIT_STATUS|BOOT_BAD_MAGIC|Triple fault|triple fault|qemu: fatal|CPU Reset|check_exception
```

## Risks
- Flaky parsing if QEMU variant omits mmap fields; evaluator should fail loudly with `MEMORY_MAP_MMAP_MISSING` rather than silently pass.
- Timeouts should be bounded but generous enough for WSL/QEMU startup, e.g. 120-200 attempts × 0.05s.
- Do not reuse `./evaluate.sh runtime` as the proof; M12a needs a distinct architectural boundary gate.

## Verification evidence expected
- `artifacts/logs/memory-map.log`
- `artifacts/logs/memory-map_qemu.log`
- `artifacts/logs/memory-map_build.log`
- `./evaluate.sh memory-map -> MEMORY_MAP_OK`
- `bash -n evaluate.sh tests/*.sh`
- `./evaluate.sh all -> ALL_PASS` before final M12a completion claim.

Observed focused evidence:

- `./evaluate.sh memory-map` -> `MEMORY_MAP_OK`
- `MEMORY_MAP_SOURCE=MULTIBOOT`
- `MEMORY_MAP_ENTRY_COUNT=0x00000007`
- `MEMORY_MAP_AVAILABLE_COUNT=0x00000002`

## Non-goals
- No monitor/key injection needed.
- No Doom/Freedoom boot needed.
- No filesystem/save/paging/public package work.

## Claims allowed
- Evaluator proves Multiboot memory-map parsing under QEMU.

## Claims forbidden
- Evaluator proves a production memory manager, paging, persistence, or public demo.
