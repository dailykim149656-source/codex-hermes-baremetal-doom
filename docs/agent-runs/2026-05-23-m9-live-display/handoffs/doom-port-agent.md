# Doom Port Agent M9 Handoff

## Scope

- Task: connect real upstream Doom/Freedoom frames to the live display path.
- Owned files:
  - `ports/doomgeneric/doom_os_glue.c`
  - `ports/doomgeneric/doom_kernel_demo.c`
  - `ports/doomgeneric/doom_port.h`
  - `contracts/doom.md`
- Out of scope: display backend internals, commercial WAD files.

## Changes

- Files changed:
  - `ports/doomgeneric/doom_os_glue.c`
  - `ports/doomgeneric/doom_kernel_demo.c`
  - `ports/doomgeneric/doom_port.h`
  - `contracts/doom.md`
- Summary:
  - `DG_DrawFrame()` still computes the existing frame checksum and emits `DOOM_KERNEL_FRAME_CHECKSUM` under the existing frame-log flag.
  - Under `DOOM_PORT_KERNEL_LIVE_DISPLAY`, `DG_DrawFrame()` now calls `display_blit_argb32_frame()` with the real `DG_ScreenBuffer`.
  - Added live-display counter/checksum accessors through `doom_port.h`.
  - Added `DOOM_KERNEL_LIVE_DISPLAY_SMOKE` to the kernel demo.

## Commands Run

```bash
./evaluate.sh live-display
./evaluate.sh doom-kernel-demo
./evaluate.sh playable
```

## Results

- PASS/FAIL: PASS.
- Success markers:
  - `DOOM_KERNEL_FRAME_CHECKSUM=0x...`
  - `LIVE_DISPLAY_FRAME_CHECKSUM=0x...`
  - `DOOM_KERNEL_LIVE_DISPLAY_FRAMES=0x00000060`
  - `DOOM_KERNEL_LIVE_DISPLAY_CHECKSUM=0x85BBCEA0`
  - `DOOM_KERNEL_LIVE_DISPLAY_OK`
  - `DOOM_KERNEL_DEMO_OK`
- Failing markers/errors encountered: none remaining.

## Artifacts

- Logs:
  - `artifacts/logs/live-display.log`
  - `artifacts/logs/playable.log`
- Screenshots/previews:
  - `artifacts/screenshots/live-display.ppm`
  - `artifacts/screenshots/live-display.png`
  - `artifacts/screenshots/live-display.html`

## Risks / Follow-ups

- Blocking: none for M9.
- Non-blocking: live-display checksum is surface-specific and may differ from the full Doom frame checksum when the VGA fallback or a clipped framebuffer is used.
