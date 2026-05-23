# Setup

This project is developed and tested from WSL/Linux.

## Required build tools

The current M1 boot slice needs:

```text
make
gcc with -m32 support
ld
objcopy
file
timeout
qemu-system-x86_64  # required for live boot verification
```

Check the environment:

```bash
./scripts/check_deps.sh
```

Expected when everything is installed:

```text
DEPS_OK
```

If QEMU is missing but build tools are present, the script exits with code `4` and prints `DEPS_PARTIAL`.

## Ubuntu / WSL install

Run from a normal WSL shell, not from inside Hermes, because `sudo` may require your password:

```bash
sudo apt-get update
sudo apt-get install -y build-essential gcc-multilib binutils file qemu-system-x86
```

Then verify:

```bash
cd /mnt/f/codex_hermes_os_doom
./scripts/check_deps.sh
./evaluate.sh sanity
./evaluate.sh build
./evaluate.sh boot
```

Expected M1 success with QEMU installed:

```text
SANITY_OK
BUILD_OK
BOOT_OK
```

The boot log should contain:

```text
KERNEL_START
BOOT_OK
```

at:

```text
artifacts/logs/boot.log
```

## Why QEMU is required

`make build` only proves that a freestanding kernel ELF can be produced. `./evaluate.sh boot` is the first real OS proof: QEMU must load the kernel, run the entrypoint, initialize COM1 serial, and emit the boot markers.

## Current boot strategy

M1 uses the simplest path first:

```bash
qemu-system-x86_64 -kernel build/kernel.elf -serial stdio -display none -no-reboot -no-shutdown
```

GRUB/Limine ISO boot can be added later after the serial boot gate is stable.
