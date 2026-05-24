# Progress

## Milestone 0: Repo + Harness

Status: complete for scaffold/sanity gate

Completed:

- Created repository scaffold.
- Added PRD-derived architecture, contracts, task templates, Makefile skeleton, and evaluation harness.
- Added `./evaluate.sh sanity` as the first executable gate.
- Verified `./evaluate.sh sanity` returns `SANITY_OK`.

## Plan update: Google I/O Antigravity OS/Doom reproduction

Status: complete

Completed:

- Researched public reports of the Google I/O Antigravity/Gemini OS/Doom demo.
- Added `docs/plans/2026-05-23-antigravity-os-doom-replication-plan.md`.
- Updated README and architecture positioning around Hermes + Codex orchestration.

## Milestone 1: Bootable kernel with serial marker

Status: complete; build gate and live QEMU boot gate pass

Completed:

- Added `tests/boot_test.sh` as the M1 boot gate.
- Added `kernel/entry.S` with a Multiboot v1 header and 32-bit entry stack setup.
- Added `kernel/kernel.c`, `kernel/serial.c`, and `kernel/serial.h`.
- Added `linker.ld` for a 1 MiB freestanding ELF32 kernel layout.
- Implemented `make build` to produce `build/kernel.elf` and `build/kernel.bin`.
- Implemented `./evaluate.sh boot` so it runs QEMU when available, or exits cleanly with `QEMU_MISSING` and code 4 when unavailable.
- Verified `./evaluate.sh build` returns `BUILD_OK`.
- Verified `tests/boot_test.sh` returns `BOOT_TEST_SCRIPT_OK` in the current no-QEMU environment.
- Installed a user-local QEMU wrapper at `/home/daily/.local/bin/qemu-system-x86_64`.
- Verified `./scripts/check_deps.sh` returns `DEPS_OK`.
- Verified `./evaluate.sh boot` returns `BOOT_OK` and serial log contains `KERNEL_START` plus `BOOT_OK`.

## Milestone 2: Display/video driver smoke test

Status: complete for VGA text-mode smoke gate

Completed:

- Added `drivers/display.c` and `drivers/display.h` with deterministic VGA text-mode output.
- Kernel boot path now runs `display_smoke_test()` after `BOOT_OK`.
- Added `tests/display_test.sh` and `./evaluate.sh display`.
- Verified `./evaluate.sh display` returns `DISPLAY_OK`.
- Verified `artifacts/logs/display.log` contains `DISPLAY_CHECKSUM=0x6BA9F54E` and `DISPLAY_OK`.

## Milestone 3: Input/keyboard smoke test

Status: complete for PS/2 scancode smoke gate

Completed:

- Added `drivers/keyboard.c` and `drivers/keyboard.h` with PS/2 status polling and scancode reads.
- Kernel boot path now runs `keyboard_smoke_test()` after earlier smoke gates.
- Added `tests/input_test.sh` and `./evaluate.sh input`.
- Verified `./evaluate.sh input` returns `INPUT_OK`.
- Verified `artifacts/logs/input.log` contains `KEY_EVENT_SET1=0x0000001E` and `INPUT_OK`.

## Milestone 4: Timer/sleep smoke test

Status: complete for PIT polling smoke gate

Completed:

- Added `drivers/timer.c` and `drivers/timer.h` with PIT channel 0 setup, millisecond tick polling, and busy-wait sleep.
- Kernel boot path now runs `timer_smoke_test()` before the keyboard smoke gate.
- Added `tests/timer_test.sh` and `./evaluate.sh timer`.
- Updated `tests/input_test.sh` to wait for `INPUT_WAITING` so key injection happens after timer smoke completes.
- Verified `./evaluate.sh timer` returns `TIMER_OK`.
- Verified `artifacts/logs/timer.log` contains `TIMER_DELTA_MS=0x00000032` and `TIMER_OK`.

## Milestone 5: Runtime/heap smoke test

Status: complete for freestanding primitive and bump allocator smoke gate

Completed:

- Added `runtime/runtime.h` with M5 string, memory, allocation, and smoke-test API declarations.
- Added `runtime/memory.c` with `memcpy`, `memset`, and `memcmp`.
- Added `runtime/string.c` with `strlen`.
- Added `runtime/malloc.c` with a simple aligned bump allocator, no-op `kfree`, and runtime smoke checks.
- Kernel boot path now runs `runtime_smoke_test()` before the keyboard smoke gate.
- Added `tests/runtime_test.sh` and `./evaluate.sh runtime`.
- Updated `scripts/check_deps.sh` to require `python3`, which is used by the input gate.
- Verified `./evaluate.sh runtime` returns `RUNTIME_OK`.
- Verified `artifacts/logs/runtime.log` contains `RUNTIME_MEMORY_OK`, `KMALLOC_OOM_OK`, `RUNTIME_HEAP_OK`, and `RUNTIME_OK`.

## Milestone 6: doomgeneric import and host compile smoke

Status: complete for host compile/init smoke gate

Completed:

- Added `tests/doom_host_compile_test.sh` as a no-commercial-WAD host compile gate.
- Vendored upstream `doomgeneric` under `ports/doomgeneric/upstream/` with GPL-2.0 license and source metadata.
- Added `ports/doomgeneric/doom_port.h` with the first local port surface declarations.
- Added `ports/doomgeneric/doom_os_glue.c` with no-sound/no-input host glue stubs and deterministic frame checksum plumbing.
- Added `ports/doomgeneric/wad_loader.c` with an allowlist for Freedoom or generated test WAD paths.
- Added `ports/doomgeneric/doom_host_smoke.c` as the host executable smoke entrypoint.
- Wired `./evaluate.sh doom-init` and `make doom-init`.
- Verified the host gate compiles upstream `ports/doomgeneric/upstream/doomgeneric/doomgeneric.c` to `build/doom_host/upstream_doomgeneric.o`.
- Verified `./evaluate.sh doom-init` returns `DOOM_INIT_OK`.
- Verified `artifacts/logs/doom-init.log` contains `DOOM_INIT_OK`.

