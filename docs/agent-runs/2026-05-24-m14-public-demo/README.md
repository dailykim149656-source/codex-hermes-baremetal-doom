# M14 Public Demo Package

Date: 2026-05-24

## Scope

M14 packages the existing verified playable and live-display gates behind one public command and validates conservative public-facing claims.

## One-command Demo

```bash
./scripts/run_public_demo.sh
```

Evaluator gate:

```bash
./evaluate.sh public-demo
```

## Evidence

- `artifacts/logs/public-demo.log`
- `artifacts/public_demo_report.md`
- `artifacts/logs/playable.log`
- `artifacts/logs/live-display.log`
- `artifacts/screenshots/demo.html`
- `artifacts/screenshots/demo.png`
- `artifacts/screenshots/live-display.html`
- `artifacts/screenshots/live-display.png`

## Claim Boundary

Allowed claim: one command regenerates the QEMU/Freedoom playable and live-display demo evidence.

Disallowed claims:

- Google-demo parity
- production operating system
- persistent storage
- sound/networking support
- commercial Doom asset inclusion
