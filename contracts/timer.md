# Timer Contract

Owner: `timer_agent`

## Scope

Timer tick, millisecond API, and Doom sleep/tick glue.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh timer
```

## PASS criteria

- Tick count increases
- Sleep tolerance is within agreed range
- `DG_GetTicksMs` and `DG_SleepMs` contract can be satisfied

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
