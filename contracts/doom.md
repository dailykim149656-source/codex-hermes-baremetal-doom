# Doom Contract

Owner: `doom_port_agent`

## Scope

doomgeneric integration, no-sound configuration, WAD loading, first-frame rendering.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion commands

```bash
./evaluate.sh doom-init
./evaluate.sh doom-frame
./evaluate.sh doom-os-bridge
./evaluate.sh freedoom-host
./evaluate.sh freedoom-qemu
./evaluate.sh doom-kernel-compile
./evaluate.sh doom-kernel-link
./evaluate.sh doom-kernel-demo
./evaluate.sh doom-kernel-input
./evaluate.sh interactive-input
./evaluate.sh irq-doom
./evaluate.sh playable
./evaluate.sh live-display
```

## PASS criteria

### `doom-init`

- doomgeneric port surface host-compiles
- vendored upstream `doomgeneric.c` host-compiles
- Init smoke emits `DOOM_INIT_OK`
- No commercial WAD assets are committed

### `doom-frame`

- deterministic `DG_ScreenBuffer` frame passes through local `DG_DrawFrame`
- first frame render marker is emitted
- frame artifact is written under `artifacts/screenshots`
- No commercial WAD assets are committed

### `doom-os-bridge`

- toy OS kernel links the local Doom platform bridge
- QEMU serial log contains `DOOM_OS_FRAME_CHECKSUM` and `DOOM_OS_BRIDGE_OK`
- Doom tick/sleep bridge uses the kernel timer surface
- No commercial WAD assets are committed

### `freedoom-host`

- Freedoom 0.13.0 is downloaded into ignored `artifacts/assets/freedoom/` storage and checksum-verified
- full upstream `doomgeneric` host-compiles with the local headless bridge
- runtime log identifies `Freedoom: Phase 2`
- first Freedoom frame emits `FREEDOOM_HOST_FRAME_OK`
- No commercial WAD assets are committed

### `freedoom-qemu`

- verified `freedoom2.wad` is linked into a separate QEMU kernel as an ELF binary object
- QEMU serial log contains `FREEDOOM_WAD_BYTES`, `FREEDOOM_WAD_LUMPS`, and `FREEDOOM_WAD_DIR`
- QEMU serial log confirms provider lookup/read behavior for `PLAYPAL`, `COLORMAP`, and `MAP01`
- QEMU serial log emits `FREEDOOM_LUMP_PROVIDER_OK`
- No commercial WAD assets are committed

### `doom-kernel-compile`

- upstream doomgeneric `SRC_DOOM` sources compile with the 32-bit freestanding kernel flags
- the compile gate uses local compatibility headers instead of host 32-bit libc headers
- host-only `doomgeneric_xlib.c` and stdio-backed `w_file_stdc.c` are intentionally skipped for later kernel-specific replacements
- log ends with `COMPILE_SUMMARY ok=79 failed=0` and `DOOM_KERNEL_COMPILE_OK`
- No commercial WAD assets are committed

### `doom-kernel-link`

- compiled upstream doomgeneric objects link into `build/kernel_doom_link.elf`
- kernel-side compatibility shims satisfy libc/stdio/string/math/process symbols without host libc
- the upstream-expected `stdc_wad_file` symbol is backed by the embedded Freedoom WAD provider
- QEMU serial log reaches `FREEDOOM_LUMP_PROVIDER_OK` from the linked full-engine kernel
- gate emits `DOOM_KERNEL_LINK_OK`
- No commercial WAD assets are committed

### `doom-kernel-demo`

- QEMU kernel calls upstream `doomgeneric_Create()` with embedded `freedoom2.wad`
- serial log reaches `Freedoom: Phase 2` and `I_InitGraphics`
- real upstream `DG_DrawFrame()` calls emit `DOOM_KERNEL_FRAME_CHECKSUM`
- final serial log includes nonzero `DOOM_KERNEL_REAL_FRAME_CHECKSUM` and `DOOM_KERNEL_DEMO_OK`
- No commercial WAD assets are committed

