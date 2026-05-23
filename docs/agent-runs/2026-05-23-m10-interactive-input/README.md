# M10 Interactive Input Agent Run

Objective: prove that Doom/Freedoom can receive stable interactive keyboard control through the current QEMU PS/2 input path without weakening the playable or live-display gates.

Execution model: Codex acted as `root_orchestrator` and final evaluator. Bounded subagents were used as Hermes-style workers for keyboard mapping, Doom bridge, evaluator design, critique, and documentation lanes.

## Result

- Gate: `./evaluate.sh interactive-input`
- Result marker: `INTERACTIVE_INPUT_OK`
- Full regression gate: `./evaluate.sh all`
- Serial proof: `artifacts/logs/interactive-input.log`
- Build/QEMU logs: `artifacts/logs/interactive-input_build.log`, `artifacts/logs/interactive-input_qemu.log`
- Manual smoke command: documented in `README.md` and printed by `make interactive-demo`

## Important Boundary

M10 proves polling PS/2 Set 1 make/break translation into Doom key events. It verifies ordered press/release pairs for up, down, left, right, space, control, enter, and escape. It does not claim IRQ-backed keyboard input, a complete desktop input stack, sound, filesystem support, or broader OS depth.

Automated proof uses QEMU monitor `sendkey` for deterministic CI-like verification. Manual windowed QEMU input is documented separately because display focus, host key capture, and backend availability are environment-dependent.

## Worker Handoffs

- `handoffs/root-orchestrator.md`
- `handoffs/keyboard-irq-agent.md`
- `handoffs/doom-port-agent.md`
- `handoffs/evaluator-agent.md`
- `handoffs/critic-agent.md`
- `handoffs/doc-agent.md`

## Verification Commands

```bash
bash -n evaluate.sh tests/interactive_input_test.sh tests/live_display_test.sh
./evaluate.sh interactive-input
./evaluate.sh all | tee artifacts/logs/all.log
git diff --check
```

## Automated Key Matrix

The evaluator verifies exact press/release ordering for:

- `up`: Doom key `0xAD`, Set 1 scancode `0x48`, extended `1`
- `down`: Doom key `0xAF`, Set 1 scancode `0x50`, extended `1`
- `left`: Doom key `0xAC`, Set 1 scancode `0x4B`, extended `1`
- `right`: Doom key `0xAE`, Set 1 scancode `0x4D`, extended `1`
- `space`: Doom key `0xA2`, Set 1 scancode `0x39`, extended `0`
- `control`: Doom key `0xA3`, Set 1 scancode `0x1D`, extended `0`
- `enter`: Doom key `0x0D`, Set 1 scancode `0x1C`, extended `0`
- `escape`: Doom key `0x1B`, Set 1 scancode `0x01`, extended `0`

## Artifact Index

- `artifacts/logs/interactive-input.log` -- primary serial proof containing `DOOM_KERNEL_INTERACTIVE_INPUT_READY`, ordered `DOOM_KEY_EVENT_FULL` pairs, and `DOOM_KERNEL_INTERACTIVE_INPUT_OK`.
- `artifacts/logs/interactive-input_build.log` -- build transcript for the dedicated interactive-input kernel and embedded Freedoom assets.
- `artifacts/logs/interactive-input_qemu.log` -- QEMU process stderr; normally only records cleanup termination after successful serial proof.
- `artifacts/logs/all.log` -- final full-regression closeout log captured by root.
