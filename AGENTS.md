# Project Instructions

## Scope

These instructions apply to the Hermes OS-Doom harness repository.

## Build And Verification

- Develop and verify from WSL/Linux.
- Use `./scripts/check_deps.sh` to confirm tool availability.
- Use `./evaluate.sh <target>` as the completion proof for each milestone.
- Current passing gates should remain green unless a task explicitly changes them:
  - `./evaluate.sh sanity`
  - `./evaluate.sh build`
  - `./evaluate.sh boot`
  - `./evaluate.sh display`
  - `./evaluate.sh input`
  - `./evaluate.sh timer`
  - `./evaluate.sh runtime`
  - `./evaluate.sh memory-map`
  - `./evaluate.sh memory-heap`
  - `./evaluate.sh paging`
  - `./evaluate.sh physical-allocator`
  - `./evaluate.sh persistent-save`
  - `./evaluate.sh file-layer`
  - `./evaluate.sh swarm-evidence`
  - `./evaluate.sh doom-init`
  - `./evaluate.sh doom-frame`
  - `./evaluate.sh doom-os-bridge`
  - `./evaluate.sh freedoom-host`
  - `./evaluate.sh freedoom-qemu`
  - `./evaluate.sh doom-kernel-compile`
  - `./evaluate.sh doom-kernel-link`
  - `./evaluate.sh doom-kernel-demo`
  - `./evaluate.sh doom-kernel-input`
  - `./evaluate.sh interactive-input`
  - `./evaluate.sh irq`
  - `./evaluate.sh irq-doom`
  - `./evaluate.sh playable`
  - `./evaluate.sh live-display`
  - `./evaluate.sh public-demo`
  - `./evaluate.sh video-capture-demo`
  - `./evaluate.sh real-agent-swarm-run`
  - `./evaluate.sh hardening`
  - `./evaluate.sh assert-panic`
  - `./evaluate.sh all`

## Architecture Habits

- Keep OS work milestone-gated and serial-log-verifiable.
- Prefer small freestanding C/ASM changes over broad rewrites.
- Do not add commercial Doom WAD files; use Freedoom or generated test WAD assets only.
- Keep WAD parsing and kernel compatibility libc behavior covered by `./evaluate.sh hardening` when changing those areas.
- Keep freestanding assert behavior covered by `./evaluate.sh assert-panic` when changing kernel compatibility headers or panic/abort diagnostics.
- For Hermes-style reproduction work, keep durable run/handoff records under `docs/agent-runs/` and generated run evidence under `artifacts/`.

## File Hygiene

- Keep shell scripts, assembly, linker scripts, Makefiles, and C sources LF-normalized for WSL/bash.
