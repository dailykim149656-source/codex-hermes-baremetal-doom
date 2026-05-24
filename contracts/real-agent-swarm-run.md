# Real Agent Swarm Run Contract

Owner: `root_orchestrator`

## Scope

Dedicated evidence gate for a real Codex-native multi-agent verification run.

## Completion command

```bash
./evaluate.sh real-agent-swarm-run
```

## PASS criteria

- `artifacts/real_agent_swarm_run.md` records a durable run marker and the delegated tasks
- `artifacts/real_agent_swarm_metrics.json` records at least three unique native subagent IDs
- every recorded subagent has `status: completed`, task text, and a result summary
- the metrics file explicitly disallows fabricated claims
- log contains `REAL_AGENT_SWARM_RUN_OK`

## Claim boundary

This gate proves a bounded Codex-native subagent verification run for M15 evidence. It is not a claim of autonomous long-duration Hermes operation, hidden worker count, or unavailable per-agent cost metrics.
