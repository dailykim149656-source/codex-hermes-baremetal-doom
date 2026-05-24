# M13 Real Agent-run Evidence Gate

Date: 2026-05-24

Evidence mode: actual-records-only

## Scope

M13 verifies that the project has durable agent-run evidence for the M12 sequence without inventing swarm activity, agent counts, costs, or timings.

This gate is intentionally conservative. It records what actually exists:

- Hermes-produced M12a audit/handoff package
- Codex goal executor implementation for M12a-M12c
- generated evaluator logs for `memory-map`, `memory-heap`, `file-layer`, and `all`
- explicit unavailable markers where metrics are not exported into repository artifacts

## Agent/Worker Facts

- root_executor: Codex goal executor
- Hermes handoff package inspected: `docs/agent-runs/2026-05-24-m12-memory-map/`
- spawned_child_agents_this_slice: 0
- spawn_status: subagent_limit_reached
- metrics_unavailable: token/cost data is not exported into repo artifacts by `evaluate.sh`

## Generated Artifacts

The gate regenerates:

- `artifacts/agent_run_log.md`
- `artifacts/agent_metrics.json`
- `artifacts/logs/swarm-evidence.log`

## Verification

```bash
./evaluate.sh swarm-evidence
```

Required markers:

```text
SWARM_EVIDENCE_MODE=actual-records-only
SWARM_EVIDENCE_HANDOFFS_OK
SWARM_EVIDENCE_METRICS_FILE=artifacts/agent_metrics.json
SWARM_EVIDENCE_RUN_LOG=artifacts/agent_run_log.md
SWARM_EVIDENCE_OK
```

## Claim Boundary

Allowed claim: M13 verifies durable, actual-records-only agent evidence for the latest M12 work.

Disallowed claims:

- A new Hermes swarm was run for M12b or M12c.
- Codex spawned child agents for this slice.
- Token/cost/elapsed-time metrics are known when they are not exported.
- Google-demo parity is achieved.
