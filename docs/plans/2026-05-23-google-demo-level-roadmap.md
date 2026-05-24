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
- `live-display`, `interactive-input`, `irq`, and `irq-doom` gates now cover
  the first visible surface, multi-key input, interrupt-delivery groundwork,
  and a dedicated IRQ-backed Doom input/timer smoke slice.
- `memory-map` covers the first M12 OS-depth slice by parsing QEMU's Multiboot
  memory map in a dedicated serial-verified gate.
- `memory-heap` covers the next M12 slice by selecting a bounded heap region
  from the Multiboot usable map and initializing the existing bump allocator
  there in a dedicated sidecar kernel.
- `file-layer` covers the next M12 slice by routing embedded config reads and
  volatile save-file writes through the kernel compatibility stdio/stat/access
  APIs without claiming persistent storage.
- `artifacts/screenshots/demo.ppm`, `demo.png`, and `demo.html` provide a
  deterministic visible preview.
- `docs/agent-runs/` and `artifacts/agent_run_log.md` document the current
  Hermes-style reproduction process.

Current gaps against a Google-demo-level target:

- The automated live-display proof uses a QEMU-visible fallback surface in this
  `-kernel` environment, not a polished GUI play path.
- Input is still automated through QEMU monitor injection for gates; the manual
  windowed command remains environment-dependent.
- The broader playable/live-display Doom paths are still polling-oriented;
  M11b proves IRQ-backed timer/input only in a dedicated compile-time smoke
  path.
- The OS has no POSIX layer, process model, filesystem, networking, sound, or
  Doom-integrated persistent save/config path.
- The agent workflow is documented and partially delegated, but not yet a large
  multi-agent run with measured parallel worker output, cost, and token usage.

Current parity audit:

```bash
./evaluate.sh google-parity-audit
```

Current score after M15f real-agent evidence: `94/100`, with
`parity_achieved=true` for the repository-defined evaluator threshold.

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

Status: complete for sidecar IRQ groundwork smoke.

Goal: establish IDT/PIC/IRQ-backed timer and keyboard delivery without destabilizing the existing polling Doom path.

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
- `kernel/interrupts.S`
- `tests/irq_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh irq
```

Acceptance:

- IDT is installed.
- PIC is remapped and only IRQ0/IRQ1 are unmasked during the smoke.
- PIT IRQ0 increments an interrupt-side counter and sends EOIs.
- Keyboard IRQ1 queues QEMU-injected Set 1 make/break scancodes and sends EOIs.
- Existing polling/Doom tests remain green.
- Doom tick/input migration is explicitly deferred to a later gate.

Result:

- Gate: `./evaluate.sh irq`
- Serial markers: `IDT_LOAD_OK`, `PIC_REMAP_OK`,
  `PIT_IRQ_TICKS=...`, `KEYBOARD_IRQ_SCANCODE=0x0000001E`,
  `KEYBOARD_IRQ_SCANCODE=0x0000009E`, `PIC_EOI_TIMER_OK`,
  `PIC_EOI_KEYBOARD_OK`, `IRQ_SMOKE_OK`, and `IRQ_OK`

Risks:

- Interrupt bugs can cause silent hangs; serial panic markers are mandatory.
- IRQ work should land before filesystem/process expansion.

### M11b - IRQ-backed Doom Input/Timer Smoke

Status: complete for a dedicated compile-time Doom smoke path.

Goal: prove that the IRQ groundwork can feed Doom's timer and input API surface
without replacing the broader playable/live-display polling paths.

Primary agents:

- `root_orchestrator`
- `kernel_irq_agent`
- `timer_irq_agent`
- `keyboard_irq_agent`
- `doom_port_agent`
- `evaluator_agent`
- `critic_agent`
- `doc_agent`

Likely files:

- `kernel/interrupts.c`
- `kernel/interrupts.h`
- `kernel/kernel.c`
- `ports/doomgeneric/doom_os_glue.c`
- `ports/doomgeneric/doom_kernel_demo.c`
- `tests/irq_doom_test.sh`
- `evaluate.sh`
- `Makefile`

