# Google I/O Level OS-Doom Roadmap

Date: 2026-05-23

Status: planning document. The current repo already passes the serial-verified
OS-Doom demo gate; this roadmap defines what it would take to approach the
public Google I/O Antigravity OS/Doom demo level.

## Source Context

Google's public developer highlights describe Antigravity 2.0 as an
agent-first development platform, with new desktop, CLI, SDK, and Managed
Agents surfaces for orchestrating agentic development workflows:

- https://blog.google/innovation-and-ai/technology/developers-tools/google-io-2026-developer-highlights/
- https://developers.googleblog.com/all-the-news-from-the-google-io-2026-developer-keynote/

Third-party reports and community summaries claim the OS/Doom demonstration
used a much larger run, often citing roughly 93 parallel agents, about 12
hours, billions of tokens, and a live Doom/Freedoom outcome. Treat those
numbers as public-report targets, not as independently verified project facts:

- https://hyzenpro.com/blog/google-antigravity-2-review/
- https://cybernews.com/ai-news/google-io-2026-gemini-omni-antigravity-agentic-ai/

## Current Baseline

The repo currently proves a smaller, auditable reproduction:

```bash
./evaluate.sh all
```

Expected marker:

```text
ALL_PASS
```

Current strengths:

- QEMU boots a freestanding 32-bit toy OS.
- Serial, display, keyboard, timer, runtime, and heap smoke gates pass.
- Upstream `doomgeneric` is compiled, linked, and run with verified Freedoom data.
- Final `playable` gate injects input, advances real Doom/Freedoom frames, and
  emits serial proof markers.
- `artifacts/screenshots/demo.ppm`, `demo.png`, and `demo.html` provide a
  deterministic visible preview.
- `docs/agent-runs/` and `artifacts/agent_run_log.md` document the current
  Hermes-style reproduction process.

Current gaps against a Google-demo-level target:

- No live QEMU GUI Doom play path yet.
- Doom frames are previewed from a serial frame dump, not blitted to a real
  framebuffer for interactive display.
- Input is still automated through QEMU monitor injection, not a polished
  human-playable keyboard path.
- Timer and keyboard are polling-oriented, not IRQ-driven.
- The OS has no POSIX layer, process model, filesystem, networking, sound, or
  persistent save/config path.
- The agent workflow is documented and partially delegated, but not yet a large
  multi-agent run with measured parallel worker output, cost, and token usage.

## Target Claim

Do not claim "better than Google" unless the project can prove it with public,
repeatable evidence. The intended target claim after this roadmap is:

```text
This repo is an auditable, Hermes-orchestrated, multi-agent OS-Doom
reproduction that can build, boot, display, and interactively run
doomgeneric/Freedoom in QEMU, with replayable logs, agent handoffs, metrics,
and public demo artifacts.
```

## Principles

1. Keep every milestone executable through `./evaluate.sh <target>`.
2. Add visible/interactive features without weakening serial-log regressions.
3. Prefer one new gate per architectural boundary.
4. Treat Google-demo parity as a matrix: visual demo, interactivity, OS depth,
   orchestration scale, and reproducibility.
5. Record agent work as evidence, not decoration.

## Milestone Roadmap

### M9 - Live Doom Display

Goal: show real Doom/Freedoom frames in the QEMU display window, not only as a
serial-derived preview.

Status: implemented for the automated live-surface gate. The current QEMU
`-kernel` path does not provide Multiboot framebuffer metadata, so M9 uses a
VGA text color-cell live surface fallback while retaining the RGB framebuffer
blit path for bootloaders that provide framebuffer metadata.

Primary agents:

- `video_driver_agent`
- `doom_port_agent`
- `evaluator_agent`
- `critic_agent`

Likely files:

- `drivers/display.c`
- `drivers/display.h`
- `ports/doomgeneric/doom_os_glue.c`
- `ports/doomgeneric/doom_kernel_demo.c`
- `tests/live_display_test.sh`
- `evaluate.sh`
- `contracts/display.md`
- `contracts/doom.md`

Candidate implementation paths:

- VGA mode 13h-style linear 320x200 output if the boot path can enter or
  preserve a compatible graphics mode.
- Multiboot framebuffer request and RGB blit if QEMU/kernel setup can provide
  framebuffer metadata reliably.
