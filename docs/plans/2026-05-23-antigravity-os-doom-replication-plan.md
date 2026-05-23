# Antigravity OS/Doom Replication Plan for Hermes + Codex

> **For Hermes:** Use subagent-driven-development/Codex delegation task-by-task. Treat every milestone as complete only when `./evaluate.sh <target>` passes and artifacts are recorded.

**Goal:** Recreate the Google I/O Antigravity/Gemini OS-to-Doom demo pattern with Codex as the coding worker and Hermes Agent as the orchestrator/evaluator.

**Architecture:** Build a minimal QEMU-bootable x86 OS in small verifier-first slices, then use Doom/Freedoom as the final integration pressure test. Hermes owns planning, contracts, scope control, logs, and acceptance; Codex workers implement narrow code tasks in isolated worktrees or tightly scoped prompts.

**Tech Stack:** WSL/Linux, Make, GCC/binutils, QEMU, freestanding C/ASM, serial logs, VGA/framebuffer, PS/2 keyboard, PIT/timer, bump allocator, doomgeneric, Freedoom/test WAD, Hermes Agent, Codex CLI or Hermes subagents.

---

## 0. Web Research Summary

Sources checked on 2026-05-23:

- Google official developer highlights page: `https://blog.google/innovation-and-ai/technology/developers-tools/google-io-2026-developer-highlights/`
- Digit report: `https://www.digit.in/news/general/google-io-2026-google-claims-antigravity-20-created-an-operating-system-in-12-hours-brings-vibe-coding-to-android.html`
- India Today report: `https://www.indiatoday.in/technology/news/story/google-io-2026-antigravity-2-0-builds-os-core-in-12-hours-gemini-3-5-debuts-2914194-2026-05-19`
- AI2Work analysis: `https://ai2.work/blog/antigravity-2-0-builds-a-working-os-in-12-hours-as-google-takes-on-cursor-and`
- CNET/Yahoo commentary: `https://tech.yahoo.com/ai/gemini/articles/dear-google-please-dont-ever-151100347.html`

Extracted pattern, with caution that the exact internals of Google's demo are not independently reproducible from public reports:

1. Google/Antigravity reportedly used many parallel AI sub-agents, with reports citing roughly 93 agents, 12 hours, billions of tokens, and sub-$1k token cost.
2. Doom/Freedoom was used as a QA/integration pressure test rather than as the first target.
3. The live failure point was missing video/keyboard drivers; the agent platform generated missing drivers, then launched Freedoom.
4. The important idea is not “one model writes an OS”; it is an agentic workflow: task decomposition, parallel workers, live debugging, and executable environment feedback.
5. For this repo, the comparable claim should be narrower and verifiable: “Hermes orchestrated Codex/subagents through staged QEMU gates until a toy OS could boot and eventually run doomgeneric/Freedoom.”

---

## 1. Updated Product Positioning

Replace vague “AI builds an OS” positioning with:

```text
This project is a reproducible Hermes + Codex attempt to recreate the agentic workflow pattern behind Google I/O's Antigravity OS/Doom demo: many narrow coding agents, strict module contracts, QEMU feedback, and Doom/Freedoom as the final integration test.
```

Non-goals remain important:

- Not a production OS.
- Not a POSIX OS.
- Not a claim that Codex/Hermes magically solve OS development.
- Not a benchmark unless we record every prompt, command, elapsed time, token/cost estimate, and failure.

---

## 2. Critical Strategy Change

The current PRD is directionally right, but the workflow should be adjusted to match the public Antigravity pattern:

### Old default

```text
Implement OS modules linearly, eventually run Doom.
```

### Updated default

```text
Use Doom/Freedoom requirements as a dependency graph, but implement verifier gates from the bottom up:
boot -> serial -> text/display -> keyboard -> timer -> heap/runtime -> framebuffer -> doomgeneric init -> first frame -> playable loop.
```

