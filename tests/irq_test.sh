#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/irq_build.log"
LOG_FILE="$LOG_DIR/irq.log"
QEMU_LOG="$LOG_DIR/irq_qemu.log"
MONITOR_SOCK="/tmp/codex_hermes_os_doom_irq_$$.sock"
BUILD_DIR="$ROOT_DIR/build"
SUPPORT_DIR="$BUILD_DIR/irq_smoke"
KERNEL_ELF="$BUILD_DIR/kernel_irq_smoke.elf"
mkdir -p "$LOG_DIR"
rm -f "$BUILD_LOG" "$LOG_FILE" "$QEMU_LOG" "$MONITOR_SOCK"

cd "$ROOT_DIR"
make clean > "$BUILD_LOG" 2>&1
mkdir -p "$SUPPORT_DIR"

CFLAGS=(
  -m32
  -ffreestanding
  -fno-pie
  -fno-stack-protector
  -fno-builtin
  -fno-asynchronous-unwind-tables
  -Wall
  -Wextra
  -Werror
  -DDOOMGENERIC_RESX=320
  -DDOOMGENERIC_RESY=200
  -Ikernel
  -Idrivers
  -Iruntime
  -Iports/doomgeneric
  -Iports/doomgeneric/upstream/doomgeneric
)
ASFLAGS=(
  -m32
  -ffreestanding
  -fno-pie
  -fno-asynchronous-unwind-tables
  -Ikernel
)

# Build only the narrow IRQ smoke kernel surface; do not pull Doom into M11.
gcc "${ASFLAGS[@]}" -c kernel/entry.S -o "$SUPPORT_DIR/entry.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DIRQ_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_irq_smoke.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/serial.c -o "$SUPPORT_DIR/serial.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/interrupts.c -o "$SUPPORT_DIR/interrupts.o" >> "$BUILD_LOG" 2>&1
gcc "${ASFLAGS[@]}" -c kernel/interrupts.S -o "$SUPPORT_DIR/interrupts_asm.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c drivers/timer.c -o "$SUPPORT_DIR/timer.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c drivers/keyboard.c -o "$SUPPORT_DIR/keyboard.o" >> "$BUILD_LOG" 2>&1

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_irq_smoke.o" \
  "$SUPPORT_DIR/entry.o" \
  "$SUPPORT_DIR/serial.o" \
  "$SUPPORT_DIR/interrupts.o" \
  "$SUPPORT_DIR/interrupts_asm.o" \
  "$SUPPORT_DIR/timer.o" \
  "$SUPPORT_DIR/keyboard.o" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run IRQ smoke." | tee "$LOG_FILE" >&2
  exit 4
fi

qemu-system-x86_64 \
  -kernel "$KERNEL_ELF" \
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

fail_if_bad_marker() {
  if grep -E -q "KERNEL_ABORT|KERNEL_ASSERT_FAIL|KERNEL_EXIT_STATUS|BOOT_BAD_MAGIC|IRQ_SMOKE_BAD|IRQ_TIMER_BAD|IRQ_KEYBOARD_BAD|Triple fault|triple fault|qemu: fatal|CPU Reset|check_exception" "$LOG_FILE" "$QEMU_LOG" 2>/dev/null; then
    echo "IRQ_FAIL: failure marker found in artifacts/logs/irq.log or irq_qemu.log" >&2
    exit 1
  fi
}

wait_for_marker() {
  local marker="$1"
  local attempts="$2"
  for _ in $(seq 1 "$attempts"); do
    fail_if_bad_marker
    if grep -q "$marker" "$LOG_FILE" 2>/dev/null; then
      return 0
    fi
    if ! kill -0 "$qemu_pid" >/dev/null 2>&1; then
      echo "IRQ_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "IRQ_FAIL: missing marker $marker in artifacts/logs/irq.log" >&2
  exit 1
}

wait_for_exact_line() {
  local marker="$1"
  local attempts="$2"
  for _ in $(seq 1 "$attempts"); do
    fail_if_bad_marker
    if tr -d '\r' < "$LOG_FILE" 2>/dev/null | grep -F -x -q "$marker"; then
      return 0
    fi
    if ! kill -0 "$qemu_pid" >/dev/null 2>&1; then
      echo "IRQ_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "IRQ_FAIL: missing marker $marker in artifacts/logs/irq.log" >&2
  exit 1
}

wait_for_marker "IDT_OK" 160
wait_for_marker "PIC_OK" 160
wait_for_marker "IRQ_TIMER_OK" 200
wait_for_marker "IRQ_KEYBOARD_WAITING" 80

for _ in $(seq 1 100); do
  if [[ -S "$MONITOR_SOCK" ]]; then
    break
  fi
  sleep 0.05
done
if [[ ! -S "$MONITOR_SOCK" ]]; then
  echo "IRQ_FAIL: QEMU monitor socket did not appear." >&2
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
    s.sendall(b"sendkey a 80\n")
    time.sleep(0.1)
finally:
    s.close()
PY

wait_for_marker "IRQ_KEYBOARD_OK" 160
wait_for_marker "IRQ_SMOKE_OK" 20
wait_for_exact_line "IRQ_OK" 20
fail_if_bad_marker

python3 - "$LOG_FILE" <<'PY'
import pathlib
import re
import sys

text = pathlib.Path(sys.argv[1]).read_text(errors="ignore")
lines = set(text.splitlines())
required_lines = [
    "KERNEL_START",
    "BOOT_OK",
    "IRQ_SMOKE_START",
    "IDT_LOAD_OK",
    "IDT_VECTOR_TIMER=0x00000020",
    "IDT_VECTOR_KEYBOARD=0x00000021",
    "PIC_REMAP_OK",
    "PIC_MASK_OK master=0x000000FC slave=0x000000FF",
    "PIT_IRQ_READY",
    "IRQ_ENABLE_OK",
    "PIT_IRQ_OK",
    "IRQ_KEYBOARD_READY",
    "KEYBOARD_IRQ_SCANCODE=0x0000001E",
    "KEYBOARD_IRQ_SCANCODE=0x0000009E",
    "PIC_EOI_TIMER_OK",
    "PIC_EOI_KEYBOARD_OK",
    "KEYBOARD_IRQ_QUEUE_OK",
    "IRQ_SMOKE_OK",
    "IRQ_OK",
]
missing = [marker for marker in required_lines if marker not in lines]
if missing:
    raise SystemExit(f"missing IRQ markers: {missing!r}")

def hex_value(marker: str) -> int:
    match = re.search(rf"{marker}=(0x[0-9A-F]+)", text)
    if match is None:
        raise SystemExit(f"missing {marker}")
    return int(match.group(1), 16)

if hex_value("PIT_IRQ_TICKS") < 2:
    raise SystemExit("PIT IRQ tick count is too small")
if hex_value("KEYBOARD_IRQ_EVENTS") < 2:
    raise SystemExit("keyboard IRQ event count is too small")
if hex_value("IRQ_EOI_TIMER_COUNT") < 2:
    raise SystemExit("timer EOI count is too small")
if hex_value("IRQ_EOI_KEYBOARD_COUNT") < 2:
    raise SystemExit("keyboard EOI count is too small")
PY

echo "IRQ_OK"
