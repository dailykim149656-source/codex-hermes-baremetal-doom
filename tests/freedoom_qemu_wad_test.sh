#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/freedoom-qemu.log"
QEMU_LOG="$LOG_DIR/freedoom-qemu_qemu.log"
mkdir -p "$LOG_DIR"
rm -f "$LOG_FILE" "$QEMU_LOG"

cd "$ROOT_DIR"
make clean >/dev/null
make build-freedoom > "$LOG_DIR/freedoom-qemu_build.log" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run Freedoom QEMU WAD test." | tee "$LOG_FILE" >&2
  exit 4
fi

qemu-system-x86_64 \
  -kernel "$ROOT_DIR/build/kernel_freedoom.elf" \
  -serial "file:$LOG_FILE" \
  -display none \
  -no-reboot \
  -no-shutdown \
  > "$QEMU_LOG" 2>&1 &
qemu_pid=$!

cleanup() {
  if kill -0 "$qemu_pid" >/dev/null 2>&1; then
    kill "$qemu_pid" >/dev/null 2>&1 || true
    wait "$qemu_pid" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

for _ in $(seq 1 180); do
  if grep -q "FREEDOOM_LUMP_PROVIDER_OK" "$LOG_FILE" 2>/dev/null; then
    echo "FREEDOOM_QEMU_WAD_OK"
    exit 0
  fi
  if ! kill -0 "$qemu_pid" >/dev/null 2>&1; then
    break
  fi
  sleep 0.05
done

echo "FREEDOOM_QEMU_WAD_FAIL: expected FREEDOOM_LUMP_PROVIDER_OK in artifacts/logs/freedoom-qemu.log" >&2
exit 1
