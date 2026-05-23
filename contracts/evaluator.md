# Evaluator Contract

Owner: `evaluator_agent`

## Scope

Evaluation script, QEMU invocation, timeout handling, and artifact reports.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh all
```

## PASS criteria

- Each target has deterministic exit status
- Logs are written under `artifacts/logs/`
- Failures are actionable and reproducible

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