## Milestone 7: First Doom frame bridge smoke

Status: complete for deterministic host frame bridge smoke

Completed:

- Added `ports/doomgeneric/doom_frame_smoke.c` to generate a deterministic `DG_ScreenBuffer` frame through the local `DG_DrawFrame` bridge.
- Added `tests/doom_frame_test.sh` and `./evaluate.sh doom-frame`.
- Updated `ports/doomgeneric/doom_os_glue.c` to implement the upstream `DG_Init`, `DG_DrawFrame`, `DG_SleepMs`, `DG_GetTicksMs`, `DG_GetKey`, and `DG_SetWindowTitle` platform surface.
- Verified `./evaluate.sh doom-frame` returns `DOOM_FRAME_1_OK`.
- Verified `artifacts/logs/doom-frame.log` contains `DOOM_FRAME_CHECKSUM=0xE5F22C7D` and `DOOM_FRAME_1_OK`.
- Verified `artifacts/screenshots/doom-frame.ppm` is generated.
- Kept `./evaluate.sh all` blocked at that time so the final demo was not falsely marked complete before M8.

## Milestone 8a: QEMU Doom platform bridge smoke

Status: complete for OS-side deterministic bridge smoke

Completed:

- Added `ports/doomgeneric/doom_platform.h` as a freestanding local declaration of the upstream `DG_*` platform ABI.
- Added `ports/doomgeneric/doom_kernel_smoke.c` and `ports/doomgeneric/doom_kernel_smoke.h` to generate a deterministic `DG_ScreenBuffer` frame inside the kernel.
- Updated `ports/doomgeneric/doom_os_glue.c` so kernel builds use the PIT-backed timer surface for `DG_GetTicksMs` and `DG_SleepMs`.
- Linked the Doom bridge objects into `build/kernel.elf`.
- Kernel boot path now runs `doom_kernel_bridge_smoke_test()` before the keyboard smoke gate.
- Added `tests/doom_os_bridge_test.sh` and `./evaluate.sh doom-os-bridge`.
- Verified `./evaluate.sh doom-os-bridge` returns `DOOM_OS_BRIDGE_OK`.
- Verified `artifacts/logs/doom-os-bridge.log` contains `DOOM_OS_FRAME_CHECKSUM=0xE5F22C7D`, `DOOM_OS_TICKS_BEFORE`, `DOOM_OS_TICKS_AFTER`, and `DOOM_OS_BRIDGE_OK`.

## Milestone 8b: Full upstream doomgeneric + Freedoom host smoke

Status: complete for host-side legal WAD/full-engine frame smoke

Completed:

- Added `scripts/fetch_freedoom.sh` to download Freedoom 0.13.0 into ignored `artifacts/assets/freedoom/` storage and verify both zip and `freedoom2.wad` SHA-256 checksums.
- Added `ports/doomgeneric/doom_freedoom_smoke.c` as the host entrypoint for full upstream engine smoke.
- Added `tests/freedoom_host_smoke_test.sh` and `./evaluate.sh freedoom-host`.
- Updated `ports/doomgeneric/doom_os_glue.c` so the host smoke exits cleanly after the first full-engine frame.
- Updated dependency checks to require `curl` for asset download.
- Verified `./evaluate.sh freedoom-host` returns `FREEDOOM_HOST_OK`.
- Verified `artifacts/logs/freedoom-host.log` identifies `Freedoom: Phase 2` and contains `FREEDOOM_HOST_FRAME_CHECKSUM` plus `FREEDOOM_HOST_FRAME_OK`.

## Milestone 8c: QEMU embedded Freedoom WAD smoke

Status: complete for in-kernel WAD ownership and lump-provider smoke

Completed:

- Added `ports/doomgeneric/freedoom_wad_probe.c` and `ports/doomgeneric/freedoom_wad_probe.h`.
- Added `ports/doomgeneric/freedoom_wad.c` and `ports/doomgeneric/freedoom_wad.h` as a small in-kernel provider for WAD metadata, lump lookup, lump reads, and deterministic checksums.
- Added `make build-freedoom`, which creates `build/kernel_freedoom.elf` with verified `freedoom2.wad` linked as an ELF binary object.
- Added `tests/freedoom_qemu_wad_test.sh` and `./evaluate.sh freedoom-qemu`.
- Kernel builds with `FREEDOOM_WAD_SMOKE` now run `freedoom_wad_probe_smoke_test()` after the Doom platform bridge smoke.
- Verified `./evaluate.sh freedoom-qemu` returns `FREEDOOM_QEMU_WAD_OK`.
- Verified `artifacts/logs/freedoom-qemu.log` contains `FREEDOOM_WAD_BYTES=0x01B74424`, `FREEDOOM_WAD_LUMPS=0x00000E1A`, `FREEDOOM_WAD_DIR=0x01B66284`, key lump markers for `PLAYPAL`, `COLORMAP`, and `MAP01`, and `FREEDOOM_LUMP_PROVIDER_OK`.

## Milestone 8d: Freestanding doomgeneric kernel compile smoke

Status: complete for upstream source compile against the kernel target

Completed:

