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

Next:

- Keep `./evaluate.sh all` green as the full regression gate and continue the roadmap from M11 interrupt-driven kernel behavior and deeper OS work.
