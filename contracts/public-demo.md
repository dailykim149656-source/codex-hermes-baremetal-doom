# Public Demo Contract

Owner: `demo_capture_agent`

## Scope

One-command public demo packaging, generated demo report, generated logs, and conservative public claims.

## Allowed primary files

This contract owner may modify `scripts/run_public_demo.sh`, `tests/public_demo_test.sh`, `docs/demo.md`, generated public-demo artifacts, and this contract. Cross-module changes require a progress note.

## Completion command

```bash
./evaluate.sh public-demo
```

## PASS criteria

- `scripts/run_public_demo.sh` regenerates playable and live-display evidence
- `artifacts/public_demo_report.md` is generated
- demo screenshot/report artifacts are nonempty
- `artifacts/logs/public-demo.log` contains `PUBLIC_DEMO_OK` when run through the evaluator
- public wording explicitly avoids Google-demo parity and production OS claims

## Required handoff note

At task completion, report:

- One-command demo command
- Generated artifacts
- Tests run
- Claim boundary
