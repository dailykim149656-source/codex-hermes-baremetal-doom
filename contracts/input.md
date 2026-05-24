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
./evaluate.sh irq
./evaluate.sh irq-doom
```

## PASS criteria

- Injected or simulated test key is observed
- Serial log contains expected key event
- `DG_GetKey` contract can be satisfied
- `interactive-input` verifies ordered press/release pairs for up, down, left, right, space, control, enter, and escape
- Extended Set 1 arrow scancodes are observed with `extended=0x00000001`
- Non-extended action/menu keys are observed with stable scancodes
- M10 remains polling-based for the regular Doom path
- M11 `irq` verifies keyboard IRQ1 delivery in a dedicated sidecar kernel
- M11b `irq-doom` verifies a dedicated Doom smoke path where `DG_GetKey` consumes raw scancodes from the IRQ keyboard queue
- The broader playable/live-display gates remain on the established polling path until a later migration gate expands the claim

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
