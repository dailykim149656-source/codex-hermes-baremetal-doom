#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/irq-doom_build.log"
LOG_FILE="$LOG_DIR/irq-doom.log"
QEMU_LOG="$LOG_DIR/irq-doom_qemu.log"
MONITOR_SOCK="/tmp/codex_hermes_os_doom_irq_doom_$$.sock"
BUILD_DIR="$ROOT_DIR/build"
ENGINE_DIR="$BUILD_DIR/doom_kernel_compile"
SUPPORT_DIR="$BUILD_DIR/irq_doom"
KERNEL_ELF="$BUILD_DIR/kernel_irq_doom.elf"
mkdir -p "$LOG_DIR"
rm -f "$BUILD_LOG" "$LOG_FILE" "$QEMU_LOG" "$MONITOR_SOCK"

cd "$ROOT_DIR"
make clean > "$BUILD_LOG" 2>&1
"$ROOT_DIR/tests/doom_kernel_compile_test.sh" >> "$BUILD_LOG" 2>&1
make build-freedoom >> "$BUILD_LOG" 2>&1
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
  -Iports/doomgeneric/kernel_compat/include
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

gcc "${CFLAGS[@]}" -DFREEDOOM_WAD_SMOKE -DDOOM_KERNEL_DEMO_SMOKE -DDOOM_KERNEL_IRQ_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_irq_doom.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_PORT_KERNEL -DDOOM_PORT_KERNEL_FRAME_LOG -DDOOM_PORT_KERNEL_IRQ_RUNTIME -c ports/doomgeneric/doom_os_glue.c -o "$SUPPORT_DIR/doom_os_glue_irq_doom.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_KERNEL_IRQ_SMOKE -c ports/doomgeneric/doom_kernel_demo.c -o "$SUPPORT_DIR/doom_kernel_demo_irq.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c kernel/interrupts.c -o "$SUPPORT_DIR/interrupts.o" >> "$BUILD_LOG" 2>&1
gcc "${ASFLAGS[@]}" -c kernel/interrupts.S -o "$SUPPORT_DIR/interrupts_asm.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/libc.c -o "$SUPPORT_DIR/libc.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/embedded_file.c -o "$SUPPORT_DIR/embedded_file.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/w_file_embedded.c -o "$SUPPORT_DIR/w_file_embedded.o" >> "$BUILD_LOG" 2>&1

mapfile -t ENGINE_OBJS < <(find "$ENGINE_DIR" -maxdepth 1 -name '*.o' | sort)
LIBGCC="$(gcc -m32 -print-libgcc-file-name)"

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_irq_doom.o" \
  "$BUILD_DIR/entry.o" \
  "$BUILD_DIR/serial.o" \
  "$BUILD_DIR/display.o" \
  "$BUILD_DIR/keyboard.o" \
  "$BUILD_DIR/timer.o" \
  "$BUILD_DIR/runtime_memory.o" \
  "$BUILD_DIR/runtime_string.o" \
  "$BUILD_DIR/runtime_malloc.o" \
  "$SUPPORT_DIR/interrupts.o" \
  "$SUPPORT_DIR/interrupts_asm.o" \
  "$SUPPORT_DIR/doom_os_glue_irq_doom.o" \
  "$BUILD_DIR/doom_kernel_smoke.o" \
  "$BUILD_DIR/freedoom_wad.o" \
  "$BUILD_DIR/freedoom_wad_probe.o" \
  "$BUILD_DIR/freedoom2_wad.o" \
  "$SUPPORT_DIR/doom_kernel_demo_irq.o" \
  "$SUPPORT_DIR/libc.o" \
  "$SUPPORT_DIR/embedded_file.o" \
  "$SUPPORT_DIR/w_file_embedded.o" \
  "${ENGINE_OBJS[@]}" \
  "$LIBGCC" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "IRQ_DOOM_MISSING: install qemu-system-x86_64 to run IRQ Doom smoke." | tee "$LOG_FILE" >&2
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
  if grep -E -q "KERNEL_ABORT|KERNEL_ASSERT_FAIL|KERNEL_EXIT_STATUS|BOOT_BAD_MAGIC|DOOM_IRQ_TIMER_BAD|DOOM_IRQ_INPUT_BAD|DOOM_KERNEL_DEMO_BAD_FRAME|Triple fault|triple fault|qemu: fatal|CPU Reset|check_exception" "$LOG_FILE" "$QEMU_LOG" 2>/dev/null; then
    echo "IRQ_DOOM_FAIL: failure marker found in artifacts/logs/irq-doom.log or irq-doom_qemu.log" >&2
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
      echo "IRQ_DOOM_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "IRQ_DOOM_FAIL: missing marker $marker in artifacts/logs/irq-doom.log" >&2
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
      echo "IRQ_DOOM_FAIL: QEMU exited before marker $marker" >&2
      exit 1
    fi
    sleep 0.05
  done
  echo "IRQ_DOOM_FAIL: missing marker $marker in artifacts/logs/irq-doom.log" >&2
  exit 1
}

