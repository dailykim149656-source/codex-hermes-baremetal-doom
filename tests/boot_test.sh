#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

./evaluate.sh sanity >/tmp/hermes_os_doom_sanity.log
make build >/tmp/hermes_os_doom_build.log 2>&1

test -f build/kernel.elf
test -f build/kernel.bin
file build/kernel.elf | grep -q "ELF 32-bit"

if command -v qemu-system-x86_64 >/dev/null 2>&1; then
  ./evaluate.sh boot >/tmp/hermes_os_doom_boot.log 2>&1
  grep -q "BOOT_OK" /tmp/hermes_os_doom_boot.log
else
  ./evaluate.sh boot >/tmp/hermes_os_doom_boot_missing_qemu.log 2>&1 || status=$?
  test "${status:-0}" -eq 4
  grep -q "QEMU_MISSING" /tmp/hermes_os_doom_boot_missing_qemu.log
fi

echo "BOOT_TEST_SCRIPT_OK"
