# Root Orchestrator Handoff

Role: Hermes root orchestration surface.

## Responsibilities

- Keep the objective intact: Hermes-agent-driven reproduction, visible demo polish, handoff logs, and verified all-gate completion.
- Integrate worker outputs without broad rewrites.
- Preserve every existing milestone gate.
- Own final verification and closeout.

## Current Integration Decisions

- Keep QEMU verification headless and deterministic for `./evaluate.sh playable`.
- Add visible demo polish as generated PNG/HTML preview artifacts derived from the same QEMU serial frame dump.
- Store durable agent evidence under `docs/agent-runs/` and generated run evidence under `artifacts/`.

## Required Closeout Proof

```bash
./evaluate.sh playable
./evaluate.sh all
git diff --check
```

Do not mark the goal complete unless all three pass and the agent-run files are present.