- Keep serial frame checksums as the oracle even after live display exists.

Gate:

```bash
./evaluate.sh live-display
```

Acceptance:

- QEMU boots a kernel that calls real upstream `DG_DrawFrame()`.
- The latest Doom frame is copied to a visible QEMU display surface.
- Serial log still emits `DOOM_KERNEL_FRAME_CHECKSUM`.
- Test captures or verifies a live-display artifact without manual guessing.
- Existing `./evaluate.sh all` remains green.

Implemented evidence:

- Gate: `./evaluate.sh live-display`
- Artifacts: `artifacts/screenshots/live-display.ppm`,
  `artifacts/screenshots/live-display.png`, and
  `artifacts/screenshots/live-display.html`
- Serial markers: `DISPLAY_LIVE_SURFACE_OK`,
  `LIVE_DISPLAY_FRAME_CHECKSUM`, `DOOM_KERNEL_LIVE_DISPLAY_OK`, and
  `DOOM_KERNEL_DEMO_OK`

Risks:

- VGA/framebuffer setup can destabilize the simple Multiboot `-kernel` boot.
- Pixel format mismatches can create false visual failures.
- A GUI-only proof is weaker than serial verification, so keep both.

### M10 - Human-Playable Keyboard Input

Goal: make QEMU window keyboard input control Doom in a usable way.

Status: implemented for the automated interactive-input gate. The proof is
still polling PS/2 Set 1 input, not IRQ-backed keyboard delivery.

Primary agents:

- `keyboard_irq_agent`
- `doom_port_agent`
- `evaluator_agent`

Likely files:

- `drivers/keyboard.c`
- `drivers/keyboard.h`
- `ports/doomgeneric/doom_os_glue.c`
- `tests/interactive_input_test.sh`
- `evaluate.sh`
- `contracts/input.md`

Gate:

```bash
./evaluate.sh interactive-input
```

Acceptance:

- Arrow, space, enter, escape, control, and release events map to Doom keys.
- Press and release ordering is stable.
- Automated QEMU injection remains available for CI-like verification.
- A documented manual command lets a human play in the QEMU window.

Risks:

- Manual play is hard to verify deterministically.
- QEMU monitor injection and real keyboard events may produce different
  scancode timing.

Implemented evidence:

- Gate: `./evaluate.sh interactive-input`
- Serial markers: `DOOM_KEY_EVENT_FULL`,
  `DOOM_KERNEL_INTERACTIVE_INPUT_EVENTS=0x00000010`,
  `DOOM_KERNEL_INTERACTIVE_INPUT_OK`, and
  `DOOM_KERNEL_INTERACTIVE_INPUT_CONTINUE`
- Manual smoke command: documented in `README.md` and `make interactive-demo`

### M11 - Interrupt-Driven Kernel Core

Goal: replace polling-oriented timer/keyboard behavior with IDT/PIC/IRQ-backed
event flow.

Primary agents:

- `kernel_agent`
- `timer_irq_agent`
- `keyboard_irq_agent`
- `evaluator_agent`
- `critic_agent`

Likely files:

- `kernel/entry.S`
- `kernel/kernel.c`
- `kernel/interrupts.c`
- `kernel/interrupts.h`
- `drivers/timer.c`
- `drivers/keyboard.c`
- `tests/irq_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh irq
```

Acceptance:

- IDT is installed.
- PIC is remapped or explicitly handled.
- PIT IRQ increments time without busy polling.
- Keyboard IRQ queues scancodes.
- Doom tick/input paths can use the IRQ-backed surfaces.
- Existing polling tests either remain green or are replaced by stricter IRQ
  equivalents with documented migration.

Risks:

- Interrupt bugs can cause silent hangs; serial panic markers are mandatory.
- IRQ work should land before filesystem/process expansion.

### M12 - OS Depth: Memory, Files, Saves

Goal: broaden the OS surface beyond the minimal Doom harness.

Primary agents:

- `memory_agent`
- `filesystem_agent`
- `doom_port_agent`
- `hardening_agent`

Likely files:

- `runtime/malloc.c`
- `runtime/runtime.h`
- `kernel/memory_map.*`
- `kernel/paging.*`
- `fs/*`
- `ports/doomgeneric/kernel_compat/libc.c`
- `ports/doomgeneric/kernel_compat/w_file_embedded.c`
- `tests/filesystem_test.sh`
- `tests/savegame_test.sh`

Gates:

```bash
./evaluate.sh memory-map
./evaluate.sh paging
./evaluate.sh filesystem
./evaluate.sh savegame
```

Acceptance:

- Kernel parses an authoritative memory map or documents the fallback.
- Heap moves beyond one-way bump allocation for long-running Doom sessions.
- A simple VFS/initramfs or embedded file table can serve WAD/config data.
- Save/config writes have a deterministic test double if real disk writes are
  not yet supported.
- Hardening tests cover malformed WAD and file-boundary behavior.

Risks:

- Filesystem work can become a rabbit hole. Keep the first version tiny and
  test-oriented.
- Paging changes can destabilize all existing gates; land behind narrow gates.

### M13 - Real Hermes Swarm Run

Goal: run the next expansion as a measurable multi-agent effort, not a
single-agent implementation with retroactive docs.

Primary agents:

- `root_orchestrator`
- `planner_agent`
- `video_driver_agent`
- `keyboard_irq_agent`
- `timer_irq_agent`
- `memory_agent`
- `filesystem_agent`
- `doom_port_agent`
- `evaluator_agent`
- `critic_agent`
- `doc_agent`

Required records:

- `docs/agent-runs/<date>-google-level/README.md`
- `docs/agent-runs/<date>-google-level/handoffs/*.md`
- `artifacts/agent_run_log.md`
- `artifacts/agent_metrics.json`

Gate:

```bash
./evaluate.sh swarm-evidence
```

Acceptance:

- Every worker has a bounded prompt/task file.
- Every worker has an owner, file scope, commands run, and handoff.
- Root orchestrator records integration decisions and rejected alternatives.
- Metrics include agent count, elapsed time, model/tool surface, commands,
  pass/fail state, and human interventions.
- Token/cost metrics are recorded when available, and marked unavailable when
  not.

Risks:

- Fake orchestration is worse than no orchestration. Record only actual agent
  work.
- Shared files such as `evaluate.sh`, `Makefile`, and `ports/doomgeneric/*`
  need explicit ownership windows.

### M14 - Public Demo Package

Goal: package the project so another developer can reproduce the demo and see
the result with minimal interpretation.

Primary agents:

- `demo_capture_agent`
- `doc_agent`
- `evaluator_agent`
- `release_agent`

Likely files:

- `README.md`
- `docs/setup.md`
- `docs/demo.md`
- `scripts/run_public_demo.sh`
- `scripts/capture_demo.sh`
- `tests/public_demo_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh public-demo
```

Acceptance:

- One command builds, boots, runs, and captures the demo evidence.
- Demo output includes log, still image, optional GIF/video, final report, and
  exact QEMU command.
- No commercial WADs or large generated assets are committed.
- Fresh-clone setup instructions are tested from WSL/Linux.

Risks:

- Video/GIF capture often requires extra packages. Keep optional dependencies
  isolated and documented.
- Public claims must separate verified repo facts from public reports about
  Google's private demo.

## Execution Strategy

Recommended order:

```text
M9 live-display
M10 interactive-input
M11 irq
M12 memory/files/save
M13 swarm-evidence
M14 public-demo
```

Why this order:

- Live display is the largest visible gap.
- Interactive input advances the "human can play Doom" story while keeping automated proof scoped to QEMU-injected polling input.
- IRQ work makes the OS feel less like a polling harness.
- Memory/files/save deepen the OS claim after the visual demo is credible.
- Swarm evidence should be generated by real upcoming work, not retrofitted.
- Public packaging comes last so it reflects the actual final behavior.

## Definition Of Done

The project approaches Google-demo-level only when all of these are true:

- `./evaluate.sh all` passes.
- `./evaluate.sh live-display` passes.
- `./evaluate.sh interactive-input` passes.
- `./evaluate.sh irq` passes.
- `./evaluate.sh public-demo` passes.
- QEMU can show Doom/Freedoom frames in a visible display path.
- A human-playable command is documented and tested at least manually.
- Agent run records show real multi-agent execution with bounded ownership.
- Public docs state exact limits and do not claim private Google internals.
