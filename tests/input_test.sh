#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
LOG_FILE="$LOG_DIR/input.log"
QEMU_LOG="$LOG_DIR/input_qemu.log"
MONITOR_SOCK="/tmp/codex_hermes_os_doom_input_monitor_$$.sock"
mkdir -p "$LOG_DIR"
rm -f "$LOG_FILE" "$QEMU_LOG" "$MONITOR_SOCK"

cd "$ROOT_DIR"
make clean >/dev/null
make build > "$LOG_DIR/input_build.log" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run input test." | tee "$LOG_FILE" >&2
  exit 4
fi

qemu-system-x86_64 \
  -kernel "$ROOT_DIR/build/kernel.elf" \
  -serial "file:$LOG_FILE" \
  -monitor "unix:$MONITOR_SOCK,server,nowait" \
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
  rm -f "$MONITOR_SOCK"
}
trap cleanup EXIT

for _ in $(seq 1 140); do
  if grep -q "INPUT_WAITING" "$LOG_FILE" 2>/dev/null && [[ -S "$MONITOR_SOCK" ]]; then
    break
  fi
  sleep 0.05
done

if ! grep -q "INPUT_WAITING" "$LOG_FILE" 2>/dev/null; then
  echo "INPUT_FAIL: keyboard smoke did not start before key injection." >&2
  exit 1
fi

python3 - "$MONITOR_SOCK" <<'PY'
import socket
import sys
import time
path = sys.argv[1]
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
for _ in range(50):
    try:
        s.connect(path)
        break
    except OSError:
        time.sleep(0.05)
else:
    raise SystemExit("could not connect to QEMU monitor")
s.settimeout(1.0)
try:
    try:
        s.recv(4096)
    except TimeoutError:
        pass
    s.sendall(b"sendkey a\n")
    time.sleep(0.1)
finally:
    s.close()
PY

for _ in $(seq 1 100); do
  if grep -q "INPUT_OK" "$LOG_FILE" 2>/dev/null; then
    echo "INPUT_OK"
    exit 0
  fi
  sleep 0.05
done

echo "INPUT_FAIL: expected KEY_EVENT scancode and INPUT_OK in artifacts/logs/input.log" >&2
exit 1
