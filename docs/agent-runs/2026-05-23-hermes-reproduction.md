# Hermes Agent-Driven Reproduction Run

Date: 2026-05-23

Objective: convert the completed OS-Doom harness into a Hermes-agent-driven reproduction with visible demo polish, agent handoff logs, and verified all-gate completion.

## Baseline

- Baseline implementation: QEMU-booted toy OS with upstream `doomgeneric` and embedded Freedoom.
- Baseline proof: `./evaluate.sh all` previously reached `ALL_PASS`.
- Baseline limitation: final demo evidence was serial-log and raw PPM oriented, with no explicit agent-run record.

## Agent Operating Model

The run treats Hermes as the root orchestrator and Codex/native subagents as bounded worker surfaces. The root agent owns integration and final verification. Workers own narrow responsibilities and report facts upward instead of redefining scope.

| Agent | Role | Write scope | Proof |
| --- | --- | --- | --- |
| `root_orchestrator` | Scope, integration, final verification | cross-cutting docs and harness integration | final `./evaluate.sh playable`, `./evaluate.sh all`, `git diff --check` |
| `evaluator_agent` | Completion audit and verification criteria | `docs/agent-runs/handoffs/evaluator-agent.md` | gate list and artifact checks |
| `visual_demo_agent` | Visible demo polish path | `scripts/render_demo_preview.py`, playable artifact references | PNG/HTML preview generated from QEMU frame dump |
| `os_display_agent` | Display-boundary assessment | `docs/agent-runs/handoffs/os-display-agent.md` | documents current serial-frame path and next framebuffer boundary |
| `doc_agent` | Narrative and handoff packaging | `docs/agent-runs/**`, `artifacts/agent_run_log.md` | agent-run record and handoff files |

## Handoff Index

- `docs/agent-runs/handoffs/root-orchestrator.md`
- `docs/agent-runs/handoffs/evaluator-agent.md`
- `docs/agent-runs/handoffs/visual-demo-agent.md`
- `docs/agent-runs/handoffs/os-display-agent.md`
- `docs/agent-runs/handoffs/doc-agent.md`

## Acceptance Criteria

- `./evaluate.sh playable` emits `PLAYABLE_OK`.
- `./evaluate.sh all` emits `ALL_PASS`.
- `artifacts/screenshots/demo.ppm` exists as the raw QEMU-derived frame.
- `artifacts/screenshots/demo.png` and `artifacts/screenshots/demo.html` exist as visible preview artifacts.
- `artifacts/final_report.md`, `artifacts/demo_commands.md`, `artifacts/test_report.md`, and `artifacts/agent_run_log.md` exist.
- Agent handoff logs exist under `docs/agent-runs/handoffs/`.

## Verification Results

```text
./evaluate.sh playable -> PLAYABLE_OK
./evaluate.sh all | tee artifacts/logs/all.log -> ALL_PASS
```

Generated visible preview artifacts:

```text
artifacts/screenshots/demo.ppm
artifacts/screenshots/demo.png
artifacts/screenshots/demo.html
```

## Notes

This is a faithful project-level reproduction of the agentic workflow pattern, not a claim that the original Google internal system or exact agent count was reproduced. The auditable claim is narrower: the repo uses role-scoped agents, verifier-first gates, QEMU feedback, and Doom/Freedoom as the integration pressure test.
