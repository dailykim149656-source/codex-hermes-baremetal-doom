# Hermes OS-Doom Harness

Hermes OS-Doom Harness is a long-running multi-agent software development experiment: build a tiny QEMU-bootable OS, add just enough kernel/runtime surface to host `doomgeneric`, and prove the result with executable gates instead of screenshots or claims.

The point is not that an AI agent magically wrote an operating system in one shot. The point is that complex agent work needs contracts, small scopes, failure logs, repeatable evaluation, and durable handoffs. Doom/Freedoom is used as the final integration pressure test because it forces display, input, timing, memory, and game-data loading to work together.

한국어 요약: 이 저장소는 Hermes Agent를 루트 오케스트레이터로 두고, 좁은 milestone과 QEMU 기반 evaluator를 통해 toy OS 위에서 Doom-compatible 데모를 실행하는 멀티에이전트 개발 실험입니다.

## Current status

**Status: complete through M10 interactive-input gate.**

The full regression gate passes:

```bash
./evaluate.sh all
```

Expected final marker:

```text
ALL_PASS
```

The final playable gate boots the kernel in QEMU, loads embedded Freedoom data through the kernel-side WAD provider, initializes upstream `doomgeneric`, advances a sustained loop, injects movement/action keys through the QEMU monitor, verifies frame/key progress over serial, and generates a downsampled preview from the serial frame dump.

The M9 live-display gate proves a separate visible-surface path: `DG_DrawFrame()` copies real Doom/Freedoom frames to a QEMU display surface and captures a headless VNC-backed `screendump`. In this QEMU `-kernel` environment Multiboot framebuffer metadata is not provided, so the automated gate falls back to a VGA text color-cell live surface while preserving the framebuffer blit path for bootloaders that do provide one.

The M10 interactive-input gate proves the current polling PS/2 path can deliver deterministic Doom key press/release events for arrows, space, control, enter, and escape. It does not claim IRQ-backed input; interrupt-driven keyboard delivery remains a later milestone.

Primary proof artifacts after running the gate:

- `artifacts/logs/all.log` or `artifacts/logs/all-post-commit.log`
- `artifacts/logs/playable.log`
- `artifacts/logs/interactive-input.log`
- `artifacts/logs/live-display.log`
- `artifacts/screenshots/demo.ppm`
- `artifacts/screenshots/demo.png`
- `artifacts/screenshots/demo.html`
- `artifacts/screenshots/live-display.ppm`
- `artifacts/screenshots/live-display.png`
- `artifacts/screenshots/live-display.html`
- `artifacts/final_report.md`
- `artifacts/test_report.md`
- `artifacts/demo_commands.md`

Generated screenshots/logs are intentionally not treated as source; regenerate them locally with the commands below.

## Quick start

From Linux or WSL:

```bash
./scripts/check_deps.sh
./evaluate.sh all
```

For the visible preview only:

```bash
make visible-demo
```

Then open:

```text
artifacts/screenshots/demo.html
```

The preview is derived from QEMU serial output; it is not a hand-authored image.

For the M9 live-display artifact:

```bash
./evaluate.sh live-display
```

Then open:

```text
artifacts/screenshots/live-display.html
```

For the M10 interactive-input gate:

```bash
./evaluate.sh interactive-input
```

For a manual windowed smoke session after the gate has built the dedicated kernel:

```bash
qemu-system-x86_64 \
  -kernel build/kernel_doom_interactive_input.elf \
  -serial stdio \
  -display gtk \
  -no-reboot \
  -no-shutdown
```

Focus the QEMU window and use arrows, space, control, enter, and escape. The serial output should show `DOOM_KEY_EVENT_FULL` lines. On systems without GTK display support, use an available QEMU display backend such as SDL or VNC.

## Milestone gates

Every milestone is executable through `evaluate.sh`:

| Gate | Purpose | Success marker |
| --- | --- | --- |
| `sanity` | Repository/control-file structure | `SANITY_OK` |
| `build` | Freestanding kernel ELF/bin build | `BUILD_OK` |
| `boot` | QEMU Multiboot kernel boot and serial marker | `BOOT_OK` |
| `display` | Deterministic VGA text-mode smoke | `DISPLAY_OK` |
| `input` | QEMU monitor key injection into PS/2 path | `INPUT_OK` |
| `timer` | PIT-backed tick/sleep smoke | `TIMER_OK` |
| `runtime` | Freestanding string/memory/heap smoke | `RUNTIME_OK` |
| `doom-init` | Host compile/init of local doomgeneric bridge | `DOOM_INIT_OK` |
| `doom-frame` | Deterministic host `DG_DrawFrame` bridge | `DOOM_FRAME_1_OK` |
| `doom-os-bridge` | Kernel-linked local Doom platform bridge | `DOOM_OS_BRIDGE_OK` |
| `freedoom-host` | Full upstream doomgeneric + Freedoom host frame | `FREEDOOM_HOST_OK` |
| `freedoom-qemu` | Embedded Freedoom WAD metadata/lump provider in QEMU | `FREEDOOM_QEMU_WAD_OK` |
| `doom-kernel-compile` | Upstream doomgeneric freestanding compile | `DOOM_KERNEL_COMPILE_OK` |
| `doom-kernel-link` | Upstream doomgeneric objects linked into kernel | `DOOM_KERNEL_LINK_OK` |
| `doom-kernel-demo` | Real upstream Doom/Freedoom frame inside QEMU | `DOOM_KERNEL_DEMO_OK` |
| `doom-kernel-input` | QEMU keyboard input reaches Doom key events | `DOOM_KERNEL_INPUT_OK` |
| `interactive-input` | Multi-key Doom input press/release ordering through QEMU injection | `INTERACTIVE_INPUT_OK` |
| `playable` | Sustained QEMU Doom/Freedoom loop with injected input | `PLAYABLE_OK` |
| `live-display` | Doom/Freedoom frames copied to a QEMU-visible live display surface | `LIVE_DISPLAY_OK` |
| `hardening` | Host-side WAD bounds and libc shim error-handling regression checks | `HARDENING_OK` |
| `assert-panic` | Freestanding assert diagnostics and `NDEBUG` no-evaluation behavior | `ASSERT_PANIC_OK` |
| `all` | Full regression | `ALL_PASS` |

## Project layout

```text
PRD.md                  Product requirements and experiment framing
architecture.md         Current technical architecture
contracts/              Module/subagent contracts and pass criteria
progress.md             Milestone completion log
failure_log.md          Reproducible failures and fixes
evaluate.sh             Single validation entrypoint
Makefile                Build and convenience targets
kernel/                 Multiboot entry, kernel main, serial
linker.ld               32-bit freestanding kernel layout
drivers/                VGA display, PS/2 keyboard, PIT timer
runtime/                Minimal freestanding libc/heap primitives
ports/doomgeneric/      Local Doom bridge, Freedoom WAD provider, upstream vendor
tests/                  Shell-based evaluator gates
scripts/                Dependency check, Freedoom fetch, preview renderer
docs/agent-runs/        Hermes-style run records and handoff logs
artifacts/              Generated reports plus ignored runtime logs/assets/screenshots
```

## Architecture summary

The kernel is intentionally small:

1. QEMU loads a Multiboot v1 ELF through `-kernel`.
2. `kernel/entry.S` enters 32-bit C code.
3. `kernel/kernel.c` emits serial proof markers and runs smoke gates.
4. Drivers provide the minimum display/input/timer surface.
5. `runtime/` supplies enough freestanding C behavior for the kernel and Doom bridge.
6. `ports/doomgeneric/` adapts upstream `doomgeneric` to host and kernel smoke environments.
7. The final demo links verified Freedoom data into the kernel as an ELF binary object and serves it through a kernel-side WAD provider.

The evaluator is serial-log-first: a gate passes only when the expected marker appears in QEMU/host output.

## Legal/game data notes

- This repository must not contain commercial Doom WADs.
- The harness downloads and verifies Freedoom for legal/free content testing.
- `artifacts/assets/freedoom/` is local generated state and is ignored by git.
- Vendored `doomgeneric` sources are kept under `ports/doomgeneric/upstream/` with upstream metadata and license files.

## Known limits

- This is a toy OS and demo harness, not a production operating system.
- There is no POSIX environment, multitasking, networking, sound, or persistent filesystem.
- Sound is intentionally no-op in the current smoke/demo path.
- The automated final proof is still serial-log/checksum anchored; M9 adds a QEMU display-surface screendump, but the current headless gate uses a VGA text color-cell fallback because QEMU `-kernel` does not provide Multiboot framebuffer metadata here.
- M10 proves polling PS/2 Set 1 press/release ordering through QEMU input. It is not IRQ-backed input and does not add sound, networking, filesystem, or multitasking.
- QEMU is required for meaningful OS validation; `make build` alone is not enough proof.

## Reproduction evidence

- Agent-run evidence and handoffs: `docs/agent-runs/`
- Final report: `artifacts/final_report.md`
- Demo command reference: `artifacts/demo_commands.md`
- Test report: `artifacts/test_report.md`
- Detailed milestone and failure history: `progress.md`, `failure_log.md`

## Next roadmap

The current project is a serial-verified reproduction, not a full Google I/O
demo equivalent. The scale-up plan is documented in
`docs/plans/2026-05-23-google-demo-level-roadmap.md`.

## Setup

See `docs/setup.md` for package installation notes. In short, Ubuntu/WSL needs build tools, 32-bit GCC support, binutils, `file`, `curl`, and QEMU:

```bash
sudo apt-get update
sudo apt-get install -y build-essential gcc-multilib binutils file curl qemu-system-x86
```

Then:

```bash
./scripts/check_deps.sh
./evaluate.sh all
```
