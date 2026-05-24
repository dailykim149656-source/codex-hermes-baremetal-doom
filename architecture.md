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
- Boot path: Multiboot v1 ELF loaded directly by QEMU `-kernel`
- Kernel language: freestanding C with small assembly entrypoints
- Test signal: serial log first, deterministic VGA text checksum for display smoke, QEMU-injected keyboard input, PIT-backed timer smoke, runtime/heap smoke, host-compiled doomgeneric init smoke, deterministic doomgeneric frame artifact, QEMU-verified Doom platform bridge smoke, host-verified full doomgeneric/Freedoom frame smoke, QEMU-verified embedded Freedoom WAD provider smoke, freestanding upstream doomgeneric kernel compile smoke, QEMU-verified full-engine object link smoke, QEMU-verified real upstream Doom/Freedoom frame smoke, QEMU-verified Doom key event bridge smoke, QEMU-verified sustained playable demo smoke, QEMU screendump-verified live display smoke, QEMU-injected multi-key interactive input smoke, serial-verified IDT/PIC/PIT/keyboard IRQ smoke, a dedicated Doom smoke path backed by PIT IRQ0 ticks plus keyboard IRQ1 queue input, a serial-verified Multiboot memory-map smoke, a memory-map-backed heap initialization smoke, a sidecar identity-paging smoke, a sidecar physical page allocator smoke, a raw-disk persistent save smoke across two QEMU boots, an embedded config / volatile save-file smoke, an actual-records-only agent evidence gate, a one-command public demo package gate, an animated GIF capture gate, a real Codex-native subagent evidence gate, and a parity audit gate
- Game engine: `doomgeneric`
- Game data: Freedoom or generated test WAD only; no commercial Doom WAD

## Current milestone

Current milestone: Milestone 15a-M15f are verified; keep the full regression gate green, including memory-map, memory-heap, paging, physical-allocator, persistent-save, file-layer, swarm-evidence, public-demo, video-capture-demo, real-agent-swarm-run, google-parity-audit, irq-doom, irq, interactive-input, playable, live-display, host-side hardening, and assert/panic regression gates.

Recently completed:

- Milestone 1: QEMU boots the Multiboot kernel and serial log contains `KERNEL_START` plus `BOOT_OK`.
- Milestone 2: VGA text-mode smoke writes a deterministic pattern and serial log contains `DISPLAY_CHECKSUM` plus `DISPLAY_OK`.
- Milestone 3: QEMU monitor key injection reaches the PS/2 scancode path and serial log contains `INPUT_OK`.
- Milestone 4: PIT channel 0 polling provides millisecond ticks/sleep and serial log contains `TIMER_OK`.
- Milestone 5: freestanding runtime primitives and bump allocator pass QEMU smoke with `RUNTIME_OK`.
- Milestone 6: doomgeneric host compile/init smoke passes with `DOOM_INIT_OK` and no committed WAD assets.
- Milestone 7: deterministic `DG_ScreenBuffer` frame passes through `DG_DrawFrame` and writes `artifacts/screenshots/doom-frame.ppm`.
- Milestone 8a: the toy OS links the local Doom platform bridge and emits `DOOM_OS_BRIDGE_OK` from inside QEMU.
- Milestone 8b: full upstream `doomgeneric` loads verified Freedoom 0.13.0 and reaches a host headless frame.
- Milestone 8c: a separate QEMU kernel links verified `freedoom2.wad` and validates IWAD metadata/key lumps through the in-kernel provider.
- Milestone 8d: upstream doomgeneric sources compile for the 32-bit freestanding kernel target through local compatibility headers.
- Milestone 8e: upstream doomgeneric objects link into the Freedoom-bearing QEMU kernel with kernel-side libc and embedded-WAD shims.
- Milestone 8f: a QEMU kernel calls `doomgeneric_Create()` against embedded Freedoom, initializes the upstream renderer, and emits real Doom frame checksums from `DG_DrawFrame`.
- Milestone 8g: QEMU-injected PS/2 keyboard input reaches `DG_GetKey()` and becomes Doom key press/release events.
- Milestone 8h: the final playable gate runs a sustained upstream Doom/Freedoom loop inside QEMU, injects movement/action keys, verifies frame/key progress, and writes a QEMU-derived frame artifact plus demo reports.
- Milestone 9: `DG_DrawFrame()` copies real Doom/Freedoom frames to a QEMU-visible live display surface and the gate captures `artifacts/screenshots/live-display.ppm/png/html`; current QEMU `-kernel` runs do not provide Multiboot framebuffer metadata, so the automated proof programs a VGA 320x200x256 graphics fallback while retaining the framebuffer blit path.
- Milestone 10: `interactive-input` verifies ordered press/release pairs for up, down, left, right, space, control, enter, and escape through the current polling PS/2 Set 1 path, while documenting a separate visible QEMU manual smoke command.
- Milestone 11: a dedicated `IRQ_SMOKE` kernel loads an IDT, remaps and masks the PIC, proves PIT IRQ0 tick delivery, and proves keyboard IRQ1 make/break scancode delivery from QEMU monitor input without replacing the regular polling Doom path.
- Milestone 11b: a dedicated `irq-doom` build keeps the normal gates unchanged while `DG_GetTicksMs`/`DG_SleepMs` use IRQ timer ticks and `DG_GetKey` consumes the IRQ keyboard queue for a QEMU-injected Doom up-arrow make/break pair.
- Milestone 12a: a dedicated `memory-map` build parses QEMU's Multiboot memory map, emits each region plus usable totals, and validates that the loaded kernel range is within a usable region before later allocator or paging work.
- Milestone 12b: a dedicated `memory-heap` build selects a 64 KiB 4KiB-aligned heap after `__kernel_end` from the Multiboot usable region, initializes the existing bump allocator there, writes allocated memory, and proves OOM behavior without changing the normal Doom path.
- Milestone 12c: a dedicated `file-layer` build serves `hermes.cfg` and a volatile `doomsav0.dsg` test double through the kernel compatibility `access`, `stat`, `fopen`, `fread`, and `fwrite` paths while explicitly avoiding persistence claims.
- Milestone 13: `swarm-evidence` validates actual M12/M13 handoff files, generated run logs, generated metrics JSON, and explicit `metrics_unavailable` fields without claiming a new Hermes swarm for work that ran directly in Codex.
- Milestone 14: `public-demo` runs the one-command demo package, regenerates playable and live-display artifacts, writes `artifacts/public_demo_report.md`, and verifies conservative public wording.
- Milestone 15a: `google-parity-audit` generates `artifacts/google_parity_report.md` and `.json`, currently scoring the project at 94/100 with `parity_achieved=true` for the repository-defined evaluator threshold.
- Milestone 15b: `paging` enables a 4MiB identity map in a sidecar kernel, verifies CR0 paging enablement, and proves identity-mapped scratch writes still work.
- Milestone 15c: `physical-allocator` selects a Multiboot usable region after the kernel image, allocates/reuses 4KiB pages from a bounded free stack, and proves deterministic OOM behavior.
- Milestone 15d: `persistent-save` writes a checked raw-disk save record on the first QEMU boot, reads it on the second boot, and verifies the incremented generation in the disk image.
- Milestone 15e: `video-capture-demo` generates `artifacts/videos/demo.gif` from QEMU monitor screendump frames captured from the live VNC/display surface and verifies a six-frame `GIF89a` artifact.
- Milestone 15f: `real-agent-swarm-run` records three actual Codex-native subagents, their task summaries, trace completion evidence, and anti-fabrication claim boundaries.
- Hardening gate: host-side malformed-WAD and libc compatibility shim regressions verify bounds/error behavior for the embedded WAD path and freestanding stdio/filesystem stubs.
- Assert/panic gate: freestanding `assert()` failures emit `KERNEL_ASSERT_FAIL file:line expr` before aborting, while `NDEBUG` keeps assertions side-effect free.

Updated plan: `docs/plans/2026-05-23-antigravity-os-doom-replication-plan.md`.

Scale-up roadmap: `docs/plans/2026-05-23-google-demo-level-roadmap.md`.

The project is explicitly modeled after the public Google I/O Antigravity OS/Doom demo pattern: use Doom/Freedoom as the final integration pressure test, but build bottom-up through executable QEMU gates. Hermes acts as root orchestrator/evaluator; Codex or Hermes subagents act as narrow implementation workers.