### `doom-kernel-input`

- QEMU monitor injects a key while the upstream Doom/Freedoom kernel demo is running
- PS/2 scancode polling maps the input to a Doom key event via `DG_GetKey`
- serial log includes press and release `DOOM_KEY_EVENT_*` markers
- final serial log includes `DOOM_KERNEL_INPUT_LAST_KEY=0x000000AD` and `DOOM_KERNEL_INPUT_OK`
- No commercial WAD assets are committed

### `interactive-input`

- QEMU monitor injection covers up, down, left, right, space, control, enter, and escape
- serial log includes ordered `DOOM_KEY_EVENT_FULL` down/up pairs for every required key
- extended arrow scancodes include `extended=0x00000001`
- action/menu keys include expected Set 1 scancodes and `extended=0x00000000`
- final serial log includes `DOOM_KERNEL_INTERACTIVE_INPUT_EVENTS=0x00000010`, `DOOM_KERNEL_INTERACTIVE_INPUT_OK`, and `DOOM_KERNEL_INTERACTIVE_INPUT_CONTINUE`
- gate emits `INTERACTIVE_INPUT_OK`
- No commercial WAD assets are committed

### `irq-doom`

- QEMU boots a dedicated Doom/Freedoom smoke kernel linked with the IRQ runtime objects
- `DG_GetTicksMs` and `DG_SleepMs` use the PIT IRQ0-backed tick counter in this compile-time path
- `DG_GetKey` consumes raw scancodes from the keyboard IRQ1 queue in this compile-time path
- QEMU monitor injection sends an up-arrow make/break pair after `DOOM_IRQ_INPUT_READY`
- serial log includes `DOOM_IRQ_SMOKE_START`, `DOOM_IRQ_TIMER_READY`, `DOOM_IRQ_TIMER_TICKS=...`, `DOOM_IRQ_INPUT_READY`, `DOOM_IRQ_KEY_EVENT_FULL ...`, `DOOM_IRQ_INPUT_OK`, and `DOOM_IRQ_OK`
- gate emits `IRQ_DOOM_OK`
- No commercial WAD assets are committed

### `playable`

- QEMU boots a kernel that runs upstream Doom/Freedoom for a sustained tick loop
- QEMU monitor injects movement/action keys while the loop is active
- serial log includes `DOOM_KERNEL_PLAYABLE_READY`, `DOOM_KERNEL_PLAYABLE_FRAMES`, `DOOM_KERNEL_PLAYABLE_KEYS`, and `DOOM_KERNEL_PLAYABLE_OK`
- a QEMU-derived frame artifact is written to `artifacts/screenshots/demo.ppm`
- visible preview artifacts are written to `artifacts/screenshots/demo.png` and `artifacts/screenshots/demo.html`
- final demo handoff reports are written to `artifacts/final_report.md`, `artifacts/demo_commands.md`, and `artifacts/test_report.md`
- No commercial WAD assets are committed

### `live-display`

- QEMU boots a kernel that calls upstream `DG_DrawFrame()` with embedded Freedoom data
- `DG_DrawFrame()` preserves `DOOM_KERNEL_FRAME_CHECKSUM` while also copying frames to the display driver live-surface path
- serial log includes `DISPLAY_LIVE_SURFACE_OK`, `LIVE_DISPLAY_FRAME_CHECKSUM`, `DOOM_KERNEL_LIVE_DISPLAY_FRAMES`, `DOOM_KERNEL_LIVE_DISPLAY_CHECKSUM`, and `DOOM_KERNEL_LIVE_DISPLAY_OK`
- QEMU monitor `screendump` writes `artifacts/screenshots/live-display.ppm`
- visible preview artifacts are written to `artifacts/screenshots/live-display.png` and `artifacts/screenshots/live-display.html`
- No commercial WAD assets are committed

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
