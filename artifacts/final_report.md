# Hermes OS-Doom Final Report

Status: QEMU-verified doomgeneric/Freedoom demo gate passes.

Evidence:
- `./evaluate.sh playable` emits `PLAYABLE_OK`.
- QEMU serial log reaches `Freedoom: Phase 2`, `I_InitGraphics`, `DOOM_KERNEL_PLAYABLE_OK`, and `DOOM_KERNEL_DEMO_OK`.
- Playable loop frames: `0x00000140`.
- Playable loop key events: `0x00000006`.
- Last Doom key: `0x000000A2`.
- Unique frame checksums in log: `191`.
- Final frame checksum: `0x1534A3FA`.
- QEMU-derived frame artifact: `artifacts/screenshots/demo.ppm` (80x50).
- Visible preview artifacts: `artifacts/screenshots/demo.png` and `artifacts/screenshots/demo.html`.

Known limits:
- The automated gate uses serial checksums and a downsampled frame dump rather than an interactive desktop window.
- Sound remains intentionally no-op.