Doom should appear early in planning as the acceptance harness, but late in implementation.

---

## 3. Agent Operating Model

### Hermes Root Agent

Responsibilities:

1. Maintain the milestone graph.
2. Create one task per module/gate.
3. Dispatch Codex or Hermes subagents only with exact file scope.
4. Reject work without `evaluate.sh` proof.
5. Keep `progress.md`, `failure_log.md`, and `artifacts/test_report.md` current.
6. Run critic review after failed gates.
7. Prevent broad rewrites.

### Codex Worker

Use Codex for implementation-heavy subtasks:

```bash
codex exec --full-auto '<scoped task prompt>'
```

Rules:

- Work in the git repo or a git worktree.
- Modify only listed files.
- Run the exact target gate before reporting done.
- If blocked by missing system packages, report the package names and exact command rather than inventing a workaround.

### Critic Worker

Use Hermes subagent or Codex review mode only after a failed gate:

Input:

- `artifacts/logs/*.log`
- current git diff
- relevant contract
- exact command that failed

Output:

- facts from logs
- 1-3 hypotheses
- smallest next fix
- module owner

---

## 4. Milestone Gates

### M0 — Scaffold and sanity

Current status: complete.

Gate:

```bash
./evaluate.sh sanity
```

Expected:

```text
SANITY_OK
```

Follow-up cleanup:

- Decide whether to keep `PRD.txt`; it currently duplicates `PRD.md` with CRLF line endings.
- Align `memory` vs `runtime` naming.

---

### M1 — Bootable kernel with serial marker

Goal: QEMU boots a minimal kernel and serial log contains `KERNEL_START` and `BOOT_OK`.

Files:

- Create/modify: `kernel/entry.S`
- Create: `kernel/kernel.c`
- Create: `kernel/serial.c`
- Create: `kernel/serial.h`
- Create: `linker.ld`
- Modify: `Makefile`
- Modify: `evaluate.sh`
- Test: `tests/boot_test.sh`

Recommended first implementation path:

- Use QEMU `-kernel build/kernel.elf` for the earliest smoke test.
- Avoid GRUB/Limine until after the serial boot gate is stable.
- Compile a 32-bit Multiboot-compatible freestanding ELF if host GCC supports `-m32`; otherwise switch to a 64-bit direct boot path or install the required multilib/cross toolchain.

Gate commands:

```bash
./evaluate.sh sanity
./evaluate.sh build
./evaluate.sh boot
```

Expected:

```text
BUILD_OK
BOOT_OK
```

Artifact requirements:

```text
build/kernel.elf
build/kernel.bin
artifacts/logs/build.log
artifacts/logs/boot.log
```

If QEMU is missing, `./evaluate.sh boot` should fail clearly with `QEMU_MISSING` and exit code `4`, not with a shell traceback.

---

### M2 — Display/video driver smoke test

Goal: implement a minimal visible output path before Doom.

Two acceptable phases:

1. VGA text mode smoke: write text/color cells and serial `DISPLAY_OK`.
2. Framebuffer/pixel API smoke: draw deterministic pattern and record checksum.

Files:

- `drivers/display.c`
- `drivers/display.h`
- `kernel/kernel.c`
- `tests/display_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh display
```

Expected:

```text
DISPLAY_OK
```

Reasoning from web research: public reports say the Antigravity demo had to add video drivers to make Doom/Freedoom work. Therefore display should be treated as an explicit high-risk milestone, not hidden inside Doom integration.

---

### M3 — Keyboard/input smoke test

Goal: make keyboard input observable and later bridgeable to Doom key events.

Files:

- `drivers/keyboard.c`
- `drivers/keyboard.h`
- `ports/doomgeneric/doom_os_glue_input.c` later, not in the first smoke test
- `tests/input_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh input
```

Expected:

```text
INPUT_OK
```

Recommended scope:

