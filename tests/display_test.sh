#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/display.log"
mkdir -p "$LOG_DIR"

cd "$ROOT_DIR"
make clean >/dev/null
make build > "$LOG_DIR/display_build.log" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run display test." | tee "$LOG_FILE" >&2
  exit 4
fi

set +e
timeout 10s qemu-system-x86_64 \
  -kernel "$ROOT_DIR/build/kernel.elf" \
  -serial stdio \
  -display none \
  -no-reboot \
  -no-shutdown \
  > "$LOG_FILE" 2>&1
qemu_status=$?
set -e

if grep -q "DISPLAY_OK" "$LOG_FILE" && grep -q "DISPLAY_CHECKSUM=0x" "$LOG_FILE"; then
  echo "DISPLAY_OK"
  exit 0
fi

echo "DISPLAY_FAIL: expected DISPLAY_OK and DISPLAY_CHECKSUM in artifacts/logs/display.log; qemu_status=${qemu_status}" >&2
exit 1
