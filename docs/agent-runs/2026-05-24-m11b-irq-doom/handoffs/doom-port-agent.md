# doom-port-agent Handoff

Task: add a Doom smoke mode that uses IRQ-backed timer/input APIs.

Files inspected:

- `ports/doomgeneric/doom_os_glue.c`
- `ports/doomgeneric/doom_kernel_demo.c`
- `ports/doomgeneric/doom_port.h`
- `contracts/doom.md`

Implemented path:

- `DOOM_PORT_KERNEL_IRQ_RUNTIME` switches the kernel Doom glue from polling timer/keyboard functions to the IRQ runtime API.
- `record_key_event()` still emits legacy `DOOM_KEY_EVENT_FULL` and additionally emits `DOOM_IRQ_KEY_EVENT_FULL` in the IRQ path.
- `DOOM_KERNEL_IRQ_SMOKE` starts IRQ runtime, proves timer tick progress, waits for a QEMU-injected key through Doom ticks, and emits `DOOM_IRQ_OK`.

Verification expected:

- `DOOM_KERNEL_CREATE_OK`
- `DOOM_KERNEL_FRAME_CHECKSUM=...`
- `DOOM_IRQ_KEY_EVENT_FULL ...`
- `DOOM_KERNEL_DEMO_OK`

Risk:

The IRQ path is compile-time gated. Do not describe default `playable` or `live-display` behavior as IRQ-backed.