- Added `ports/doomgeneric/kernel_compat/include/` with minimal freestanding C compatibility headers for compiling upstream doomgeneric sources without host 32-bit libc headers.
- Added `tests/doom_kernel_compile_test.sh` and `./evaluate.sh doom-kernel-compile`.
- The compile gate parses upstream `SRC_DOOM`, skips the host Xlib frontend and stdio-backed WAD file class, and compiles the remaining upstream source set with the 32-bit freestanding kernel flags.
- Verified `./evaluate.sh doom-kernel-compile` returns `DOOM_KERNEL_COMPILE_OK`.
- Verified `artifacts/logs/doom-kernel-compile.log` ends with `COMPILE_SUMMARY ok=79 failed=0` and `DOOM_KERNEL_COMPILE_OK`.

## Milestone 8e: Upstream doomgeneric kernel link smoke

Status: complete for full-engine object link into a QEMU-booted kernel

Completed:

- Added `ports/doomgeneric/kernel_compat/libc.c` with minimal kernel-side libc/stdio/string/math/process/file shims needed to link upstream doomgeneric objects without host libc.
- Added `ports/doomgeneric/kernel_compat/w_file_embedded.c`, which provides the upstream-expected `stdc_wad_file` symbol using the embedded Freedoom WAD provider instead of stdio-backed host files.
- Extended `ports/doomgeneric/freedoom_wad.c` and `.h` with `freedoom_wad_read_at()` for arbitrary embedded WAD reads.
- Added `tests/doom_kernel_link_test.sh` and `./evaluate.sh doom-kernel-link`.
- The link gate compiles upstream objects, links them into `build/kernel_doom_link.elf` with the Freedoom WAD object, boots that enlarged kernel in QEMU, and verifies it still reaches `FREEDOOM_LUMP_PROVIDER_OK`.
- Verified `./evaluate.sh doom-kernel-link` returns `DOOM_KERNEL_LINK_OK`.

## Milestone 8f: QEMU upstream Doom/Freedoom frame smoke

Status: complete for first real upstream Doom/Freedoom frames inside QEMU

Completed:

- Added `ports/doomgeneric/doom_kernel_demo.c` and `ports/doomgeneric/doom_kernel_demo.h` as a controlled kernel-side entrypoint that calls `doomgeneric_Create()` with embedded `freedoom2.wad` arguments and advances several `doomgeneric_Tick()` calls.
- Added a `DOOM_PORT_KERNEL_FRAME_LOG` path in `ports/doomgeneric/doom_os_glue.c` so real `DG_DrawFrame()` calls emit frame checksums over serial.
- Added `tests/doom_kernel_demo_test.sh` and `./evaluate.sh doom-kernel-demo`.
- Fixed the kernel compatibility `vsnprintf()` numeric precision path so upstream strings such as `STCFN%.3d` resolve to the correct Freedoom lumps.
- Verified `./evaluate.sh doom-kernel-demo` returns `DOOM_KERNEL_DEMO_OK`.
- Verified `artifacts/logs/doom-kernel-demo.log` reaches `Freedoom: Phase 2`, `I_InitGraphics`, multiple `DOOM_KERNEL_FRAME_CHECKSUM` lines, `DOOM_KERNEL_REAL_FRAME_CHECKSUM=0xE4F36D8F`, and `DOOM_KERNEL_DEMO_OK`.

## Milestone 8g: QEMU Doom input bridge smoke

Status: complete for PS/2-to-Doom key event mapping

Completed:

- Updated `ports/doomgeneric/doom_os_glue.c` so kernel builds poll PS/2 scancodes, translate Set 1 make/break events into Doom key values, and expose key event counters for smoke verification.
- Extended `ports/doomgeneric/doom_kernel_demo.c` with an input-ready smoke loop under `DOOM_KERNEL_INPUT_SMOKE`.
- Added `tests/doom_kernel_input_test.sh` and `./evaluate.sh doom-kernel-input`.
- Verified `./evaluate.sh doom-kernel-input` returns `DOOM_KERNEL_INPUT_OK`.
- Verified `artifacts/logs/doom-kernel-input.log` includes `DOOM_KERNEL_INPUT_READY`, `DOOM_KEY_EVENT_PRESSED=0x00000001`, `DOOM_KEY_EVENT_KEY=0x000000AD`, `DOOM_KEY_EVENT_PRESSED=0x00000000`, `DOOM_KERNEL_INPUT_LAST_KEY=0x000000AD`, and `DOOM_KERNEL_INPUT_OK`.

## Milestone 8h: QEMU playable Doom/Freedoom demo gate

Status: complete for serial-verified sustained playable demo

Completed:

- Added `tests/playable_test.sh` and `./evaluate.sh playable`.
- Extended the kernel Doom bridge to count frames, dump one downsampled real Doom frame over serial, and preserve Doom key-event counters.
- Extended the kernel demo entrypoint with a sustained playable smoke loop that advances 320 ticks while QEMU monitor input is injected.
- Verified `./evaluate.sh playable` returns `PLAYABLE_OK`.
- Verified `./evaluate.sh all` returns `ALL_PASS`.
- Verified `artifacts/logs/playable.log` includes `DOOM_KERNEL_PLAYABLE_READY`, `DOOM_KERNEL_PLAYABLE_FRAMES=0x00000140`, `DOOM_KERNEL_PLAYABLE_KEYS=0x00000006`, `DOOM_KERNEL_PLAYABLE_OK`, and real frame checksum markers.
- Verified `artifacts/screenshots/demo.ppm`, `artifacts/final_report.md`, `artifacts/demo_commands.md`, and `artifacts/test_report.md` are generated.