- Start with PS/2 scancode set 1.
- Test with QEMU monitor/input injection if available.
- Log key events to serial.

Reasoning from web research: missing keyboard drivers were reportedly the live Doom blocker, so this project should make keyboard its own gate before Doom.

---

### M4 — Timer and sleep

Goal: PIT or equivalent tick source supports Doom's timing functions.

Files:

- `drivers/timer.c`
- `drivers/timer.h`
- `tests/timer_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh timer
```

Expected:

```text
TIMER_OK
```

Minimum API:

```c
void timer_init(void);
uint32_t timer_ticks_ms(void);
void timer_sleep_ms(uint32_t ms);
```

---

### M5 — Runtime and heap

Goal: provide the freestanding C subset needed by the kernel and doomgeneric.

Files:

- `runtime/string.c`
- `runtime/memory.c`
- `runtime/malloc.c`
- `runtime/runtime.h`
- `tests/runtime_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh runtime
```

Expected:

```text
RUNTIME_OK
```

Minimum API:

```c
void *memcpy(void *dst, const void *src, size_t n);
void *memset(void *dst, int value, size_t n);
int memcmp(const void *a, const void *b, size_t n);
size_t strlen(const char *s);
void memory_init(void *start, size_t size);
void *kmalloc(size_t size);
void kfree(void *ptr); /* no-op acceptable for MVP if documented */
```

---

### M6 — doomgeneric import and host compile smoke

Goal: integrate doomgeneric without yet requiring OS framebuffer success.

Files:

- `ports/doomgeneric/`
- `ports/doomgeneric/doom_os_glue.c`
- `ports/doomgeneric/wad_loader.c`
- `tests/doom_host_compile_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh doom-init
```

Expected first version:

```text
DOOM_INIT_OK
```

Important:

- Use Freedoom or tiny generated test WAD only.
- Never commit commercial WADs.
- Sound is no-op.

---

### M7 — First Doom frame

Goal: render one deterministic Doom frame to framebuffer or offscreen buffer and prove it by checksum/log marker.

Files:

- `ports/doomgeneric/doom_os_glue.c`
- `drivers/display.c`
- `tests/doom_frame_test.sh`
- `evaluate.sh`

Gate:

```bash
./evaluate.sh doom-frame
```

Expected:

```text
DOOM_FRAME_1_OK
```

Artifacts:

```text
artifacts/logs/doom-frame.log
artifacts/screenshots/doom-frame.ppm or .png
```

---

### M8 — Playable demo

Goal: keyboard input maps to Doom and the QEMU demo is playable enough to be serial-verified with sustained frame/key progress.

Current sub-gates completed for the final playable gate:

```bash
./evaluate.sh freedoom-host
./evaluate.sh freedoom-qemu
./evaluate.sh doom-kernel-compile
./evaluate.sh doom-kernel-link
./evaluate.sh doom-kernel-demo
./evaluate.sh doom-kernel-input
./evaluate.sh playable
```

These prove host-side full-engine/Freedoom startup, QEMU-side embedded WAD ownership, upstream source compile viability for the freestanding kernel target, full-engine object linkability inside a QEMU-booted kernel, real upstream Doom/Freedoom frame execution inside QEMU, PS/2-to-Doom key event delivery, and the final sustained playable smoke with generated demo artifacts.

Gate:

```bash
./evaluate.sh all
```

Expected:

```text
ALL_PASS
```

Artifacts:

```text
artifacts/final_report.md
artifacts/demo_commands.md
artifacts/test_report.md
artifacts/screenshots/demo.ppm
artifacts/screenshots/demo.png
artifacts/screenshots/demo.html
```

---

## 5. Immediate Next Tasks

### Task 1: Finish M1 boot slice

**Objective:** Convert the current repo from scaffold-only to a bootable minimal kernel.

**Files:**

