# Doom Contract

Owner: `doom_port_agent`

## Scope

doomgeneric integration, no-sound configuration, WAD loading, first-frame rendering.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh doom-frame
```

## PASS criteria

- Doom init reaches main loop
- First frame render marker is emitted
- No commercial WAD assets are committed

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