## Milestone 9: Live Doom display gate

Status: complete for QEMU-visible live-surface smoke

Completed:

- Added `tests/live_display_test.sh`, `./evaluate.sh live-display`, and `make live-display`.
- Added a live display surface path in `drivers/display.c`: Multiboot framebuffer RGB blit when metadata is available, with a VGA text color-cell fallback for the current QEMU `-kernel` path.
- Extended `DG_DrawFrame()` so real Doom/Freedoom frames are copied to the display live surface while preserving `DOOM_KERNEL_FRAME_CHECKSUM`.
- Extended the kernel Doom demo with `DOOM_KERNEL_LIVE_DISPLAY_SMOKE`.
- Verified `./evaluate.sh live-display` returns `LIVE_DISPLAY_OK`.
- Verified `./evaluate.sh all` returns `ALL_PASS` with `live-display` included.
- Verified `artifacts/logs/live-display.log` includes `DISPLAY_LIVE_SURFACE=VGA_TEXT`, `DISPLAY_LIVE_SURFACE_OK`, repeated `LIVE_DISPLAY_FRAME_CHECKSUM`, `DOOM_KERNEL_LIVE_DISPLAY_FRAMES=0x00000060`, `DOOM_KERNEL_LIVE_DISPLAY_OK`, and `DOOM_KERNEL_DEMO_OK`.
- Verified `artifacts/screenshots/live-display.ppm`, `artifacts/screenshots/live-display.png`, and `artifacts/screenshots/live-display.html` are generated from QEMU monitor `screendump`.

Known gaps:

- QEMU 8.2.2 `-kernel` reports `multiboot knows VBE. we don't` and does not provide Multiboot framebuffer metadata in this environment, so the automated proof uses the VGA text color-cell fallback rather than a linear RGB framebuffer.
- This is a visible live-surface gate, not yet a full human-playable graphical desktop session with sound or OS services.

## Milestone 10: Interactive Doom input gate

Status: complete for polling PS/2 multi-key press/release smoke

Completed:

- Added `tests/interactive_input_test.sh`, `./evaluate.sh interactive-input`, `make interactive-input`, and `make interactive-demo`.
- Extended `ports/doomgeneric/doom_os_glue.c` with `DOOM_KEY_EVENT_FULL` serial markers containing sequence, pressed state, Doom key, Set 1 scancode, and extended-prefix state.
- Extended `ports/doomgeneric/doom_kernel_demo.c` with `DOOM_KERNEL_INTERACTIVE_INPUT_SMOKE`, which waits for the interactive event matrix and then keeps ticking for a manual windowed session.
- Verified `./evaluate.sh interactive-input` returns `INTERACTIVE_INPUT_OK`.
- Verified `artifacts/logs/interactive-input.log` contains ordered down/up pairs for up, down, left, right, space, control, enter, and escape.
- Documented a manual QEMU window command using `build/kernel_doom_interactive_input.elf`.

Known gaps:

- M10 still uses polling PS/2 input, not IDT/PIC/IRQ-backed keyboard delivery.
- Automated verification uses QEMU monitor injection. The manual windowed command is documented separately and remains environment-dependent on the available QEMU display backend.

## Hermes agent-driven reproduction closeout

Status: complete for run evidence and visible preview polish

Completed:

- Added role-scoped reproduction task prompts under `agents/tasks/`.
- Added Hermes-style run records and handoff logs under `docs/agent-runs/`.
- Added `artifacts/agent_run_log.md` as the generated run-evidence index.
- Added `scripts/render_demo_preview.py` and wired `tests/playable_test.sh` so `./evaluate.sh playable` generates `artifacts/screenshots/demo.png` and `artifacts/screenshots/demo.html` from the QEMU-derived PPM frame.
- Added `make visible-demo` as the preview regeneration entrypoint.
- Verified `./evaluate.sh playable` returns `PLAYABLE_OK` after preview generation.
- Verified `./evaluate.sh all | tee artifacts/logs/all.log` returns `ALL_PASS`.

## Hardening gate: WAD/libc bounds and error behavior

Status: complete for first host-side hardening slice

- Added `tests/hardening_test.sh` and `./evaluate.sh hardening`.
- Added malformed-WAD validation coverage for short headers, invalid directory offsets, and out-of-bounds lump entries.
- Hardened the embedded Freedoom WAD initialization path to validate every directory entry before accepting an image.
- Hardened kernel compatibility libc `fseek`, `fread`, and `fwrite` against negative offsets, WAD EOF seeks, and size/count overflow.
- Changed unsupported filesystem mutation stubs (`remove`, `rename`, `mkdir`, `unlink`) to fail with `ENOSYS` instead of pretending success.
- `./evaluate.sh all` now includes the hardening gate.

## Assert/panic gate: freestanding assert diagnostics

Status: complete for assert failure logging and release-build no-op behavior

- Added `tests/assert_panic_test.sh` and `./evaluate.sh assert-panic`.
- Replaced the kernel compatibility `assert()` no-op with a serial diagnostic path that emits `KERNEL_ASSERT_FAIL file:line expr` before aborting.
- Preserved standard `NDEBUG` behavior so disabled assertions do not evaluate side effects.
- `./evaluate.sh all` now includes the assert/panic gate.

## Google I/O level roadmap

Status: documented

- Added `docs/plans/2026-05-23-google-demo-level-roadmap.md`.
- The roadmap defines the gap between the current serial-verified reproduction
  and a Google-demo-level target across live display, human-playable input,
  interrupt-driven kernel behavior, OS depth, real Hermes swarm evidence, and
  public demo packaging.
