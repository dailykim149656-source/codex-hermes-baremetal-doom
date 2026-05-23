# OS Display Agent Task: Display Boundary Review

You are `os_display_agent` for Hermes OS-Doom Harness.

## Read First

- `drivers/display.c`
- `drivers/display.h`
- `ports/doomgeneric/doom_os_glue.c`
- `tests/display_test.sh`
- `tests/playable_test.sh`
- `docs/agent-runs/handoffs/os-display-agent.md`

## Scope

Default to read-only analysis. Do not replace the serial frame dump with a live framebuffer path unless explicitly assigned a new milestone.

## Goal

Document whether the current display path is sufficient for the Hermes reproduction closeout and what future live-display work would require.

## Required Gate

```bash
./evaluate.sh display
./evaluate.sh playable
```

## Report Format

- current display surface
- Doom frame evidence path
- risk of changing the display contract
- recommended next milestone, if any
