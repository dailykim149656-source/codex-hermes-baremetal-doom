# Failure Log

## 2026-05-23 — M1 boot test before implementation

Command:
`tests/boot_test.sh`

Observed:
- Initial RED: `make build` failed with `BUILD_NOT_IMPLEMENTED: Milestone 1 must add bootloader/kernel build.`
- After M1 implementation: `./evaluate.sh build` returns `BUILD_OK` and creates `build/kernel.elf` plus `build/kernel.bin`.
- `tests/boot_test.sh` returns `BOOT_TEST_SCRIPT_OK` in this environment.
- The WSL environment initially lacked `qemu-system-x86_64`; `./evaluate.sh boot` reported `QEMU_MISSING` cleanly and exited with code 4.
- Resolved by installing a user-local QEMU wrapper at `/home/daily/.local/bin/qemu-system-x86_64`.
- After QEMU setup, `./evaluate.sh boot` returns `BOOT_OK`.

Facts:
- The kernel currently builds as an ELF32 i386 freestanding executable with entry point `0x10000c`.
- The Multiboot header is placed at the start of `.text` within the first 8 KiB of the ELF image.
- Real QEMU boot/serial verification passes with `KERNEL_START` and `BOOT_OK` in `artifacts/logs/boot.log`.

Hypotheses:
- If QEMU boot fails after installation, likely causes are QEMU `-kernel` Multiboot loading assumptions, serial port setup, or Multiboot register/stack handoff.

Resolved:
- User-local QEMU now exists and `./evaluate.sh boot` passes.
- Gates through `./evaluate.sh playable` now pass; keep `./evaluate.sh all` as the full regression proof.

## 2026-05-23 - M8a Doom OS bridge freestanding header issue

Command:
`./evaluate.sh build`

Observed:
- Initial M8a kernel build failed when `ports/doomgeneric/doom_os_glue.c` included upstream `doomgeneric.h`.
- The upstream header includes `<stdlib.h>`, which pulled in missing 32-bit libc headers under the freestanding `-m32` kernel build.

Facts:
- Host-side `doom-init` can compile upstream `doomgeneric.c`.
- Kernel-side code must avoid libc headers and link with `-nostdlib`.
- The local bridge only needs the `DG_*` ABI and `pixel_t`/resolution declarations, not upstream libc declarations.

Resolved:
- Added `ports/doomgeneric/doom_platform.h` as the freestanding local `DG_*` ABI header.
- Updated local bridge/smoke files to include `doom_platform.h` instead of upstream `doomgeneric.h`.
- Verified `./evaluate.sh build` and `./evaluate.sh doom-os-bridge` pass.

## 2026-05-23 - M8b full upstream warning strictness

Command:
`./evaluate.sh freedoom-host`

Observed:
- Initial full upstream `doomgeneric` host build failed under `-Werror`.
- The vendored GPL engine emits modern GCC warnings such as unused parameters and format-truncation warnings.

Facts:
- Local project code and kernel code still build with `-Werror`.
- The full-engine host smoke is used to verify actual Freedoom loading/frame progress, not to refactor upstream warning hygiene.

Resolved:
- Kept `-Wall -Wextra` for the full upstream host build, but removed `-Werror` from `tests/freedoom_host_smoke_test.sh`.
- Verified `./evaluate.sh freedoom-host` reaches `FREEDOOM_HOST_FRAME_OK`.

## 2026-05-23 - M8d kernel compile libc header gap

Command:
`./evaluate.sh doom-kernel-compile`

Observed:
- Initial freestanding compile probe for upstream doomgeneric with `gcc -m32` failed before source-level issues because host libc headers pulled in missing 32-bit glibc internals such as `bits/wordsize.h` and `bits/libc-header-start.h`.

Facts:
- Kernel code links with `-nostdlib`; relying on host glibc headers would be the wrong long-term boundary for an in-OS Doom port.
- Upstream doomgeneric includes standard C headers widely even when the final kernel replacements will be no-op, serial-backed, or embedded-WAD-backed.
- The host full-engine smoke remains separate and still uses the normal host libc.

Resolved:
- Added `ports/doomgeneric/kernel_compat/include/` with a minimal freestanding compatibility include surface.
- Added `tests/doom_kernel_compile_test.sh` and `./evaluate.sh doom-kernel-compile`.
- Verified the gate compiles 79 upstream source files for the 32-bit freestanding target with zero compile failures.

## 2026-05-23 - M8e kernel link missing runtime symbols

Command:
`./evaluate.sh doom-kernel-link`

Observed:
- Initial link probe showed upstream doomgeneric objects needed libc/stdio/string/math/process symbols plus the `stdc_wad_file` WAD backend symbol.
- After adding kernel-side shims, the first link still failed on `__divdi3` because this WSL toolchain does not provide a usable 32-bit `libgcc` multilib archive.

