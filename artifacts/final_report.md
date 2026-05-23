# Hermes OS-Doom Final Report

## Status

`./evaluate.sh playable` passes, and the full project gate is expected to pass through `./evaluate.sh all`.

The final demo is QEMU-verified: a tiny freestanding kernel boots, loads embedded Freedoom data through the kernel WAD provider, runs upstream `doomgeneric`, accepts QEMU-injected keyboard input, advances a sustained playable loop, and emits serial proof markers.

## Reproduce

```bash
./scripts/check_deps.sh
./evaluate.sh all
```

For only the final QEMU/Freedoom demo and preview artifacts:

```bash
./evaluate.sh playable
# or
make visible-demo
```

Open `artifacts/screenshots/demo.html` to inspect the generated preview.

## Evidence markers

```text
PLAYABLE_OK
```

The playable serial log includes:

```text
DOOM_KERNEL_PLAYABLE_READY
DOOM_KERNEL_PLAYABLE_OK
DOOM_KERNEL_DEMO_OK
DOOM_KERNEL_PLAYABLE_FRAMES=0x00000140
DOOM_KERNEL_PLAYABLE_KEYS=0x00000006
DOOM_KERNEL_PLAYABLE_LAST_KEY=0x000000A2
DOOM_KERNEL_REAL_FRAME_CHECKSUM=0x1534A3FA
DEMO_PREVIEW_OK
```

## Primary artifacts

- `artifacts/logs/playable.log`
- `artifacts/screenshots/demo.ppm` -- raw 80x50 downsampled QEMU-derived frame
- `artifacts/screenshots/demo.png` -- dependency-free PNG preview rendered from the PPM
- `artifacts/screenshots/demo.html` -- browser preview page
- `artifacts/test_report.md`
- `artifacts/demo_commands.md`

## What this proves

- QEMU can boot the generated Multiboot toy kernel.
- Serial, VGA text smoke, PS/2 keyboard polling, PIT timing, and minimal runtime/heap gates work.
- Upstream `doomgeneric` can be host-compiled, freestanding-compiled, linked into the kernel, and advanced inside QEMU.
- Freedoom data is checksum-verified, embedded into a kernel image, and served through a kernel-side lump provider.
- QEMU monitor key injection reaches `DG_GetKey()` and becomes Doom key press/release events.

## Known limits

- This is a toy OS/demo harness, not a production OS.
- The final visual proof is a serial-derived downsampled frame preview, not an interactive desktop recording.
- Sound is intentionally no-op.
- There is no networking, process model, filesystem, virtual memory, or hardware target support.
- Commercial Doom WADs are not included and must not be committed.
