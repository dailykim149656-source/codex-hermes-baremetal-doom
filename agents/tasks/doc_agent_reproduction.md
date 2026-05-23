# Doc Agent Task: Agent-Run Packaging

You are `doc_agent` for Hermes OS-Doom Harness.

## Read First

- `README.md`
- `progress.md`
- `docs/agent-runs/README.md`
- `docs/agent-runs/2026-05-23-hermes-reproduction.md`
- `docs/agent-runs/handoffs/*.md`
- `artifacts/agent_run_log.md`

## Allowed Files

- `README.md`
- `progress.md`
- `docs/agent-runs/**`
- `artifacts/agent_run_log.md`
- `.omx/changelog.md`

## Goal

Make the project read like a Hermes-agent-driven reproduction with durable handoff evidence, without overstating the original Google demo or claiming private internals were reproduced.

## Required Gate

```bash
git diff --check
```

## Report Format

- docs changed
- evidence linked
- overclaiming risks removed
- remaining gaps
