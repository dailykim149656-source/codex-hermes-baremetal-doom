# Display Contract

Owner: `display_agent`

## Scope

VGA text mode or framebuffer output plus Doom frame bridge.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh display
```

## PASS criteria

- A deterministic display smoke test runs
- Serial log contains `DISPLAY_OK`
- Framebuffer checksum or equivalent signal is recorded

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
