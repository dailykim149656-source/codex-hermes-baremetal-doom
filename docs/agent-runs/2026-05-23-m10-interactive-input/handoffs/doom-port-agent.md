# Doom Port Agent Handoff

Task: keep the Doom input bridge stable while adding M10 observability.

Implemented direction:

- `DG_GetKey()` continues to receive events through `doom_os_get_key()`.
- Existing `DOOM_KEY_EVENT_PRESSED` and `DOOM_KEY_EVENT_KEY` markers are preserved.
- `DOOM_KEY_EVENT_FULL` adds an ordered, single-event diagnostic marker for M10.
- `DOOM_KERNEL_INTERACTIVE_INPUT_SMOKE` waits for the required event matrix and then continues ticking for manual windowed smoke sessions.

Risk:

- This is still polling input. The marker names are intentionally explicit so future IRQ work can compare behavior without claiming M10 already solved it.

## Completion Note

- Files inspected: `ports/doomgeneric/doom_os_glue.c`, `ports/doomgeneric/doom_port.h`, `ports/doomgeneric/doom_kernel_demo.c`.
- Files changed: `ports/doomgeneric/doom_os_glue.c`, `ports/doomgeneric/doom_kernel_demo.c` via root integration.
- Tests run: `./evaluate.sh interactive-input`; final `./evaluate.sh all` closeout.
- PASS/FAIL: PASS after root verification.
- Logs/artifacts: `artifacts/logs/interactive-input.log`.
- Contract changes requested: preserve legacy `DOOM_KEY_EVENT_*` markers while treating `DOOM_KEY_EVENT_FULL` as additive diagnostics.
