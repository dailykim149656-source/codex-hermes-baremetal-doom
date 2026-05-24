# Display Contract

Owner: `display_agent`

## Scope

VGA text, VGA graphics, or framebuffer output plus Doom frame bridge.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh display
./evaluate.sh live-display
```

## PASS criteria

- A deterministic display smoke test runs
- Serial log contains `DISPLAY_OK`
- Framebuffer checksum or equivalent signal is recorded
- The live-display gate records `DISPLAY_LIVE_SURFACE_OK`
- If Multiboot framebuffer metadata is available, Doom frames are copied through the RGB framebuffer path
- If QEMU `-kernel` does not provide framebuffer metadata, Doom frames are copied to a VGA 320x200x256 graphics surface instead of using a serial-derived preview
- `artifacts/screenshots/live-display.ppm`, `.png`, and `.html` are generated from QEMU `screendump`

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