Gate:

```bash
./evaluate.sh irq-doom
```

Acceptance:

- Dedicated Doom smoke build starts IDT/PIC/PIT/keyboard IRQ runtime.
- `DG_GetTicksMs` and `DG_SleepMs` read the PIT IRQ0-backed counter in that
  build.
- QEMU monitor `sendkey up 80` reaches Doom through the keyboard IRQ1 queue.
- Serial log includes `DOOM_IRQ_TIMER_TICKS=...`,
  `DOOM_IRQ_KEY_EVENT_FULL ...`, `DOOM_IRQ_INPUT_OK`, and `DOOM_IRQ_OK`.
- Existing `irq`, polling input, playable, live-display, hardening, and
  assert/panic gates remain green.

Result:

- Gate: `./evaluate.sh irq-doom`
- Serial markers: `DOOM_IRQ_SMOKE_START`, `DOOM_IRQ_TIMER_READY`,
  `DOOM_IRQ_TIMER_TICKS=...`, `DOOM_IRQ_INPUT_READY`,
  `DOOM_IRQ_KEY_EVENT_FULL ...`, `DOOM_IRQ_INPUT_OK`, and `DOOM_IRQ_OK`

Risks:

- This is not a claim that the full playable loop has migrated to IRQ-backed
  input/timer.
- IRQ queue behavior is still smoke-oriented and should be hardened before it
  becomes the default input path.

### M12 - OS Depth: Memory, Files, Saves

Goal: broaden the OS surface beyond the minimal Doom harness.