- The roadmap keeps the current project claim conservative: the repo is an
  auditable scaled-down reproduction today, not a claim of parity with Google's
  private demo.

## Milestone 11: Interrupt-driven kernel groundwork gate

Status: complete for IDT/PIC/PIT IRQ and keyboard IRQ sidecar smoke

Completed:

- Added `kernel/interrupts.c`, `kernel/interrupts.h`, and `kernel/interrupts.S` with a bounded IDT/PIC implementation for the M11 smoke kernel.
- Added an `IRQ_SMOKE` branch in `kernel/kernel.c` so the dedicated IRQ kernel proves interrupt delivery without replacing the normal Doom/input/timer path.
- Added `tests/irq_test.sh`, `./evaluate.sh irq`, and `make irq`.
- The IRQ evaluator builds `build/kernel_irq_smoke.elf`, waits for PIT IRQ readiness, injects `sendkey a 80` through the QEMU monitor, and validates make/break keyboard IRQ scancodes plus EOI counts.
- Added `contracts/interrupts.md` and M11 Hermes-style run handoffs under `docs/agent-runs/2026-05-23-m11-irq/`.
- Hardened the kernel Doom compile harness so the object output directory is recreated at the point of use during full-regression runs.
- Verified `./evaluate.sh irq` returns `IRQ_OK`.
- Verified `./evaluate.sh all > artifacts/logs/all.log 2>&1` returns `ALL_PASS`.
- Verified `git diff --check` completes without whitespace errors.

Known gaps:

- M11 proves interrupt delivery in a sidecar smoke kernel; Doom timing/input migration requires a separate gate.
- Default interrupt handling is intentionally minimal and diagnostic, not a complete exception subsystem.

## Milestone 11b: IRQ-backed Doom input/timer smoke gate

Status: complete for a dedicated Doom smoke path using IRQ-backed timer ticks and keyboard queue input

Completed:

- Exposed a narrow IRQ runtime API in `kernel/interrupts.c` / `kernel/interrupts.h` for starting IDT/PIC/PIT IRQ0/keyboard IRQ1 delivery, reading IRQ timer milliseconds, and popping raw keyboard scancodes from the IRQ queue.
- Added `DOOM_PORT_KERNEL_IRQ_RUNTIME` in `ports/doomgeneric/doom_os_glue.c` so `DG_GetTicksMs` and `DG_SleepMs` use the IRQ tick counter and `DG_GetKey` consumes IRQ queued Set 1 scancodes.
- Added `DOOM_KERNEL_IRQ_SMOKE` in `ports/doomgeneric/doom_kernel_demo.c` to emit `DOOM_IRQ_SMOKE_START`, `DOOM_IRQ_TIMER_READY`, `DOOM_IRQ_TIMER_TICKS=...`, `DOOM_IRQ_INPUT_READY`, `DOOM_IRQ_KEY_EVENT_FULL ...`, `DOOM_IRQ_INPUT_OK`, and `DOOM_IRQ_OK`.
- Added `tests/irq_doom_test.sh`, `./evaluate.sh irq-doom`, and `make irq-doom`.
- The evaluator builds a dedicated `build/kernel_irq_doom.elf`, injects `sendkey up 80` through the QEMU monitor, validates the IRQ-backed Doom up-arrow make/break pair, validates nonzero Doom frame checksums, and emits `IRQ_DOOM_OK`.
- Added M11b Hermes-style run handoffs under `docs/agent-runs/2026-05-24-m11b-irq-doom/`.
- Verified `./evaluate.sh irq-doom` returns `IRQ_DOOM_OK`.
- Verified `./evaluate.sh irq` still returns `IRQ_OK`.
- Verified `bash -n evaluate.sh tests/*.sh` completes without syntax errors.
- Verified `./evaluate.sh all > artifacts/logs/all.log 2>&1` returns `ALL_PASS`.
- Verified `git diff --check` completes without whitespace errors.
- Verified tracked-file search found no committed commercial Doom WAD paths.

Known gaps:

- M11b proves only the dedicated compile-time Doom IRQ smoke path. The broader `playable` and `live-display` gates still use the established polling input/timer path.
- IRQ queue overflow policy remains minimal and smoke-oriented.

Next:

- Keep `./evaluate.sh all` green as the full regression gate and continue the roadmap from M12 memory/files/save depth or a later broader playable IRQ migration gate.

## Milestone 12a: Multiboot memory-map smoke gate

Status: complete for boot memory-map inspection groundwork

Completed:

- Added `kernel/multiboot.h` to share the Multiboot v1 info and mmap entry layout between display and memory-map parsing.
- Added `kernel/memory_map.c` and `kernel/memory_map.h` with a read-only parser for Multiboot memory flags, `mem_lower` / `mem_upper`, variable-size mmap entries, usable totals, and kernel image range sanity.
- Added linker symbols `__kernel_start` and `__kernel_end` so the smoke can verify that the loaded kernel range sits inside a usable memory region.
- Added a `MEMORY_MAP_SMOKE` kernel branch that runs only the memory-map smoke and leaves Doom, IRQ, display, timer, and allocator behavior unchanged in normal builds.
- Added `tests/memory_map_test.sh`, `./evaluate.sh memory-map`, and `make memory-map`.
- Updated `./evaluate.sh all` so the preserved baseline now includes both `memory-map` and the existing `irq-doom` gate.
- Verified `./evaluate.sh memory-map` returns `MEMORY_MAP_OK`.
- Verified `artifacts/logs/memory-map.log` includes `MEMORY_MAP_SOURCE=MULTIBOOT`, seven mmap entries, two available entries, `MEMORY_MAP_USABLE_TOTAL=0x0000000007F7FC00`, `MEMORY_MAP_KERNEL_RESERVED_OK`, and `MEMORY_MAP_OK`.
- Verified `bash -n evaluate.sh tests/*.sh` completes without syntax errors.
- Verified `./evaluate.sh irq-doom` still returns `IRQ_DOOM_OK`.
- Verified `./evaluate.sh irq` still returns `IRQ_OK`.
- Verified `./evaluate.sh all > artifacts/logs/all.log 2>&1` returns `ALL_PASS` with `MEMORY_MAP_OK` and `IRQ_DOOM_OK` included.
- Verified `git diff --check` completes without whitespace errors.
- Verified tracked-file search found no committed commercial Doom WAD paths.

