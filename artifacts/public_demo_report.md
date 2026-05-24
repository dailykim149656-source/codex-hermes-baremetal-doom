# Public Demo Report

Status: PUBLIC_DEMO_OK

This package is a conservative, reproducible QEMU/Freedoom demo for the Hermes OS-Doom harness. It proves that the toy Multiboot kernel can boot in QEMU, run the existing playable Doom/Freedoom smoke, capture a visible demo preview, and capture the live-display VNC/screendump surface artifacts.

## One-command Reproduction

```bash
./scripts/run_public_demo.sh
```

## Generated Artifacts

- `artifacts/logs/playable.log`
- `artifacts/logs/live-display.log`
- `artifacts/screenshots/demo.ppm`
- `artifacts/screenshots/demo.png`
- `artifacts/screenshots/demo.html`
- `artifacts/screenshots/live-display.ppm`
- `artifacts/screenshots/live-display.png`
- `artifacts/screenshots/live-display.html`
- `artifacts/videos/live-display-frames/live-display-*.ppm`
- `artifacts/final_report.md`
- `artifacts/test_report.md`
- `artifacts/demo_commands.md`

## Claim Boundary

This is a toy OS/demo harness with evaluator-backed QEMU gates. It does not claim Google-demo parity, production OS status, persistent storage, sound, networking, or commercial Doom asset inclusion.
