# Evaluator Agent Handoff

Role: verifier for milestone gates, artifacts, and completion claims.

## Completion Requirements

- `./evaluate.sh playable` must emit `PLAYABLE_OK`.
- `./evaluate.sh all` must emit `ALL_PASS`.
- The playable serial log must include `DOOM_KERNEL_PLAYABLE_READY`, `DOOM_KERNEL_PLAYABLE_FRAMES`, `DOOM_KERNEL_PLAYABLE_KEYS`, and `DOOM_KERNEL_PLAYABLE_OK`.
- The visible artifacts must exist:
  - `artifacts/screenshots/demo.ppm`
  - `artifacts/screenshots/demo.png`
  - `artifacts/screenshots/demo.html`
- The reports must exist:
  - `artifacts/final_report.md`
  - `artifacts/demo_commands.md`
  - `artifacts/test_report.md`
  - `artifacts/agent_run_log.md`
- The repository must include agent-run and handoff docs under `docs/agent-runs/`.

## Verification Commands

```bash
./evaluate.sh playable
./evaluate.sh all
git diff --check
test -f artifacts/screenshots/demo.png
test -f artifacts/screenshots/demo.html
test -f artifacts/agent_run_log.md
```

## Risk Notes

- `./evaluate.sh all` is the only broad regression proof.
- A visible preview generated from the serial frame dump is deterministic and CI-friendly, but it is not an interactive desktop capture.

## Latest Result

```text
./evaluate.sh playable -> PLAYABLE_OK
./evaluate.sh all | tee artifacts/logs/all.log -> ALL_PASS
```