Known gaps:

- M12a does not implement paging, a physical page allocator, a production memory manager, filesystem, or save/config persistence.
- The existing runtime allocator still uses the pre-M12 fixed smoke heap behavior; moving it to memory-map-backed initialization belongs to a later gate.

Next:

- Continue M12 with an allocator-from-memory-map gate or another small OS-depth slice while keeping `./evaluate.sh all` green.

## Milestone 12b: Memory-map-backed heap smoke gate

Status: complete for bounded heap initialization from the Multiboot usable map

Completed:

- Added `memory_map_find_kernel_heap_region()` so M12 work can select a bounded heap candidate after `__kernel_end` from the Multiboot mmap, with a `mem_upper` fallback only when mmap data is unavailable.
- Added `kernel/memory_heap.c` and `kernel/memory_heap.h` with a dedicated `MEMORY_HEAP_SMOKE` path that initializes the existing bump allocator from the selected region.
- Added `tests/memory_heap_test.sh`, `./evaluate.sh memory-heap`, and `make memory-heap`.
- Updated `./evaluate.sh all` so the preserved baseline includes `memory-heap` after `memory-map`.
- Verified `./evaluate.sh memory-heap` returns `MEMORY_HEAP_OK`.
- Verified `artifacts/logs/memory-heap.log` includes `MEMORY_HEAP_SOURCE=MULTIBOOT`, `MEMORY_HEAP_KERNEL_END=0x0010710C`, `MEMORY_HEAP_BASE=0x00108000`, `MEMORY_HEAP_SIZE=0x00010000`, monotonic allocations, `MEMORY_HEAP_OOM_OK`, and `MEMORY_HEAP_OK`.
- Verified `bash -n evaluate.sh tests/*.sh` completes without syntax errors.
- Verified `./evaluate.sh irq-doom` still returns `IRQ_DOOM_OK`.
- Verified `./evaluate.sh irq` still returns `IRQ_OK`.
- Verified `./evaluate.sh all > artifacts/logs/all.log 2>&1` returns `ALL_PASS` with `MEMORY_HEAP_OK`, `MEMORY_MAP_OK`, and `IRQ_DOOM_OK` included.
- Verified `git diff --check` completes without whitespace errors.
- Verified tracked-file search found no committed commercial Doom WAD paths.

Known gaps:

- M12b does not implement paging, a physical page allocator, free-list reuse, filesystem, save/config persistence, or default Doom-path allocator migration.
- The normal `runtime` gate intentionally keeps the pre-existing fixed smoke heap; M12b is a dedicated sidecar kernel proof.

Next:

- Continue M12 with an embedded file/config test-double gate or paging only if it can stay isolated behind a dedicated evaluator gate.

## Milestone 12c: Embedded file/config test-double smoke gate

Status: complete for embedded config and volatile save-file test-double groundwork

Completed:

- Added `ports/doomgeneric/kernel_compat/embedded_file.c` and `.h` with a read-only embedded config file and a volatile in-memory `doomsav0.dsg` test double.
- Extended the kernel compatibility libc `fopen`, `fread`, `fwrite`, `fseek`, `stat`, and `access` paths so supported embedded/volatile files are exercised through stdio-like APIs instead of a fake marker-only function.
- Added `ports/doomgeneric/kernel_compat/file_smoke.c` and `.h` with a dedicated `FILE_LAYER_SMOKE` sidecar path.
- Added `tests/file_layer_test.sh`, `./evaluate.sh file-layer`, `make file-layer`, and `contracts/file-layer.md`.
- Updated Doom/Freedoom QEMU test scripts that link `libc.c` so they also link `embedded_file.o`.
- Verified `./evaluate.sh file-layer` returns `FILE_LAYER_OK`.
- Verified `artifacts/logs/file-layer.log` includes `FILE_LAYER_CONFIG_BYTES=0x00000038`, `FILE_LAYER_CONFIG_CHECKSUM=0x1008E1A1`, `FILE_LAYER_SAVE_WRITE_BYTES=0x0000000C`, `FILE_LAYER_SAVE_CHECKSUM=0x7C0912A1`, `FILE_LAYER_SAVE_READBACK_OK`, `FILE_LAYER_VOLATILE_ONLY`, and `FILE_LAYER_OK`.
- Verified `./evaluate.sh hardening` still returns `HARDENING_OK`.
- Verified `./evaluate.sh doom-kernel-link` still returns `DOOM_KERNEL_LINK_OK`.
- Verified `./evaluate.sh irq-doom` still returns `IRQ_DOOM_OK`.
- Verified `./evaluate.sh irq` still returns `IRQ_OK`.
- Verified `./evaluate.sh all > artifacts/logs/all.log 2>&1` returns `ALL_PASS` with `FILE_LAYER_OK`, `MEMORY_HEAP_OK`, and `MEMORY_MAP_OK` included.
- Verified `git diff --check` completes without whitespace errors.
- Verified tracked-file search found no committed commercial Doom WAD paths.