Status: started. M12a memory-map, M12b memory-map-backed heap initialization,
and M12c embedded config / volatile save-file test double are complete as
dedicated sidecar gates; paging and persistent filesystem work remain separate
future slices.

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
./evaluate.sh memory-heap
./evaluate.sh file-layer
./evaluate.sh paging
./evaluate.sh filesystem
./evaluate.sh savegame
```

Implemented M12a evidence:

- Gate: `./evaluate.sh memory-map`
- Serial markers: `MEMORY_MAP_SMOKE_START`, `MEMORY_MAP_SOURCE=MULTIBOOT`,
  `MEMORY_MAP_ENTRY ...`, `MEMORY_MAP_ENTRY_COUNT=0x00000007`,
  `MEMORY_MAP_AVAILABLE_COUNT=0x00000002`,
  `MEMORY_MAP_KERNEL_RESERVED_OK`, and `MEMORY_MAP_OK`

Implemented M12b evidence:

- Gate: `./evaluate.sh memory-heap`
- Serial markers: `MEMORY_HEAP_SMOKE_START`,
  `MEMORY_HEAP_SOURCE=MULTIBOOT`, `MEMORY_HEAP_KERNEL_END=...`,
  `MEMORY_HEAP_BASE=...`, `MEMORY_HEAP_SIZE=0x00010000`,
  `MEMORY_HEAP_ALIGNED_OK`, `MEMORY_HEAP_OOM_OK`, and `MEMORY_HEAP_OK`
- Claim boundary: this initializes the existing bump allocator from a selected
  usable region only; it is not paging, a physical page allocator, free-list
  reuse, or filesystem/save persistence.

Implemented M12c evidence:

- Gate: `./evaluate.sh file-layer`
- Serial markers: `FILE_LAYER_SMOKE_START`, `FILE_LAYER_CONFIG_OPEN_OK`,
  `FILE_LAYER_CONFIG_BYTES=...`, `FILE_LAYER_SAVE_WRITE_BYTES=0x0000000C`,
  `FILE_LAYER_SAVE_READBACK_OK`, `FILE_LAYER_VOLATILE_ONLY`, and
  `FILE_LAYER_OK`
- Claim boundary: this is an embedded/volatile test double only; it does not
  persist data across boots and is not a block device or production filesystem.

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

Status: completed conservatively as an actual-records-only evidence gate. The
repository does not claim that a new Hermes swarm ran for M12b/M12c; it verifies
the durable M12a Hermes handoff package, the Codex goal executor records for
M12b/M12c, generated evidence artifacts, and explicit `metrics_unavailable`
fields where token/cost data is not exported.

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

Implemented M13 evidence:

- Gate: `./evaluate.sh swarm-evidence`
- Generated artifacts: `artifacts/agent_run_log.md`,
  `artifacts/agent_metrics.json`, and `artifacts/logs/swarm-evidence.log`
- Success markers: `SWARM_EVIDENCE_MODE=actual-records-only`,
  `SWARM_EVIDENCE_HANDOFFS_OK`, and `SWARM_EVIDENCE_OK`
- Claim boundary: actual records only; no fabricated worker count, no fabricated
  cost/token metrics, and no Google-demo parity claim.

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

Status: complete as a conservative one-command public demo package over the
verified `playable` and `live-display` gates.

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

Implemented M14 evidence:

- One-command demo: `./scripts/run_public_demo.sh`
- Gate: `./evaluate.sh public-demo`
- Generated report: `artifacts/public_demo_report.md`
- Success marker: `PUBLIC_DEMO_OK`
- Claim boundary: QEMU/Freedoom toy OS demo harness only; no Google-demo
  parity, production OS, persistent storage, sound, networking, or commercial
  Doom asset claims.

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

### M15 - Google-demo Parity Audit and OS-depth Sidecars

Goal: convert the "same or better than Google I/O" ambition into a measurable
public audit, then raise the score with isolated gates.

Status: complete for the repository-defined parity threshold. M15a parity audit,
M15b paging sidecar, M15c physical allocator sidecar, M15d persistent save
sidecar, M15e video capture, and M15f real-agent evidence are complete.

Gates:

```bash
./evaluate.sh google-parity-audit
./evaluate.sh paging
./evaluate.sh physical-allocator
./evaluate.sh persistent-save
./evaluate.sh video-capture-demo
./evaluate.sh real-agent-swarm-run
```

Implemented evidence:

- `artifacts/google_parity_report.md`
- `artifacts/google_parity_score.json`
- `artifacts/logs/google-parity-audit.log`
- `artifacts/logs/paging.log`
- `artifacts/logs/physical-allocator.log`
- `artifacts/logs/persistent-save.log`
- `artifacts/videos/demo.gif`
- `artifacts/video_capture_report.md`
- `artifacts/real_agent_swarm_run.md`
- `artifacts/real_agent_swarm_metrics.json`

Current score:

```text
94/100
parity_achieved: true
```

Remaining caveats:

- no Google-scale 93-agent count claim
- no exact per-agent token/cost export
- no production OS claim
- no real-hardware or polished live-stage video proof

## Execution Strategy

Recommended order:

```text
M9 live-display
M10 interactive-input
M11 irq
M11b irq-doom
M12 memory/files/save
M13 swarm-evidence
M14 public-demo
```

Why this order:

- Live display is the largest visible gap.
- Interactive input advances the "human can play Doom" story while keeping automated proof scoped to QEMU-injected polling input.
- IRQ work makes the OS feel less like a polling harness.
- IRQ-backed Doom smoke connects that IRQ groundwork to the Doom API surface
  without destabilizing the broader playable gates.
- Memory/files/save deepen the OS claim after the visual demo is credible.
- Swarm evidence should be generated by real upcoming work, not retrofitted.
- Public packaging comes last so it reflects the actual final behavior.

## Definition Of Done

The project approaches Google-demo-level only when all of these are true:

- `./evaluate.sh all` passes.
- `./evaluate.sh live-display` passes.
- `./evaluate.sh interactive-input` passes.
- `./evaluate.sh irq` passes.
- `./evaluate.sh irq-doom` passes.
- `./evaluate.sh public-demo` passes.
- QEMU can show Doom/Freedoom frames in a visible display path.
- A human-playable command is documented and tested at least manually.
- Agent run records show real multi-agent execution with bounded ownership.
- Public docs state exact limits and do not claim private Google internals.
