# Doc Agent Handoff

Role: package the Hermes-style reproduction evidence so the project no longer looks like a single-agent after-the-fact implementation.

## Required Narrative

- State that the project reproduces the agentic workflow pattern, not Google's private implementation.
- Keep the auditable proof centered on `evaluate.sh` gates and QEMU artifacts.
- Separate durable run docs under `docs/agent-runs/` from generated run artifacts under `artifacts/`.

## Files To Keep Current

- `docs/agent-runs/2026-05-23-hermes-reproduction.md`
- `docs/agent-runs/handoffs/*.md`
- `artifacts/agent_run_log.md`
- `README.md`
- `progress.md`
- `.omx/changelog.md`

## Closeout Reminder

Final status should cite commands actually run, not intent. If the visible preview artifacts are regenerated, update reports and rerun `git diff --check`.