Facts:
- The existing M8d compile gate was green; the failure had moved from C headers to link/runtime surface.
- The final playable path needs an embedded-WAD backend, not upstream `w_file_stdc.c`.
- The current link smoke does not call Doom's main loop yet; it proves linkability and QEMU boot survival with full-engine objects present.

Resolved:
- Added `ports/doomgeneric/kernel_compat/libc.c` for minimal runtime symbols and an internal `__divdi3` helper.
- Added `ports/doomgeneric/kernel_compat/w_file_embedded.c` to satisfy `stdc_wad_file` with the embedded Freedoom WAD provider.
- Added `tests/doom_kernel_link_test.sh` and `./evaluate.sh doom-kernel-link`.
- Verified `./evaluate.sh doom-kernel-link` returns `DOOM_KERNEL_LINK_OK`.

## 2026-05-23 - M8f Doom kernel demo STCFN precision bug

Command:
`./evaluate.sh doom-kernel-demo`

Observed:
- First QEMU run reached `Freedoom: Phase 2`, renderer initialization, and status bar setup, then exited through `I_Error` with `W_GetNumForName: STCFN33 not found!`.

Facts:
- The Freedoom WAD contains `STCFN033`, not `STCFN33`.
- Upstream status font loading formats lump names with `STCFN%.3d`.
- The kernel compatibility `vsnprintf()` implementation parsed precision but did not apply numeric zero-padding.

Resolved:
- Updated `ports/doomgeneric/kernel_compat/libc.c` so numeric precision in `vsnprintf()` pads integers with leading zeroes.
- Verified `./evaluate.sh doom-kernel-demo` reaches `DOOM_KERNEL_DEMO_OK`.

## 2026-05-23 - M8g Doom kernel input serial include issue

Command:
`./evaluate.sh doom-kernel-input`

Observed:
- First build failed when the new kernel `DG_GetKey()` logging path called `serial_write()` and `serial_write_hex32()` without including `serial.h` in the normal `DOOM_PORT_KERNEL` build.

Facts:
- Frame logging included `serial.h` only under `DOOM_PORT_KERNEL_FRAME_LOG`.
- Input logging is part of the normal kernel Doom bridge once key polling is enabled.

Resolved:
- Moved `serial.h` into the general `DOOM_PORT_KERNEL` include block in `ports/doomgeneric/doom_os_glue.c`.
- Verified `./evaluate.sh doom-kernel-input` returns `DOOM_KERNEL_INPUT_OK`.

## 2026-05-23 - Hermes demo preview PPM parser over-read

Command:
`./evaluate.sh playable`

Observed:
- The new preview generation step failed after the playable QEMU gate with `ValueError: expected 12000 RGB bytes, found 11999`.

Facts:
- `tests/playable_test.sh` had already generated `artifacts/screenshots/demo.ppm` from the serial frame dump.
- The PPM payload is raw RGB bytes, so the first pixel byte can itself be ASCII whitespace.
- `scripts/render_demo_preview.py` consumed all whitespace after the PPM max-value token instead of only the single header delimiter.

Resolved:
- Updated `scripts/render_demo_preview.py` to consume exactly one delimiter byte after the PPM header.
- Re-run `./evaluate.sh playable` after the fix before closeout.

## 2026-05-23 - M9 live-display framebuffer and screendump assumptions

Command:
`./evaluate.sh live-display`

Observed:
- First run booted the live-display kernel but logged `DISPLAY_FRAMEBUFFER_MISSING` and never reached `DOOM_KERNEL_LIVE_DISPLAY_READY`.
- After adding a VGA text live-surface fallback, the kernel reached `DOOM_KERNEL_LIVE_DISPLAY_OK`, but `artifacts/screenshots/live-display.ppm` was not created.

Facts:
- The live-display ELF booted and passed `BOOT_OK`.
- QEMU 8.2.2 logged `multiboot knows VBE. we don't`, and the Multiboot info did not include framebuffer metadata.
- QEMU monitor `screendump` needs a display backend; `-display none` left no display surface to dump.

Resolved:
- Kept the Multiboot framebuffer request and RGB blit path, but added a VGA text color-cell live-surface fallback for the current `-kernel` environment.
- Changed `tests/live_display_test.sh` to use a headless VNC display backend for `screendump`.
- Verified `./evaluate.sh live-display` returns `LIVE_DISPLAY_OK` and generates `artifacts/screenshots/live-display.ppm`, `.png`, and `.html`.

When a target fails, append entries using this format:

```markdown
## YYYY-MM-DD — target name

Command:
`./evaluate.sh <target>`

Observed:
- Exact error/log snippet

Facts:
- What is known from logs or reproducible commands

Hypotheses:
- 1-3 likely causes, clearly marked as hypotheses

Next smallest action:
- Minimal file/function scope for the next fix
```
