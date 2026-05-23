# Hermes OS-Doom Harness

Hermes OS-Doom Harness는 장기 멀티에이전트 소프트웨어 개발 실험입니다.

하나의 코딩 에이전트에게 “OS를 만들어라”라고 지시하는 대신, Hermes Agent를 오케스트레이터로 두고 좁고 검증 가능한 작업을 서브에이전트에 위임합니다. 시스템은 QEMU에서 부팅되는 toy OS를 만들고, 그 위에 doomgeneric을 포팅하는 것을 목표로 합니다.

핵심 주장은 “AI가 마법처럼 OS를 만든다”가 아닙니다. 핵심 주장은 복잡한 시스템 개발에서 에이전트 팀에는 계약, 샌드박스, 로그, 실행 가능한 테스트가 필요하다는 것입니다.

Agent-run evidence lives under `docs/agent-runs/`, while generated QEMU/demo artifacts live under `artifacts/`.

## Current status

Milestone 0 scaffold is complete enough for `./evaluate.sh sanity`.

This project is now being steered as a Hermes + Codex reproduction attempt of the public Google I/O Antigravity OS/Doom demo pattern: many narrow coding agents, strict contracts, QEMU feedback, and Doom/Freedoom as the final integration pressure test. See `docs/plans/2026-05-23-antigravity-os-doom-replication-plan.md` for the updated execution plan.

Milestone 1 boot gate is complete: the minimal serial kernel builds and live QEMU boot verification emits `KERNEL_START` plus `BOOT_OK`.

Milestone 2 display smoke is also complete for the first phase: the kernel writes a deterministic VGA text-mode pattern and `./evaluate.sh display` verifies `DISPLAY_CHECKSUM` plus `DISPLAY_OK` in the serial log.

Milestone 3 input smoke is complete: QEMU monitor key injection reaches the PS/2 scancode path and `./evaluate.sh input` verifies `KEY_EVENT_SET1=0x0000001E` plus `INPUT_OK`.

Milestone 4 timer smoke is complete: the kernel programs PIT channel 0, exposes millisecond ticks/sleep, and `./evaluate.sh timer` verifies `TIMER_DELTA_MS` plus `TIMER_OK`.

Milestone 5 runtime/heap smoke is complete: freestanding string/memory primitives and a bump allocator pass `./evaluate.sh runtime` with `RUNTIME_MEMORY_OK`, `KMALLOC_OOM_OK`, `RUNTIME_HEAP_OK`, and `RUNTIME_OK`.

Milestone 6 doomgeneric host init smoke is complete: the repo vendors upstream `doomgeneric`, host-compiles its core bridge file plus the local no-commercial-WAD port surface, and `./evaluate.sh doom-init` verifies `DOOM_INIT_OK`.

Milestone 7 first-frame bridge smoke is complete: a deterministic `DG_ScreenBuffer` frame passes through the local `DG_DrawFrame` bridge, `./evaluate.sh doom-frame` verifies `DOOM_FRAME_1_OK`, and a PPM artifact is written under `artifacts/screenshots/`.

Milestone 8a QEMU Doom bridge smoke is complete: the toy OS links the local Doom platform bridge into the kernel, runs a deterministic `DG_ScreenBuffer` frame inside QEMU, and `./evaluate.sh doom-os-bridge` verifies `DOOM_OS_BRIDGE_OK`.

Milestone 8b Freedoom host smoke is complete: the harness downloads and verifies Freedoom 0.13.0, builds the full upstream `doomgeneric` engine with the local headless bridge, and `./evaluate.sh freedoom-host` verifies the engine reaches a Freedoom frame.

Milestone 8c QEMU Freedoom WAD smoke is complete: a separate `build-freedoom` kernel links the verified full `freedoom2.wad` as an ELF binary object, and `./evaluate.sh freedoom-qemu` verifies WAD metadata plus the local lump provider from inside QEMU.

Milestone 8d freestanding doomgeneric compile smoke is complete: `./evaluate.sh doom-kernel-compile` compiles the upstream doomgeneric source set for the 32-bit freestanding kernel target through a local compatibility include surface. This proves the next blocker has moved from C header availability to link/runtime integration.

Milestone 8e upstream doomgeneric kernel link smoke is complete: `./evaluate.sh doom-kernel-link` links the compiled upstream engine objects into a Freedoom-bearing QEMU kernel with kernel-side libc and embedded-WAD shims, then verifies the enlarged kernel still boots and reaches the in-kernel lump provider smoke.

