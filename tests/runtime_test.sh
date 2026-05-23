#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/runtime.log"
QEMU_LOG="$LOG_DIR/runtime_qemu.log"
mkdir -p "$LOG_DIR"
rm -f "$LOG_FILE" "$QEMU_LOG"

cd "$ROOT_DIR"
make clean >/dev/null
make build > "$LOG_DIR/runtime_build.log" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run runtime test." | tee "$LOG_FILE" >&2
  exit 4
fi

qemu-system-x86_64 \
  -kernel "$ROOT_DIR/build/kernel.elf" \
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

for _ in $(seq 1 120); do
  if grep -q "RUNTIME_OK" "$LOG_FILE" 2>/dev/null; then
    if grep -q "RUNTIME_MEMORY_OK" "$LOG_FILE" &&
       grep -q "KMALLOC_OOM_OK" "$LOG_FILE" &&
       grep -q "RUNTIME_HEAP_OK" "$LOG_FILE"; then
      echo "RUNTIME_OK"
      exit 0
    fi
  fi
  if ! kill -0 "$qemu_pid" >/dev/null 2>&1; then
    break
  fi
  sleep 0.05
done

echo "RUNTIME_FAIL: expected RUNTIME_MEMORY_OK, RUNTIME_HEAP_OK, and RUNTIME_OK in artifacts/logs/runtime.log" >&2
exit 1
