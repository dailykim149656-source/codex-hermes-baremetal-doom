# Input Contract

Owner: `input_agent`

## Scope

Keyboard input path, scancode handling, and Doom key event queue.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh input
./evaluate.sh doom-kernel-input
./evaluate.sh interactive-input
```

## PASS criteria

- Injected or simulated test key is observed
- Serial log contains expected key event
- `DG_GetKey` contract can be satisfied
- `interactive-input` verifies ordered press/release pairs for up, down, left, right, space, control, enter, and escape
- Extended Set 1 arrow scancodes are observed with `extended=0x00000001`
- Non-extended action/menu keys are observed with stable scancodes
- M10 remains polling-based; IRQ-backed keyboard input belongs to M11

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
