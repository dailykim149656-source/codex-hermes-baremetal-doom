# root_orchestrator Handoff - M11 IRQ

## Role

Codex acted as root orchestrator and final evaluator. Hermes-style work was split into bounded sidecar audits for IRQ design, evaluator timing, and risk review, then integrated into one narrow implementation.

## Files changed

- `kernel/interrupts.c`, `kernel/interrupts.h`, `kernel/interrupts.S`
- `kernel/kernel.c`
- `tests/irq_test.sh`
- `tests/doom_kernel_compile_test.sh`
- `evaluate.sh`, `Makefile`
- `contracts/interrupts.md`, `contracts/input.md`, `contracts/timer.md`
- `README.md`, `architecture.md`, `progress.md`
- `docs/agent-runs/2026-05-23-m11-irq/**`
- `.omx/changelog.md`

## Scope decision

M11 uses a dedicated `IRQ_SMOKE` sidecar kernel. The regular Doom/input/timer path remains polling-based so M10, playable, live-display, hardening, and assert/panic gates keep their existing contracts.

## Verification

- `bash -n evaluate.sh tests/irq_test.sh`
- `./evaluate.sh irq`
- Final closeout requires `./evaluate.sh all` and `git diff --check`.

## Evidence

- Serial proof: `artifacts/logs/irq.log`
- Build log: `artifacts/logs/irq_build.log`
- QEMU stderr: `artifacts/logs/irq_qemu.log`

## Remaining risk

This proves IDT/PIC/PIT/keyboard IRQ delivery, not that the Doom loop has migrated to IRQ-backed tick/input APIs. That migration belongs to a later dedicated gate.
