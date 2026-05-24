#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$ROOT_DIR/artifacts/logs"
BUILD_LOG="$LOG_DIR/interactive-input_build.log"
LOG_FILE="$LOG_DIR/interactive-input.log"
QEMU_LOG="$LOG_DIR/interactive-input_qemu.log"
MONITOR_SOCK="/tmp/codex_hermes_os_doom_interactive_input_$$.sock"
BUILD_DIR="$ROOT_DIR/build"
ENGINE_DIR="$BUILD_DIR/doom_kernel_compile"
SUPPORT_DIR="$BUILD_DIR/doom_kernel_interactive_input"
KERNEL_ELF="$BUILD_DIR/kernel_doom_interactive_input.elf"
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

gcc "${CFLAGS[@]}" -DFREEDOOM_WAD_SMOKE -DDOOM_KERNEL_DEMO_SMOKE -c kernel/kernel.c -o "$SUPPORT_DIR/kernel_doom_interactive_input.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_PORT_KERNEL -DDOOM_PORT_KERNEL_FRAME_LOG -c ports/doomgeneric/doom_os_glue.c -o "$SUPPORT_DIR/doom_os_glue_interactive_input.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -DDOOM_KERNEL_INTERACTIVE_INPUT_SMOKE -c ports/doomgeneric/doom_kernel_demo.c -o "$SUPPORT_DIR/doom_kernel_demo_interactive_input.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/libc.c -o "$SUPPORT_DIR/libc.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/embedded_file.c -o "$SUPPORT_DIR/embedded_file.o" >> "$BUILD_LOG" 2>&1
gcc "${CFLAGS[@]}" -c ports/doomgeneric/kernel_compat/w_file_embedded.c -o "$SUPPORT_DIR/w_file_embedded.o" >> "$BUILD_LOG" 2>&1

mapfile -t ENGINE_OBJS < <(find "$ENGINE_DIR" -maxdepth 1 -name '*.o' | sort)
LIBGCC="$(gcc -m32 -print-libgcc-file-name)"

ld -m elf_i386 -T linker.ld -nostdlib -z noexecstack \
  "$SUPPORT_DIR/kernel_doom_interactive_input.o" \
  "$BUILD_DIR/entry.o" \
  "$BUILD_DIR/serial.o" \
  "$BUILD_DIR/display.o" \
  "$BUILD_DIR/keyboard.o" \
  "$BUILD_DIR/timer.o" \
  "$BUILD_DIR/runtime_memory.o" \
  "$BUILD_DIR/runtime_string.o" \
  "$BUILD_DIR/runtime_malloc.o" \
  "$SUPPORT_DIR/doom_os_glue_interactive_input.o" \
  "$BUILD_DIR/doom_kernel_smoke.o" \
  "$BUILD_DIR/freedoom_wad.o" \
  "$BUILD_DIR/freedoom_wad_probe.o" \
  "$BUILD_DIR/freedoom2_wad.o" \
  "$SUPPORT_DIR/doom_kernel_demo_interactive_input.o" \
  "$SUPPORT_DIR/libc.o" \
  "$SUPPORT_DIR/embedded_file.o" \
  "$SUPPORT_DIR/w_file_embedded.o" \
  "${ENGINE_OBJS[@]}" \
  "$LIBGCC" \
  -o "$KERNEL_ELF" >> "$BUILD_LOG" 2>&1

if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then
  echo "QEMU_MISSING: install qemu-system-x86_64 to run interactive input smoke." | tee "$LOG_FILE" >&2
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

for _ in $(seq 1 600); do
  if grep -q "DOOM_KERNEL_INTERACTIVE_INPUT_READY" "$LOG_FILE" 2>/dev/null && [[ -S "$MONITOR_SOCK" ]]; then
    break
  fi
  if grep -q "KERNEL_ABORT" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  sleep 0.05
done

if ! grep -q "DOOM_KERNEL_INTERACTIVE_INPUT_READY" "$LOG_FILE" 2>/dev/null; then
  echo "INTERACTIVE_INPUT_FAIL: demo did not reach interactive-input-ready state." >&2
  exit 1
fi

python3 - "$MONITOR_SOCK" "$LOG_FILE" <<'PY'
import pathlib
import re
import socket
import sys
import time

