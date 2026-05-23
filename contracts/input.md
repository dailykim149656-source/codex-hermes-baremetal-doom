# Input Contract

Owner: `input_agent`

## Scope

Keyboard input path, scancode handling, and Doom key event queue.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh input
```

## PASS criteria

- Injected or simulated test key is observed
- Serial log contains expected key event
- `DG_GetKey` contract can be satisfied

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
