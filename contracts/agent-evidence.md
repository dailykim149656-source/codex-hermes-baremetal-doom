# Agent Evidence Contract

Owner: `evaluator_agent`

## Scope

Durable actual-records-only agent evidence, handoff validation, generated run logs, and generated metrics artifacts.

## Allowed primary files

This contract owner may modify `tests/swarm_evidence_test.sh`, `docs/agent-runs/*`, `artifacts/agent_run_log.md`, `artifacts/agent_metrics.json`, and this contract. Cross-module changes require a progress note.

## Completion command

```bash
./evaluate.sh swarm-evidence
```

## PASS criteria

- M12/M13 run directories and required handoff files exist
- relevant gate logs contain `MEMORY_MAP_OK`, `MEMORY_HEAP_OK`, `FILE_LAYER_OK`, and `ALL_PASS`
- generated metrics use `actual-records-only`
- unavailable token/cost metrics are explicitly marked `metrics_unavailable`
- no fabricated child-agent or swarm claims are introduced

## Required handoff note

At task completion, report:

- Evidence directories checked
- Generated artifacts
- Tests run
- Metrics unavailable fields
- Claim boundary