Known gaps:

- M12c does not implement persistent disk writes, a block device, directory traversal, a production filesystem, or cross-boot save persistence.
- The broader Doom path can link this compatibility layer, but M12c proves a sidecar file/config gate rather than a full in-game save/load flow.

Next:

- Continue M12 with paging only if isolated behind a sidecar evaluator gate, or move to M13 real agent-run evidence using the verified M12a-M12c gates as baseline evidence.

## Milestone 13: Actual agent-run evidence gate

Status: complete for actual-records-only agent evidence

Completed:

- Added `tests/swarm_evidence_test.sh`, `./evaluate.sh swarm-evidence`, `make swarm-evidence`, and `contracts/agent-evidence.md`.
- Added `docs/agent-runs/2026-05-24-m13-evidence/` with root, evaluator, and documentation handoffs.
- The gate validates the existing M12a Hermes handoff package plus M12b/M12c Codex run records instead of inventing a new swarm.
- The gate regenerates `artifacts/agent_run_log.md`, `artifacts/agent_metrics.json`, and `artifacts/logs/swarm-evidence.log`.
- Verified `./evaluate.sh swarm-evidence` returns `SWARM_EVIDENCE_OK`.
- Verified generated metrics include `mode: actual-records-only`, `claimed_fake_swarm: false`, `spawned_child_agents_this_slice: 0`, `spawn_status: subagent_limit_reached`, and `metrics_unavailable` token/cost fields.
- Verified final post-`all` `./evaluate.sh swarm-evidence` regenerates `artifacts/agent_metrics.json` with `all_log_status: ALL_PASS`.

Known gaps:

- M13 does not claim a new Hermes swarm ran for M12b or M12c.
- Token/cost metrics are not available as repository-exported artifacts, so they are explicitly marked unavailable.
- This is evidence packaging, not a new OS subsystem.

Next:

- Continue to M14 public demo packaging with a one-command reproducible demo gate and conservative public claims.

## Milestone 14: Public demo package gate

Status: complete for one-command public demo packaging

Completed:

- Added `scripts/run_public_demo.sh` as the one-command demo entrypoint.
- Added `tests/public_demo_test.sh`, `./evaluate.sh public-demo`, `make public-demo`, and `contracts/public-demo.md`.
- Added `docs/demo.md` and `docs/agent-runs/2026-05-24-m14-public-demo/`.
- The public demo command regenerates the existing `playable` and `live-display` evidence and writes `artifacts/public_demo_report.md`.
- Verified `./evaluate.sh public-demo` returns `PUBLIC_DEMO_OK`.
- Verified `artifacts/logs/public-demo.log` includes `PUBLIC_DEMO_PLAYABLE_OK`, `PUBLIC_DEMO_LIVE_DISPLAY_OK`, `PUBLIC_DEMO_REPORT=artifacts/public_demo_report.md`, and `PUBLIC_DEMO_OK`.
- Verified `./evaluate.sh irq-doom` still returns `IRQ_DOOM_OK`.
- Verified `./evaluate.sh irq` still returns `IRQ_OK`.
- Verified `./evaluate.sh all > artifacts/logs/all.log 2>&1` returns `ALL_PASS` with `SWARM_EVIDENCE_OK`, `PUBLIC_DEMO_OK`, `FILE_LAYER_OK`, `MEMORY_HEAP_OK`, and `MEMORY_MAP_OK` included.
- Verified `git diff --check` completes without whitespace errors.
- Verified tracked-file search found no committed commercial Doom WAD paths.

Known gaps:

- M14 does not add video/GIF capture, sound, networking, persistence, or new gameplay behavior.
- Public claims remain conservative and explicitly avoid Google-demo parity.

Next:

- Keep the full `./evaluate.sh all` gate green with M12-M14 included.

## Milestone 15a: Google-demo parity audit gate

Status: complete for explicit parity measurement

Completed:

- Added `contracts/google-parity.md`.
- Added `scripts/generate_google_parity_report.py`.
- Added `tests/google_parity_audit_test.sh`, `./evaluate.sh google-parity-audit`, and `make google-parity-audit`.
- The audit generates `artifacts/google_parity_report.md` and `artifacts/google_parity_score.json`.
- Verified `./evaluate.sh google-parity-audit` returns `GOOGLE_PARITY_AUDIT_OK`.

Known gaps:

- The audit is a measuring gate; it can pass while `parity_achieved=false`.
- It does not itself implement missing OS features, stage polish, or large real-agent orchestration.

## Milestone 15b: Paging sidecar gate

Status: complete for bounded identity-mapped paging proof

Completed:

- Added `contracts/paging.md`.
- Added `kernel/paging.c` and `kernel/paging.h`.
- Added a `PAGING_SMOKE` kernel branch.
- Added `tests/paging_test.sh`, `./evaluate.sh paging`, and `make paging`.
- The sidecar kernel builds a 4MiB identity map, loads CR3, sets CR0 paging, and verifies an identity-mapped scratch write.
- Verified `./evaluate.sh paging` returns `PAGING_OK`.
- Verified `artifacts/logs/paging.log` includes `PAGING_IDENTITY_BYTES=0x00400000`, 4KiB-aligned page structures, `PAGING_ENABLED_OK`, `PAGING_IDENTITY_WRITE_OK`, and `PAGING_OK`.
- Verified `./evaluate.sh google-parity-audit` now reports `Score: 79/100` and `parity_achieved=false`.

