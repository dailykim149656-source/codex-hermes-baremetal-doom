# M12a Critic Agent Handoff

## Mission
Audit M12a for scope discipline, memory-map parser safety, evaluator strength, and preservation of M11b/all gates.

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


## Proposed/completed changes to review
- `kernel/multiboot.h`, `kernel/memory_map.c`, `kernel/memory_map.h` if added.
- `kernel/kernel.c` compile-define path for `MEMORY_MAP_SMOKE`.
- `tests/memory_map_test.sh`, `evaluate.sh`, optional `Makefile` changes.
- Documentation updates only after evidence exists.

## Risks
- Fabricating confidence from one log line: require parsed counts and at least one available region, not just `BOOT_OK`.
- Dangerous memory map traversal: zero-size entries or length overflow must fail safely.
- Hex width ambiguity: if only low32 is logged, docs must say low32; do not imply full 64-bit accounting unless implemented.
- Adding `memory-map` to `all` before it is stable can break the project’s regression contract.
- M12 can sprawl into paging/filesystem/save work; reject that in this slice.

## Verification evidence expected
Reviewer should require:
```bash
./evaluate.sh memory-map
bash -n evaluate.sh tests/*.sh
git diff --check
./evaluate.sh all
```
And inspect:
- `artifacts/logs/memory-map.log`
- `artifacts/logs/memory-map_qemu.log`
- `artifacts/logs/all.log` if captured

## Non-goals
- Do not request paging/free-list/filesystem/save implementation in M12a.
- Do not require Doom runtime changes.
- Do not create M13/M14 claims from M12a work.

## Claims allowed
- “Memory-map parser is serial-verified by `./evaluate.sh memory-map`.”

## Claims forbidden
- “The kernel has safe physical memory allocation,” unless a later allocator gate proves it.
- “Paging is enabled.”
- “Filesystem/save support exists.”
- “Agent swarm evidence exists.”
