# Evaluator Agent Task: Hermes Reproduction Closeout

You are `evaluator_agent` for Hermes OS-Doom Harness.

## Read First

- `README.md`
- `progress.md`
- `failure_log.md`
- `docs/plans/2026-05-23-antigravity-os-doom-replication-plan.md`
- `docs/agent-runs/2026-05-23-hermes-reproduction.md`
- `contracts/doom.md`

## Scope

Do not modify source code. You may update evaluator handoff notes if explicitly assigned.

## Required Checks

```bash
./evaluate.sh playable
./evaluate.sh all
git diff --check
```

Also verify:

- `artifacts/screenshots/demo.ppm`
- `artifacts/screenshots/demo.png`
- `artifacts/screenshots/demo.html`
- `artifacts/final_report.md`
- `artifacts/demo_commands.md`
- `artifacts/test_report.md`
- `artifacts/agent_run_log.md`

## Report Format

- PASS/FAIL verdict
- exact commands run
- artifact paths inspected
- gaps, if any
- next owner