path = sys.argv[1]
log_path = pathlib.Path(sys.argv[2])
sequence = (b"up", b"down", b"left", b"right", b"spc", b"ctrl", b"ret", b"esc")

def event_count() -> int:
    text = log_path.read_text(errors="ignore") if log_path.exists() else ""
    ready = text.find("DOOM_KERNEL_INTERACTIVE_INPUT_READY")
    if ready < 0:
        return 0
    return len(re.findall(r"DOOM_KEY_EVENT_FULL seq=0x[0-9A-F]+", text[ready:]))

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
    expected_events = 0
    for key in sequence:
        sock.sendall(b"sendkey " + key + b" 80\n")
        expected_events += 2
        deadline = time.monotonic() + 3.0
        while time.monotonic() < deadline:
            if event_count() >= expected_events:
                break
            time.sleep(0.05)
        else:
            raise SystemExit(f"timed out waiting for QEMU sendkey {key.decode('ascii')}")
finally:
    sock.close()
PY

for _ in $(seq 1 260); do
  if grep -q "DOOM_KERNEL_INTERACTIVE_INPUT_OK" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  if grep -q "DOOM_KERNEL_INTERACTIVE_INPUT_BAD\\|DOOM_KERNEL_DEMO_BAD_FRAME\\|KERNEL_EXIT_STATUS\\|KERNEL_ABORT" "$LOG_FILE" 2>/dev/null; then
    break
  fi
  sleep 0.1
done

if ! grep -q "DOOM_KERNEL_INTERACTIVE_INPUT_OK" "$LOG_FILE" 2>/dev/null; then
  echo "INTERACTIVE_INPUT_FAIL: expected DOOM_KERNEL_INTERACTIVE_INPUT_OK in artifacts/logs/interactive-input.log" >&2
  exit 1
fi

python3 - "$LOG_FILE" <<'PY'
import pathlib
import re
import sys

log_path = pathlib.Path(sys.argv[1])
text = log_path.read_text(errors="ignore")
ready = text.find("DOOM_KERNEL_INTERACTIVE_INPUT_READY")
if ready < 0:
    raise SystemExit("missing interactive input ready marker")
done = text.find("DOOM_KERNEL_INTERACTIVE_INPUT_EVENTS", ready)
if done < 0:
    raise SystemExit("missing interactive input events marker")

window = text[ready:done]
events = [
    tuple(int(part, 16) for part in match)
    for match in re.findall(
        r"DOOM_KEY_EVENT_FULL seq=(0x[0-9A-F]+) pressed=(0x[0-9A-F]+) "
        r"key=(0x[0-9A-F]+) scancode=(0x[0-9A-F]+) extended=(0x[0-9A-F]+)",
        window,
    )
]

expected_keys = [
    (0xAD, 0x48, 1),
    (0xAF, 0x50, 1),
    (0xAC, 0x4B, 1),
    (0xAE, 0x4D, 1),
    (0xA2, 0x39, 0),
    (0xA3, 0x1D, 0),
    (0x0D, 0x1C, 0),
    (0x1B, 0x01, 0),
]
expected = []
for key, scancode, extended in expected_keys:
    expected.append((1, key, scancode, extended))
    expected.append((0, key, scancode, extended))

actual = [(pressed, key, scancode, extended) for _, pressed, key, scancode, extended in events[: len(expected)]]
if actual != expected:
    raise SystemExit(f"bad interactive input sequence: got {actual!r}")

seqs = [seq for seq, _, _, _, _ in events[: len(expected)]]
if seqs != sorted(seqs) or len(set(seqs)) != len(seqs):
    raise SystemExit(f"bad interactive input sequence ids: got {seqs!r}")

summary = re.search(r"DOOM_KERNEL_INTERACTIVE_INPUT_EVENTS=(0x[0-9A-F]+)", text)
if summary is None or int(summary.group(1), 16) < len(expected):
    raise SystemExit("interactive input event count is too small")

if "DOOM_KERNEL_INTERACTIVE_INPUT_CONTINUE" not in text:
    raise SystemExit("missing interactive continue marker")
PY

echo "INTERACTIVE_INPUT_OK"
