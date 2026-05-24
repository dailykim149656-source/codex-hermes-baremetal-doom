# root-orchestrator Handoff

Task: integrate M11b while preserving the current M11/all baseline and keeping the claim narrow.

Files inspected:

- `kernel/interrupts.c`, `kernel/interrupts.h`, `kernel/kernel.c`
- `ports/doomgeneric/doom_os_glue.c`, `ports/doomgeneric/doom_kernel_demo.c`
- `tests/irq_test.sh`, `tests/doom_kernel_input_test.sh`, `tests/interactive_input_test.sh`
- `evaluate.sh`, `Makefile`, `contracts/*.md`, `progress.md`

Decisions:

- Keep M11 `IRQ_SMOKE` as a sidecar proof.
- Add M11b as a new compile-time path instead of replacing polling input/timer globally.
- Use `DOOM_PORT_KERNEL_IRQ_RUNTIME` for Doom glue and `DOOM_KERNEL_IRQ_SMOKE` for the dedicated kernel demo block.
- Skip the pre-Doom bridge smoke only in the `DOOM_KERNEL_IRQ_SMOKE` kernel build, because the IRQ-backed glue requires IRQ runtime initialization before `DG_SleepMs`.

Verification expected:

- `./evaluate.sh irq-doom`
- `./evaluate.sh irq`
- `./evaluate.sh all`
- `git diff --check`
- tracked-file commercial WAD check

Risk:

This proves only the dedicated M11b smoke path, not a full playable-loop migration.
