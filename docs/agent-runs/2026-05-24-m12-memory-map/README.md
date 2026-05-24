# M12 First Slice Audit: Multiboot Memory Map Gate

## Role and scope
Hermes sidecar coordinator audited the next milestone after the verified M11b baseline. Codex then integrated the first M12 slice as a dedicated evaluator-gated memory-map smoke.

## Baseline evidence inspected
- `architecture.md` says current milestone is M11b and `irq-doom` is verified.
- `AGENTS.md` lists `irq-doom` among current passing gates.
- `progress.md` records `./evaluate.sh irq-doom`, `./evaluate.sh irq`, `bash -n evaluate.sh tests/*.sh`, `./evaluate.sh all`, and `git diff --check` as verified at M11b.
- `evaluate.sh` contained an `irq-doom` target but `all` did not include it at audit time; Codex corrected this after `memory-map` passed, so `all` now includes both `memory-map` and `irq-doom`.

## M12-M14 execution brief
### M12: OS-depth work, evaluator-first
Recommended order:
1. **M12a memory-map gate**: parse Multiboot v1 memory info and emit serial-verifiable memory map facts. This is the first small architectural slice.
2. **M12b allocator-from-memory-map gate**: initialize the existing bump allocator from a safe available region instead of only the fixed 256-byte smoke heap.
3. **M12c embedded file/config layer gate**: add a tiny read-only or test-double file/config API for Doom-facing config/save tests without pretending there is a persistent filesystem.
4. **M12d paging gate only if safe**: identity-map a bounded range in a dedicated kernel build and prove boot + serial markers. Keep separate from Doom and `all` until stable.

### M13: real agent-run evidence
- Record actual worker lanes, handoff files, commands run, logs produced, and metrics only where available.
- Use explicit unavailable markers when data is absent, e.g. `metrics_unavailable: tmux hook not running`.
- Do not infer or fabricate swarm size, model counts, autonomy duration, or parallelism.

### M14: public demo package
- One-command reproducible demo only after verified command and artifacts exist.
- Public claims must be conservative: toy OS/demo harness, QEMU/Freedoom, evaluator-backed gates.
- Package generated logs/reports/screenshots; no commercial WADs; no Google-demo parity claim without evaluator evidence.

## Implemented first evaluator-gated M12 slice
### Proposed target
`./evaluate.sh memory-map`

### Goal
A dedicated QEMU gate proves the kernel can read Multiboot v1 memory flags and memory map entries supplied by QEMU `-kernel`, emit deterministic serial facts, and keep every existing gate green.

## Codex implementation result

Changed implementation surface:

- `kernel/multiboot.h`
- `kernel/memory_map.c`
- `kernel/memory_map.h`
- `kernel/kernel.c`
- `linker.ld`
- `drivers/display.c`
- `tests/memory_map_test.sh`
- `evaluate.sh`
- `Makefile`

Focused evidence:

- `./evaluate.sh memory-map` -> `MEMORY_MAP_OK`
- `artifacts/logs/memory-map.log` shows `MEMORY_MAP_SOURCE=MULTIBOOT`
- Observed entry count: `MEMORY_MAP_ENTRY_COUNT=0x00000007`
- Observed available count: `MEMORY_MAP_AVAILABLE_COUNT=0x00000002`
- Observed usable total: `MEMORY_MAP_USABLE_TOTAL=0x0000000007F7FC00`
- Kernel range check: `MEMORY_MAP_KERNEL_RESERVED_OK`

Regression evidence:

- `bash -n evaluate.sh tests/*.sh` passed
- `./evaluate.sh irq-doom` -> `IRQ_DOOM_OK`
- `./evaluate.sh irq` -> `IRQ_OK`
- `./evaluate.sh all > artifacts/logs/all.log 2>&1` -> `ALL_PASS`
- `git diff --check` passed
- tracked-file commercial WAD search returned no matches

### Why memory-map first
- `kernel/entry.S` already sets Multiboot flags `0x00000003` requesting alignment and memory info.
- `kernel/kernel.c` already receives and logs `multiboot_info_addr` but does not parse it.
- Runtime allocation currently uses a fixed 256-byte smoke heap in `runtime/malloc.c`; a memory map is the natural safe prerequisite before allocator growth, paging, or file/save layers.
- This can be isolated behind a compile define such as `MEMORY_MAP_SMOKE`, avoiding broad rewrites.

## Proposed serial markers
Required success markers:
```text
MEMORY_MAP_SMOKE_START
MEMORY_MAP_INFO_ADDR=0x........
MEMORY_MAP_FLAGS=0x........
MEMORY_MAP_MEM_LOWER_KB=0x........
MEMORY_MAP_MEM_UPPER_KB=0x........
MEMORY_MAP_MMAP_ADDR=0x........
MEMORY_MAP_MMAP_LENGTH=0x........
MEMORY_MAP_ENTRY index=0x........ base=0x........ length=0x........ type=0x........
MEMORY_MAP_USABLE_TOTAL=0x................
MEMORY_MAP_ENTRY_COUNT=0x........
MEMORY_MAP_AVAILABLE_COUNT=0x........
MEMORY_MAP_OK
```

Failure markers:
```text
MEMORY_MAP_BAD_MAGIC
MEMORY_MAP_FLAGS_BAD
MEMORY_MAP_MMAP_MISSING
MEMORY_MAP_ENTRY_BAD
MEMORY_MAP_NO_AVAILABLE_REGION
KERNEL_ABORT
KERNEL_ASSERT_FAIL
BOOT_BAD_MAGIC
Triple fault
qemu: fatal
CPU Reset
check_exception
```

## Exact files likely touched
Code/build/evaluator:
- `kernel/multiboot.h` (new, preferred)
- `kernel/memory_map.c` (new)
- `kernel/memory_map.h` (new)
- `kernel/kernel.c`
- `evaluate.sh`
- `tests/memory_map_test.sh` (new)
- `Makefile` (optional target/help entry)
- `contracts/memory.md` or new `contracts/memory-map.md` if ownership needs separation

Docs after verification:
- `architecture.md`
- `progress.md`
- `README.md`
- `AGENTS.md` if the gate becomes part of the preserved gate list

## Handoff files in this package
- `handoffs/root-orchestrator.md`
- `handoffs/evaluator-agent.md`
- `handoffs/critic-agent.md`
- `handoffs/boot-memory-agent.md`
- `handoffs/kernel-memory-agent.md`
- `handoffs/doc-agent.md`

## Verification plan
Minimum before marking M12a complete:
```bash
./evaluate.sh memory-map
./evaluate.sh all
bash -n evaluate.sh tests/*.sh
git diff --check
```

Targeted regressions if full `all` is temporarily too slow must include at least:
```bash
./evaluate.sh boot
./evaluate.sh runtime
./evaluate.sh irq
./evaluate.sh irq-doom
./evaluate.sh playable
./evaluate.sh hardening
./evaluate.sh assert-panic
```

Closeout status: focused gate and full regression have passed; final broad verification is recorded in `progress.md` and `.omx/changelog.md`.

## Claims allowed
- “M12a parses and serial-verifies the Multiboot memory map in a dedicated QEMU gate.”
- “This is groundwork for safer allocator/paging/file-layer work.”

## Claims forbidden
- “The OS has virtual memory/paging.”
- “The OS has a production memory manager.”
- “The OS has a filesystem or persistent saves.”
- “This reaches Google-demo parity.”
- “M13 swarm evidence exists” unless actual logs/metrics are recorded.
