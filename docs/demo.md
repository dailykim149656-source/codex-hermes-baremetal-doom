# Public Demo

Run from WSL/Linux:

```bash
./scripts/run_public_demo.sh
```

The script regenerates the playable QEMU/Freedoom smoke, the live-display smoke, and a conservative public demo report.

Expected final marker:

```text
PUBLIC_DEMO_OK
```

Generated artifacts:

- `artifacts/public_demo_report.md`
- `artifacts/logs/public-demo.log` when run through `./evaluate.sh public-demo`
- `artifacts/logs/playable.log`
- `artifacts/logs/live-display.log`
- `artifacts/screenshots/demo.html`
- `artifacts/screenshots/demo.png`
- `artifacts/screenshots/live-display.html`
- `artifacts/screenshots/live-display.png`
- `artifacts/videos/demo.gif`
- `artifacts/videos/live-display-frames/live-display-*.ppm`

Claim boundary: this is a toy OS/demo harness with evaluator-backed QEMU gates. It does not claim Google-demo parity, production OS status, persistent storage, sound, networking, or commercial Doom asset inclusion.