Milestone 8f QEMU upstream Doom/Freedoom frame smoke is complete: `./evaluate.sh doom-kernel-demo` boots a kernel that calls `doomgeneric_Create()` with the embedded Freedoom IWAD, reaches `Freedoom: Phase 2`, initializes the upstream renderer, advances real Doom frames, and verifies `DOOM_KERNEL_DEMO_OK` plus `DOOM_KERNEL_REAL_FRAME_CHECKSUM`.

Milestone 8g QEMU Doom input bridge smoke is complete: `./evaluate.sh doom-kernel-input` injects an Up Arrow key through the QEMU monitor, verifies the PS/2 scancode path reaches `DG_GetKey()`, and confirms Doom receives key `0xAD` as press/release events.

Milestone 8h QEMU playable Doom/Freedoom demo gate is complete: `./evaluate.sh playable` runs a sustained upstream Doom/Freedoom loop inside QEMU, injects movement/action keys through the monitor, verifies frame/key progress, and writes `artifacts/screenshots/demo.ppm`, `artifacts/screenshots/demo.png`, `artifacts/screenshots/demo.html`, plus final demo reports.

## Quick start

```bash
./scripts/check_deps.sh
./evaluate.sh sanity
./evaluate.sh build
./evaluate.sh boot
./evaluate.sh display
./evaluate.sh input
./evaluate.sh timer
./evaluate.sh runtime
./evaluate.sh doom-init
./evaluate.sh doom-frame
./evaluate.sh doom-os-bridge
./evaluate.sh freedoom-host
./evaluate.sh freedoom-qemu
./evaluate.sh doom-kernel-compile
./evaluate.sh doom-kernel-link
./evaluate.sh doom-kernel-demo
./evaluate.sh doom-kernel-input
./evaluate.sh playable
```

In this WSL environment, QEMU is available through the user-local wrapper `/home/daily/.local/bin/qemu-system-x86_64`; see `docs/setup.md` for the standard apt-based setup path.

Expected result:

```text
SANITY_OK
BUILD_OK
BOOT_OK
DISPLAY_OK
INPUT_OK
TIMER_OK
RUNTIME_OK
DOOM_INIT_OK
DOOM_FRAME_1_OK
DOOM_OS_BRIDGE_OK
FREEDOOM_HOST_OK
FREEDOOM_QEMU_WAD_OK
DOOM_KERNEL_COMPILE_OK
DOOM_KERNEL_LINK_OK
DOOM_KERNEL_DEMO_OK
DOOM_KERNEL_INPUT_OK
PLAYABLE_OK
```

Full regression is also expected to pass:

```bash
./evaluate.sh all
```

```text
ALL_PASS
```

## Visible demo

To regenerate the final demo preview:

```bash
make visible-demo
```

Open `artifacts/screenshots/demo.html` in a browser to inspect the QEMU-derived frame preview. The preview is generated from the serial frame dump produced by the playable gate; it is not a hand-authored screenshot.

## Planned evaluation targets

```bash
./evaluate.sh sanity
./evaluate.sh build
./evaluate.sh boot
./evaluate.sh display
./evaluate.sh input
./evaluate.sh timer
./evaluate.sh runtime
./evaluate.sh doom-init
./evaluate.sh doom-frame
./evaluate.sh doom-os-bridge
./evaluate.sh freedoom-host
./evaluate.sh freedoom-qemu
./evaluate.sh doom-kernel-compile
./evaluate.sh doom-kernel-link
./evaluate.sh doom-kernel-demo
./evaluate.sh doom-kernel-input
./evaluate.sh playable
./evaluate.sh all
```

Targets through `playable` are expected to pass in the current milestone. `./evaluate.sh all` is the full regression gate and should print `ALL_PASS` after all milestone gates succeed.

## Project layout

- `docs/agent-runs/` -- Hermes-style run records and handoff logs
- `scripts/render_demo_preview.py` -- dependency-free PPM-to-PNG/HTML preview generator

- `PRD.md` — product requirements and milestones
- `architecture.md` — evolving technical architecture
- `contracts/` — subagent-owned module contracts
- `progress.md` — status log and completed verification
- `failure_log.md` — reproducible failures and analysis
- `evaluate.sh` — single entrypoint for validation
- `agents/templates/` — prompts and handoff templates for Hermes subagents