wait_for_marker "DOOM_IRQ_TIMER_READY" 400
wait_for_marker "DOOM_IRQ_INPUT_READY" 500

for _ in $(seq 1 100); do
  if [[ -S "$MONITOR_SOCK" ]]; then
    break
  fi
  sleep 0.05
done
if [[ ! -S "$MONITOR_SOCK" ]]; then
  echo "IRQ_DOOM_FAIL: QEMU monitor socket did not appear." >&2
  exit 1
fi

python3 - "$MONITOR_SOCK" <<'PY'
import socket
import sys
import time

path = sys.argv[1]
sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
for _ in range(50):
    try:
        sock.connect(path)
        break
    except OSError:
        time.sleep(0.05)
else:
    raise SystemExit("could not connect to QEMU monitor")

sock.settimeout(1.0)
try:
    try:
        sock.recv(4096)
    except TimeoutError:
        pass
    sock.sendall(b"sendkey up 80\n")
    time.sleep(0.1)
finally:
    sock.close()
PY

wait_for_marker "DOOM_IRQ_INPUT_OK" 240
wait_for_exact_line "DOOM_IRQ_OK" 20
wait_for_marker "DOOM_KERNEL_DEMO_OK" 120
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
    "DOOM_IRQ_SMOKE_START",
    "DOOM_IRQ_TIMER_READY",
    "DOOM_IRQ_INPUT_READY",
    "DOOM_IRQ_INPUT_OK",
    "DOOM_IRQ_OK",
    "DOOM_KERNEL_CREATE_OK",
    "DOOM_KERNEL_DEMO_OK",
]
missing = [marker for marker in required_lines if marker not in lines]
if missing:
    raise SystemExit(f"missing IRQ Doom markers: {missing!r}")

def hex_value(marker: str) -> int:
    match = re.search(rf"{marker}=(0x[0-9A-F]+)", text)
    if match is None:
        raise SystemExit(f"missing {marker}")
    return int(match.group(1), 16)

if hex_value("DOOM_IRQ_TIMER_TICKS") < 2:
    raise SystemExit("IRQ Doom timer tick count is too small")
if hex_value("DOOM_IRQ_INPUT_EVENTS") < 2:
    raise SystemExit("IRQ Doom input event count is too small")
if hex_value("DOOM_IRQ_KEYBOARD_EVENTS") < 2:
    raise SystemExit("IRQ keyboard raw event count is too small")

ready = text.find("DOOM_IRQ_INPUT_READY")
done = text.find("DOOM_IRQ_INPUT_EVENTS", ready)
if ready < 0 or done < 0:
    raise SystemExit("missing IRQ Doom input window")
window = text[ready:done]
events = [
    tuple(int(part, 16) for part in match)
    for match in re.findall(
        r"DOOM_IRQ_KEY_EVENT_FULL seq=(0x[0-9A-F]+) pressed=(0x[0-9A-F]+) "
        r"key=(0x[0-9A-F]+) scancode=(0x[0-9A-F]+) extended=(0x[0-9A-F]+)",
        window,
    )
]
expected = [
    (1, 0xAD, 0x48, 1),
    (0, 0xAD, 0x48, 1),
]
actual = [(pressed, key, scancode, extended) for _, pressed, key, scancode, extended in events[: len(expected)]]
if actual != expected:
    raise SystemExit(f"bad IRQ Doom input sequence: got {actual!r}")

seqs = [seq for seq, _, _, _, _ in events[: len(expected)]]
if seqs != sorted(seqs) or len(set(seqs)) != len(seqs):
    raise SystemExit(f"bad IRQ Doom sequence ids: got {seqs!r}")

checksums = [int(value, 16) for value in re.findall(r"DOOM_KERNEL_FRAME_CHECKSUM=(0x[0-9A-F]+)", text)]
if not checksums or all(value == 0 for value in checksums):
    raise SystemExit("missing nonzero IRQ Doom frame checksum")
PY

echo "IRQ_DOOM_OK"
