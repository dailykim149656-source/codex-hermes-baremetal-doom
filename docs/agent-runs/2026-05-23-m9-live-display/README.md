# M9 Live Display Agent Run

Objective: prove a visible Doom/Freedoom display path in QEMU without weakening the serial-verified demo or using commercial WAD files.

Execution model: Codex acted as `root_orchestrator` and final integrator. Bounded subagents were used as Hermes-style workers for video driver, Doom port, evaluator, critic, and documentation lanes.

## Result

- Gate: `./evaluate.sh live-display`
- Result marker: `LIVE_DISPLAY_OK`
- Full regression gate: `./evaluate.sh all`
- Serial proof: `artifacts/logs/live-display.log`
- Build/QEMU logs: `artifacts/logs/live-display_build.log`, `artifacts/logs/live-display_qemu.log`
- QEMU display artifact: `artifacts/screenshots/live-display.ppm`
- Preview artifacts: `artifacts/screenshots/live-display.png`, `artifacts/screenshots/live-display.html`

## Important Boundary

QEMU 8.2.2 in the current direct `-kernel` Multiboot path reports `multiboot knows VBE. we don't` and does not provide framebuffer metadata. M9 therefore keeps the RGB framebuffer blit path, but the automated gate passes through the VGA text color-cell live surface fallback. This is still a live display path from real `DG_DrawFrame()` output to QEMU display memory, not a serial-derived preview. It is not yet pixel-perfect linear-framebuffer Doom graphics parity.

## Worker Handoffs

- `handoffs/root-orchestrator.md`
- `handoffs/video-driver-agent.md`
- `handoffs/doom-port-agent.md`
- `handoffs/evaluator-agent.md`
- `handoffs/critic-agent.md`
- `handoffs/doc-agent.md`

## Verification Commands

```bash
bash -n evaluate.sh tests/live_display_test.sh
./evaluate.sh live-display
./evaluate.sh all
git diff --check
file artifacts/screenshots/live-display.ppm artifacts/screenshots/live-display.png
```

## Artifact Index

- `artifacts/logs/live-display.log`
- `artifacts/logs/live-display_build.log`
- `artifacts/logs/live-display_qemu.log`
- `artifacts/screenshots/live-display.ppm`
- `artifacts/screenshots/live-display.png`
- `artifacts/screenshots/live-display.html`
