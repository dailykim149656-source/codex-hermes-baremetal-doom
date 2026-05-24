# Root Orchestrator Handoff

## Decision

Implement M13 as a verifiable evidence gate rather than retrospective narrative.

## Inputs

- M12a Hermes handoff package
- M12b Codex direct run record
- M12c Codex direct run record
- evaluator logs under `artifacts/logs/`

## Integration Rules

- Record actual handoff files only.
- Mark metrics unavailable when no repository-exported source exists.
- Do not infer worker count from role names alone.
- Do not claim a new swarm run for M12b/M12c.

## Completion Evidence

- Gate: `./evaluate.sh swarm-evidence`
- Marker: `SWARM_EVIDENCE_OK`
- Metrics artifact: `artifacts/agent_metrics.json`
- Run log artifact: `artifacts/agent_run_log.md`
