# Evaluator Agent Handoff

Task: define and verify the M10 gate.

Implemented gate:

```bash
./evaluate.sh interactive-input
```

Required automated sequence:

- `up`: `KEY_UPARROW`, scancode `0x48`, extended `1`
- `down`: `KEY_DOWNARROW`, scancode `0x50`, extended `1`
- `left`: `KEY_LEFTARROW`, scancode `0x4B`, extended `1`
- `right`: `KEY_RIGHTARROW`, scancode `0x4D`, extended `1`
- `spc`: `KEY_USE`, scancode `0x39`, extended `0`
- `ctrl`: `KEY_FIRE`, scancode `0x1D`, extended `0`
- `ret`: `KEY_ENTER`, scancode `0x1C`, extended `0`
- `esc`: `KEY_ESCAPE`, scancode `0x01`, extended `0`

Failure controls:

- Wait for `DOOM_KERNEL_INTERACTIVE_INPUT_READY`.
- Send one QEMU monitor key at a time.
- Wait for the expected two events before sending the next key.
- Parse exact `DOOM_KEY_EVENT_FULL` ordering before emitting `INTERACTIVE_INPUT_OK`.

## Completion Note

- Files inspected: `tests/interactive_input_test.sh`, `evaluate.sh`, `Makefile`, prior QEMU input gates.
- Files changed: `tests/interactive_input_test.sh`, `evaluate.sh`, `Makefile` via root integration.
- Tests run: `bash -n evaluate.sh tests/interactive_input_test.sh`; `./evaluate.sh interactive-input`; final `./evaluate.sh all` closeout.
- PASS/FAIL: PASS after root verification.
- Logs/artifacts: `artifacts/logs/interactive-input.log`, `artifacts/logs/interactive-input_build.log`, `artifacts/logs/interactive-input_qemu.log`.
- Contract changes requested: add `interactive-input` as the M10 completion command.
