# Setup

This project is developed and verified from Linux/WSL. The meaningful proof is QEMU execution through `./evaluate.sh`, not just a successful compile.

## Required tools

```text
make
gcc with -m32 support
ld
objcopy
file
timeout
python3
curl
qemu-system-x86_64
```

Check the local environment:

```bash
./scripts/check_deps.sh
```

Expected when everything is installed:

```text
DEPS_OK
```

If QEMU is missing but build tools are present, the script exits with code `4` and prints `DEPS_PARTIAL`. In that state, host-only gates may work, but QEMU OS gates are not meaningful.

## Ubuntu / WSL install

Run from a normal WSL shell, not from inside an agent session if `sudo` may prompt for a password:

```bash
sudo apt-get update
sudo apt-get install -y build-essential gcc-multilib binutils file curl qemu-system-x86
```

Then verify:

```bash
cd /mnt/f/codex_hermes_os_doom
./scripts/check_deps.sh
./evaluate.sh all
```

Expected final result:

```text
ALL_PASS
```

## Fast smoke sequence

If you want to see the pipeline gradually:

```bash
./evaluate.sh sanity
./evaluate.sh build
./evaluate.sh boot
./evaluate.sh playable
```

The full regression remains:

```bash
./evaluate.sh all
```

## Visible preview

The playable gate writes a serial-derived frame dump and renders a small preview:

```bash
make visible-demo
```

Open:

```text
artifacts/screenshots/demo.html
```

Related generated artifacts:

```text
artifacts/logs/playable.log
artifacts/screenshots/demo.ppm
artifacts/screenshots/demo.png
artifacts/screenshots/demo.html
artifacts/final_report.md
artifacts/test_report.md
artifacts/demo_commands.md
```

## Current boot strategy

The base kernel uses the simplest QEMU path first:

```bash
qemu-system-x86_64 -kernel build/kernel.elf -serial stdio -display none -no-reboot -no-shutdown
```

The final Doom/Freedoom gates build specialized kernel images that embed verified Freedoom data and link upstream `doomgeneric` objects into the freestanding target.

## Game data policy

- Do not commit commercial Doom WAD/IWAD/LMP files.
- The harness uses Freedoom for legal/free content testing.
- Downloaded Freedoom files live under ignored local artifact storage.
