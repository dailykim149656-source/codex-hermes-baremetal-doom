# Evaluator Handoff

## Gate

`./evaluate.sh public-demo`

## Checks

- `scripts/run_public_demo.sh` exits successfully.
- `artifacts/logs/public-demo.log` contains `PUBLIC_DEMO_OK`.
- playable and live-display logs contain their success markers.
- screenshot/report artifacts are nonempty.
- `artifacts/public_demo_report.md` explicitly says it does not claim Google-demo parity.
