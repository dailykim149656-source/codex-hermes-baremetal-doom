# Google-demo Parity Contract

Owner: `root_orchestrator`

## Scope

Measurable parity criteria for comparing this repository against the public Google I/O Antigravity OS/Doom demo pattern.

## Completion command

```bash
./evaluate.sh google-parity-audit
```

## PASS criteria

- The audit report is regenerated under `artifacts/google_parity_report.md`
- The audit JSON is regenerated under `artifacts/google_parity_score.json`
- The report separates verified repo facts from public-report targets
- The report includes a numeric score, missing criteria, next gates, and claim boundary
- The gate may pass while parity is not achieved, because its purpose is honest measurement

## Required claim boundary

Do not claim Google-demo parity or "better than Google" until the audit reports `parity_achieved: true` and the supporting evaluator gates are green.
