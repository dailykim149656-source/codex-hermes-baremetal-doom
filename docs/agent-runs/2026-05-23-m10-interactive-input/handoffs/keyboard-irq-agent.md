# Keyboard IRQ Agent Handoff

Task: audit PS/2 Set 1 keyboard handling and identify the M10 coverage gap while keeping IRQ-backed input out of M10.

Findings:

- Existing code already maps arrows, space, control, enter, and escape to Doom keys.
- Arrow keys require the `0xE0` extended prefix.
- Prior gates did not prove full press/release ordering or all required keys.

Implemented direction:

- Kept the polling keyboard driver unchanged.
- Added richer Doom-side serial observability with sequence, pressed state, key, scancode, and extended-prefix fields.
- M10 verifies ordered down/up pairs for up, down, left, right, space, control, enter, and escape.
- IRQ-backed keyboard delivery remains explicitly deferred to M11.

Risk:

- Manual QEMU keyboard input can differ from monitor injection because of focus, backend, host shortcuts, and keyboard layout. M10 documents this boundary.

## Completion Note

- Files inspected: `drivers/keyboard.c`, `drivers/keyboard.h`, `ports/doomgeneric/doom_os_glue.c`.
- Files changed: none directly by this lane; root integrated Doom-side marker changes.
- Tests run: design review plus root-owned `./evaluate.sh interactive-input` and `./evaluate.sh all` closeout.
- PASS/FAIL: PASS after root verification.
- Logs/artifacts: `artifacts/logs/interactive-input.log`, `artifacts/logs/interactive-input_build.log`, `artifacts/logs/interactive-input_qemu.log`.
- Contract changes requested: document that M10 is polling PS/2; IRQ keyboard input remains M11.