- Continue: `tests/boot_test.sh` — already started as a failing test.
- Continue: `kernel/entry.S` — already started but not yet wired into a build.
- Create: `kernel/kernel.c`
- Create: `kernel/serial.c`
- Create: `kernel/serial.h`
- Create: `linker.ld`
- Modify: `Makefile`
- Modify: `evaluate.sh`

**Commands:**

```bash
./evaluate.sh sanity
./evaluate.sh build
./evaluate.sh boot
```

**Expected after implementation:**

```text
SANITY_OK
BUILD_OK
BOOT_OK
```

**Known environment issue:** current WSL environment did not have `qemu-system-x86_64` available when checked. `boot` should therefore either run if QEMU is installed, or fail cleanly with `QEMU_MISSING` and instructions.

---

### Task 2: Add setup/dependency check

**Objective:** Make missing toolchain state explicit and reproducible.

**Files:**

- Create: `scripts/check_deps.sh`
- Create: `docs/setup.md`
- Modify: `evaluate.sh sanity` or add `./evaluate.sh deps`

**Check commands:**

```bash
./scripts/check_deps.sh
./evaluate.sh deps
```

**Report tools:**

```text
make
gcc
ld
objcopy
qemu-system-x86_64
nasm or GNU as path
grub-mkrescue only if ISO boot is adopted later
```

---

### Task 3: Split agent prompts by milestone

**Objective:** Prepare Antigravity-style parallelization, but do not run parallel implementation before M1 is stable.

**Files:**

- Create: `agents/tasks/boot_agent_m1.md`
- Create: `agents/tasks/display_agent_m2.md`
- Create: `agents/tasks/input_agent_m3.md`
- Create: `agents/tasks/timer_agent_m4.md`
- Create: `agents/tasks/runtime_agent_m5.md`
- Create: `agents/tasks/doom_port_agent_m6.md`
- Create: `agents/tasks/critic_after_failure.md`

Each task prompt must include:

- allowed files
- required reading
- exact gate command
- report format
- forbidden broad rewrites

---

## 6. Execution Policy for Codex + Hermes

Use this command pattern for Codex workers when available:

```bash
codex exec --full-auto 'Read PRD.md, architecture.md, docs/plans/2026-05-23-antigravity-os-doom-replication-plan.md, contracts/boot.md, progress.md, failure_log.md. Implement only M1 boot slice. Modify only kernel/entry.S, kernel/kernel.c, kernel/serial.c, kernel/serial.h, linker.ld, Makefile, evaluate.sh, tests/boot_test.sh. Run ./evaluate.sh sanity, ./evaluate.sh build, ./evaluate.sh boot. Report exact outputs and changed files.'
```

Use Hermes direct edits for small harness/documentation fixes, and Codex for implementation-heavy module work.

For parallelism, only parallelize after shared interfaces are stable:

- Safe to parallelize after M1: display/input/timer design reviews.
- Not safe to parallelize before M1: multiple agents touching `Makefile`, `evaluate.sh`, linker script, or kernel entry.

---

## 7. Metrics to Track if We Want a Google-demo-style Comparison

Add `artifacts/agent_run_log.md` and record per task:

```text
agent_name
model/tool
prompt_file
start_time
end_time
elapsed_minutes
files_modified
commands_run
pass_fail
failure_summary
tokens/cost if available
human_interventions
```

Without this, we can say “inspired by Antigravity,” but not make credible time/cost/agent-count comparisons.

Current run records are kept under:

```text
docs/agent-runs/
artifacts/agent_run_log.md
```

---

## 8. Definition of Done for the Project

The project reaches its public demo bar only when:

```bash
./evaluate.sh all
```

prints:

```text
ALL_PASS
```

and the repo includes:

- bootable artifact instructions
- QEMU command
- Doom/Freedoom legal asset path
- QEMU-derived screenshot/frame artifact
- final report
- failure postmortem
- agent run log
- agent handoff logs

Until then, describe the project as an ongoing reproduction attempt, not a completed clone of the Google demo.
