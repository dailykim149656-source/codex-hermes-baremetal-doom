# M15 Google-demo Parity Audit and OS-depth Sidecars

Date: 2026-05-24

## Scope

M15 starts the explicit "Google-demo parity or better" track. It adds an auditable parity score and implements OS-depth sidecars, animated capture, and real Codex-native subagent evidence.

## Gates

```bash
./evaluate.sh google-parity-audit
./evaluate.sh paging
./evaluate.sh physical-allocator
./evaluate.sh persistent-save
./evaluate.sh video-capture-demo
./evaluate.sh real-agent-swarm-run
```

## Evidence

- `artifacts/google_parity_report.md`
- `artifacts/google_parity_score.json`
- `artifacts/logs/google-parity-audit.log`
- `artifacts/logs/paging.log`
- `artifacts/logs/physical-allocator.log`
- `artifacts/logs/persistent-save.log`
- `artifacts/videos/demo.gif`
- `artifacts/video_capture_report.md`
- `artifacts/real_agent_swarm_run.md`
- `artifacts/real_agent_swarm_metrics.json`

Current audit result after real-agent evidence:

```text
Score: 94/100
parity_achieved: true
```

## Claim Boundary

Allowed: the project has reached the repository-defined evaluator-backed Google-demo parity threshold for a QEMU/Freedoom OS-Doom reproduction.

Not allowed: Google-scale 93-agent count claim, exact per-agent token/cost claim, production OS claim, virtual memory isolation, production memory/storage management, real-hardware video proof, polished live-stage recording, or Doom-path paging/allocator/save migration.