Known gaps:

- M15b does not provide virtual memory isolation, page faults, a physical page allocator, user processes, or Doom-path paging migration.

Next:

- Raise parity score with `physical-allocator`, `persistent-save`, `video-capture-demo`, and `real-agent-swarm-run`.

## Milestone 15c: Physical allocator sidecar gate

Status: complete for bounded physical page allocator proof

Completed:

- Added `contracts/physical-allocator.md`.
- Added `kernel/physical_allocator.c` and `kernel/physical_allocator.h`.
- Added a `PHYSICAL_ALLOC_SMOKE` kernel branch.
- Added `tests/physical_allocator_test.sh`, `./evaluate.sh physical-allocator`, and `make physical-allocator`.
- The sidecar kernel selects a 64 KiB 4KiB-aligned region from the Multiboot memory map after the kernel image, allocates two pages, verifies reuse after free, and drains the free stack to deterministic OOM.
- Verified `./evaluate.sh physical-allocator` returns `PHYS_ALLOC_OK`.
- Verified `artifacts/logs/physical-allocator.log` includes `PHYS_ALLOC_SOURCE=MULTIBOOT`, `PHYS_ALLOC_REGION_BYTES=0x00010000`, `PHYS_ALLOC_PAGE_COUNT=0x00000010`, `PHYS_ALLOC_FREE_REUSE_OK`, `PHYS_ALLOC_OOM_OK`, and `PHYS_ALLOC_OK`.
- Verified `./evaluate.sh google-parity-audit` reports `Score: 82/100` and `parity_achieved=false`.

Known gaps:

- M15c does not migrate the Doom runtime path to the page allocator, add page faults, implement virtual memory isolation, or provide a production memory manager.

Next:

- Preserve the parity threshold with full regression gates and avoid expanding the claim beyond the evidence.

## Milestone 15e: Video capture demo gate

Status: complete for animated GIF capture proof

Completed:

- Added `contracts/video-capture-demo.md`.
- Added `scripts/generate_demo_gif.py`.
- Added `tests/video_capture_demo_test.sh`, `./evaluate.sh video-capture-demo`, and `make video-capture-demo`.
- The gate regenerates or reuses QEMU-derived `demo.ppm` and `live-display.ppm`, writes `artifacts/videos/demo.gif`, and verifies the `GIF89a` header plus six frame control blocks.
- Verified `./evaluate.sh video-capture-demo` returns `VIDEO_CAPTURE_DEMO_OK`.
- Verified `artifacts/video_capture_report.md` records `Frames: 6` and a conservative claim boundary.

Known gaps:

- M15e is an animated artifact from evaluator-generated frames, not a polished live stage recording, audio capture, or real hardware proof.

## Milestone 15f: Real agent swarm run gate

Status: complete for bounded Codex-native subagent evidence

Completed:

- Added `contracts/real-agent-swarm-run.md`.
- Added `tests/real_agent_swarm_run_test.sh`, `./evaluate.sh real-agent-swarm-run`, and `make real-agent-swarm-run`.
- Recorded `artifacts/real_agent_swarm_run.md` and `artifacts/real_agent_swarm_metrics.json` from three actual Codex-native subagents:
  - `019e5829-f7ef-77b1-984f-7d5025645462` / Huygens / verifier / persistent-save audit.
  - `019e582a-3050-7be2-aa23-65e27e33158b` / Dalton / verifier / video-capture-demo audit.
  - `019e582a-5e4f-7c22-8a01-d8bd70d21e9b` / Noether / critic / parity claim-boundary audit.
- Verified `./evaluate.sh real-agent-swarm-run` returns `REAL_AGENT_SWARM_RUN_OK`.
- Verified `./evaluate.sh google-parity-audit` reports `Score: 94/100` and `parity_achieved=true`.

Known gaps:

- M15f is a bounded three-agent Codex-native verification run. It is not a Google-scale 93-agent claim, exact per-agent token/cost export, or long-duration autonomous Hermes run.

Next:

- Optional hardening can target human-playable window polish, real hardware/richer graphics proof, sound, networking, or Doom-path migration for sidecar OS features.

## Milestone 15d: Persistent save sidecar gate

Status: complete for raw-disk persistence proof

Completed:

- Added `contracts/persistent-save.md`.
- Added `kernel/persistent_save.c` and `kernel/persistent_save.h`.
- Added a `PERSISTENT_SAVE_SMOKE` kernel branch.
- Added `tests/persistent_save_test.sh`, `./evaluate.sh persistent-save`, and `make persistent-save`.
- The test creates a raw IDE disk image, boots QEMU once to write a checked save record at LBA 1, boots QEMU again with the same disk image, reads generation 1, writes generation 2, and verifies the disk bytes from the host.
- Verified `./evaluate.sh persistent-save` returns `PERSIST_SAVE_OK`.
- Verified `artifacts/logs/persistent-save.log` includes `PERSIST_SAVE_READBACK_OK`, `PERSIST_SAVE_PREVIOUS_GENERATION=0x00000001`, `PERSIST_SAVE_GENERATION=0x00000002`, `PERSIST_SAVE_PERSISTED_ACROSS_BOOT_OK`, and `PERSIST_SAVE_OK`.
- Verified `./evaluate.sh google-parity-audit` reports `Score: 84/100` and `parity_achieved=false`.

Known gaps:

- M15d is one raw-disk save record only; it does not provide a POSIX filesystem, Doom save migration, journaling, directory support, or production storage.

Next:

- Raise parity score with `video-capture-demo` and `real-agent-swarm-run`.
