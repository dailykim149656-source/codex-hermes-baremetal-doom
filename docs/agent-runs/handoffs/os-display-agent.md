# OS Display Agent Handoff

Role: document the display boundary between the current serial-verified demo and a future live framebuffer demo.

## Current State

- Early display gates use VGA text-mode checksums.
- Doom/Freedoom final demo frames are produced by upstream `DG_DrawFrame()` inside QEMU.
- The final playable gate serial-dumps a downsampled frame and converts it to preview artifacts.

## Boundary Decision

For this reproduction pass, visible polish is handled as a generated preview of the QEMU frame dump. A live pixel framebuffer path is intentionally left as a future OS feature because it would change the display driver contract and risk the already-passing final gate.

## Future Work

- Add a framebuffer or mode-setting milestone before replacing the serial frame dump.
- Keep the existing serial checksum path as a regression oracle even after live display exists.
- Add a new gate instead of weakening `playable`.
