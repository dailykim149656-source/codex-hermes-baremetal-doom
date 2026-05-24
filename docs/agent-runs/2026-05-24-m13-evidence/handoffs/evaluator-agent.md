# Evaluator Handoff

## Gate

`./evaluate.sh swarm-evidence`

## Checks

- M12a, M12b, M12c run directories exist.
- Required handoff files exist.
- `memory-map`, `memory-heap`, `file-layer`, and `all` logs contain their success markers.
- M13 README contains `actual-records-only`, `metrics_unavailable`, `spawned_child_agents_this_slice: 0`, and `subagent_limit_reached`.
- `artifacts/agent_metrics.json` and `artifacts/agent_run_log.md` are regenerated.

## Failure Policy

Fail closed if a required log, marker, or handoff is missing. Do not synthesize missing worker output.
