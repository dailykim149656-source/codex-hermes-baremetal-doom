# Architecture

## Goal

Build a minimal QEMU-bootable toy OS and gradually add the facilities needed to run a Doom-compatible demo through `doomgeneric`.

## Operating principle

This repository is intentionally contract-first and evaluator-first:

1. Keep module boundaries explicit in `contracts/*.md`.
2. Treat `evaluate.sh <target>` as the only completion proof.
3. Prefer small, serial-log-verifiable milestones over large unverified rewrites.
4. Keep Doom as the final pressure test, not the first implementation target.

## High-level components

```text
Hermes Root Agent
  |-- boot_agent       -> boot protocol, linker, kernel entry
  |-- kernel_agent     -> kernel core and panic/serial facilities
  |-- display_agent    -> VGA/framebuffer and Doom draw bridge
  |-- input_agent      -> keyboard/scancode and Doom key events
  |-- timer_agent      -> PIT/ticks/sleep and Doom tick bridge
  |-- memory_agent     -> freestanding runtime allocation
  |-- doom_port_agent  -> doomgeneric integration and WAD loading
  |-- evaluator_agent  -> evaluate.sh, QEMU options, logs
  |-- critic_agent     -> failure analysis and scoped next actions
```

## Initial technical direction

- Target emulator: QEMU x86_64
- Boot path: GRUB or Limine, to be decided during Milestone 1
- Kernel language: freestanding C with small assembly entrypoints
- Test signal: serial log first, graphical checks later
- Game engine: `doomgeneric`
- Game data: Freedoom or generated test WAD only; no commercial Doom WAD

## Current milestone

Milestone 0: repository scaffold and sanity evaluation.
